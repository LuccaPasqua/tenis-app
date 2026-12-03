import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_application_1/database/database_helper.dart';
import 'package:flutter_application_1/repositories/player_repository.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:sqflite/sqflite.dart';

// Endereço da API. No celular, passe o IP do computador:
//   flutter run --dart-define=API_URL=http://192.168.0.10:3030
const apiUrl = String.fromEnvironment('API_URL', defaultValue: 'http://localhost:3030');

// Sincronização offline-first:
//   1. Envia para a API o que está pendente no SQLite.
//   2. Baixa os dados da API e atualiza o SQLite (sem mexer no que ainda
//      está pendente).
class SyncService {
  Future<void> synchronize() async {
    final db = await DatabaseHelper.database;

    await _sendPlayers(db);
    await _sendMatches(db);
    await _sendEvents(db);
    await _sendPlayerDeletes(db);
    await _download(db);
  }

  Future<int> pendingCount() async {
    final db = await DatabaseHelper.database;
    final result = await db.rawQuery('''
      SELECT (SELECT COUNT(*) FROM players WHERE sync_status != 'synced')
           + (SELECT COUNT(*) FROM matches WHERE sync_status != 'synced')
           + (SELECT COUNT(*) FROM events  WHERE sync_status != 'synced') AS total
    ''');
    return result.first['total'] as int;
  }

  // ---------------- ENVIO ----------------
  // Se um registro der erro, ele continua pendente e é enviado de novo na
  // próxima sincronização.

  Future<void> _sendPlayers(Database db) async {
    final rows = await db.query('players', where: "sync_status IN ('created', 'updated')");

    for (final row in rows) {
      try {
        final isNew = row['sync_status'] == statusCreated;
        final request = http.MultipartRequest(
          isNew ? 'POST' : 'PATCH',
          Uri.parse('$apiUrl/api/v1/players${isNew ? '' : '/${row['remote_id']}'}'),
        );
        request.fields['name'] = row['name'] as String;

        final imagePath = await PlayerRepository.imagePath(row['local_image'] as String?);
        if (imagePath != null) {
          request.files.add(await http.MultipartFile.fromPath(
            'image',
            imagePath,
            contentType: MediaType('image', 'jpeg'),
          ));
        }

        final response = await http.Response.fromStream(await request.send());
        final data = _check(response);

        // A foto já foi enviada, então a partir daqui usa a URL da API.
        await db.update(
          'players',
          {
            'remote_id': isNew ? data['id'] : row['remote_id'],
            'img_url': data is Map ? data['img_url'] : row['img_url'],
            'local_image': null,
            'sync_status': statusSynced,
          },
          where: 'id = ?',
          whereArgs: [row['id']],
        );
      } catch (e) {
        debugPrint('Erro ao enviar jogador ${row['name']}: $e');
      }
    }
  }

  Future<void> _sendMatches(Database db) async {
    final rows = await db.rawQuery('''
      SELECT m.*, pa.remote_id AS player_a_remote, pb.remote_id AS player_b_remote
      FROM matches m
      JOIN players pa ON pa.id = m.player_a_id
      JOIN players pb ON pb.id = m.player_b_id
      WHERE m.sync_status != 'synced'
    ''');

    for (final row in rows) {
      try {
        if (row['sync_status'] == statusDeleted) {
          await _delete('/matches/${row['remote_id']}');
          await db.delete('matches', where: 'id = ?', whereArgs: [row['id']]);
          continue;
        }

        final body = <String, dynamic>{
          'player_a_id': row['player_a_remote'],
          'player_b_id': row['player_b_remote'],
          'date': row['date'],
          'set3_player_a': '',
          'set3_player_b': '',
        };
        final sets = await db.query('sets', where: 'match_id = ?', whereArgs: [row['id']]);
        for (final set in sets) {
          body['set${set['set_number']}_player_a'] = set['games_player_a'];
          body['set${set['set_number']}_player_b'] = set['games_player_b'];
        }

        var remoteId = row['remote_id'];
        if (row['sync_status'] == statusCreated) {
          final data = await _post('/matches', body);
          remoteId = data['id'];
        } else {
          await _patch('/matches/$remoteId', body);
        }

        await db.update(
          'matches',
          {'remote_id': remoteId, 'sync_status': statusSynced},
          where: 'id = ?',
          whereArgs: [row['id']],
        );
      } catch (e) {
        debugPrint('Erro ao enviar partida: $e');
      }
    }
  }

  Future<void> _sendEvents(Database db) async {
    final rows = await db.query('events', where: "sync_status != 'synced'");
    if (rows.isEmpty) return;

    // Lista de eventos da API, para saber quais jogadores já estão em cada um.
    final remoteEvents = await _get('/events');

    for (final row in rows) {
      try {
        if (row['sync_status'] == statusDeleted) {
          await _delete('/events/${row['remote_id']}');
          await db.delete('events', where: 'id = ?', whereArgs: [row['id']]);
          continue;
        }

        final body = {'name': row['name'], 'date': row['date']};
        var eventId = row['remote_id'];
        if (row['sync_status'] == statusCreated) {
          final data = await _post('/events', body);
          eventId = data['id'];
        } else {
          await _patch('/events/$eventId', body);
        }

        // Jogadores marcados no app
        final localRows = await db.rawQuery('''
          SELECT p.remote_id FROM event_players ep
          JOIN players p ON p.id = ep.player_id
          WHERE ep.event_id = ? AND p.remote_id IS NOT NULL
        ''', [row['id']]);
        final localPlayers = localRows.map((p) => p['remote_id']).toSet();

        // Jogadores que já estão no evento na API
        final remotePlayers = <dynamic>{};
        for (final e in remoteEvents) {
          if (e['id'] == eventId) {
            for (final ep in e['eventPlayers']) {
              remotePlayers.add(ep['player_id']);
            }
          }
        }

        for (final playerId in localPlayers.difference(remotePlayers)) {
          await _post('/events/$eventId/add-player', {'player_id': playerId});
        }
        for (final playerId in remotePlayers.difference(localPlayers)) {
          await _delete('/events/$eventId/players/$playerId');
        }

        await db.update(
          'events',
          {'remote_id': eventId, 'sync_status': statusSynced},
          where: 'id = ?',
          whereArgs: [row['id']],
        );
      } catch (e) {
        debugPrint('Erro ao enviar evento ${row['name']}: $e');
      }
    }
  }

  // Fica por último porque partidas e eventos podem depender do jogador.
  Future<void> _sendPlayerDeletes(Database db) async {
    final rows = await db.query('players', where: "sync_status = 'deleted'");

    for (final row in rows) {
      try {
        await _delete('/players/${row['remote_id']}');
        await db.delete('players', where: 'id = ?', whereArgs: [row['id']]);
      } catch (e) {
        debugPrint('Erro ao excluir jogador ${row['name']}: $e');
      }
    }
  }

  // ---------------- DOWNLOAD ----------------

  Future<void> _download(Database db) async {
    final players = await _get('/players');
    final matches = await _get('/matches');
    final events = await _get('/events');

    await db.transaction((txn) async {
      // Jogadores
      for (final p in players) {
        await _save(txn, 'players', p['id'], {'name': p['name'], 'img_url': p['img_url']});
      }
      // Apaga os que foram removidos na API (menos quem aparece em partidas).
      await txn.delete(
        'players',
        where: "sync_status = 'synced' AND remote_id NOT IN (${_ids(players)}) "
            'AND id NOT IN (SELECT player_a_id FROM matches UNION SELECT player_b_id FROM matches)',
      );

      // Partidas
      for (final m in matches) {
        final playerA = await _localId(txn, m['player_a_id']);
        final playerB = await _localId(txn, m['player_b_id']);
        if (playerA == null || playerB == null) continue;

        final matchId = await _save(txn, 'matches', m['id'], {
          'player_a_id': playerA,
          'player_b_id': playerB,
          'winner_id': m['winner_id'] == m['player_a_id'] ? playerA : playerB,
          'date': m['date'],
        });
        if (matchId == null) continue;

        await txn.delete('sets', where: 'match_id = ?', whereArgs: [matchId]);
        for (final s in m['sets']) {
          await txn.insert('sets', {
            'match_id': matchId,
            'set_number': s['set_number'],
            'games_player_a': s['games_player_a'],
            'games_player_b': s['games_player_b'],
          });
        }
      }
      await txn.delete('matches', where: "sync_status = 'synced' AND remote_id NOT IN (${_ids(matches)})");

      // Eventos e seus jogadores
      for (final e in events) {
        final eventId = await _save(txn, 'events', e['id'], {'name': e['name'], 'date': e['date']});
        if (eventId == null) continue;

        await txn.delete('event_players', where: 'event_id = ?', whereArgs: [eventId]);
        for (final ep in e['eventPlayers']) {
          final playerId = await _localId(txn, ep['player_id']);
          if (playerId != null) {
            await txn.insert('event_players', {'event_id': eventId, 'player_id': playerId});
          }
        }
      }
      await txn.delete('events', where: "sync_status = 'synced' AND remote_id NOT IN (${_ids(events)})");
    });
  }

  // Insere ou atualiza o registro pelo id da API e retorna o id local.
  // Se o registro tiver alteração pendente no app, não mexe (retorna null).
  Future<int?> _save(Transaction txn, String table, int remoteId, Map<String, dynamic> values) async {
    final rows = await txn.query(table, where: 'remote_id = ?', whereArgs: [remoteId]);

    if (rows.isEmpty) {
      return txn.insert(table, {...values, 'remote_id': remoteId, 'sync_status': statusSynced});
    }
    if (rows.first['sync_status'] != statusSynced) return null;

    final id = rows.first['id'] as int;
    await txn.update(table, values, where: 'id = ?', whereArgs: [id]);
    return id;
  }

  // Converte o id de um jogador na API para o id dele no SQLite.
  Future<int?> _localId(Transaction txn, int remoteId) async {
    final rows = await txn.query('players', where: 'remote_id = ?', whereArgs: [remoteId]);
    return rows.isEmpty ? null : rows.first['id'] as int;
  }

  String _ids(List items) => items.isEmpty ? '0' : items.map((i) => i['id']).join(',');

  // ---------------- HTTP ----------------

  final _headers = {'Content-Type': 'application/json'};

  Future<dynamic> _get(String path) async {
    return _check(await http.get(Uri.parse('$apiUrl/api/v1$path')));
  }

  Future<dynamic> _post(String path, Map body) async {
    return _check(await http.post(Uri.parse('$apiUrl/api/v1$path'), headers: _headers, body: jsonEncode(body)));
  }

  Future<dynamic> _patch(String path, Map body) async {
    return _check(await http.patch(Uri.parse('$apiUrl/api/v1$path'), headers: _headers, body: jsonEncode(body)));
  }

  Future<void> _delete(String path) async {
    final response = await http.delete(Uri.parse('$apiUrl/api/v1$path'));
    // 404/400 = já tinha sido removido na API, então está tudo certo.
    if (response.statusCode == 404 || response.statusCode == 400) return;
    _check(response);
  }

  dynamic _check(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('API respondeu ${response.statusCode}: ${response.body}');
    }
    return response.body.isEmpty ? null : jsonDecode(response.body);
  }
}
