import 'package:flutter_application_1/database/database_helper.dart';
import 'package:flutter_application_1/models/match.dart';

class MatchRepository {
  Future<List<MatchModel>> getAllMatches() async {
    final db = await DatabaseHelper.database;

    final rows = await db.rawQuery('''
      SELECT m.*, pa.name AS player_a_name, pb.name AS player_b_name
      FROM matches m
      JOIN players pa ON pa.id = m.player_a_id
      JOIN players pb ON pb.id = m.player_b_id
      WHERE m.sync_status != ?
      ORDER BY m.date DESC, m.id DESC
    ''', [statusDeleted]);

    final matches = <MatchModel>[];
    for (final row in rows) {
      final sets = await db.query(
        'sets',
        where: 'match_id = ?',
        whereArgs: [row['id']],
        orderBy: 'set_number',
      );
      matches.add(MatchModel.fromMap(row, sets.map(MatchSet.fromMap).toList()));
    }
    return matches;
  }

  // Cria (id nulo) ou edita uma partida. [sets] é a lista de placares,
  // ex.: [[6, 4], [3, 6], [7, 5]].
  Future<void> saveMatch({
    int? id,
    required int playerAId,
    required int playerBId,
    required DateTime date,
    required List<List<int>> sets,
  }) async {
    if (playerAId == playerBId) {
      throw Exception('Um jogador não pode jogar contra si mesmo.');
    }

    final winnerId = winnerOf(sets) == 0 ? playerAId : playerBId;
    final db = await DatabaseHelper.database;

    await db.transaction((txn) async {
      final values = {
        'player_a_id': playerAId,
        'player_b_id': playerBId,
        'winner_id': winnerId,
        'date': date.toUtc().toIso8601String(),
      };

      int matchId;
      if (id == null) {
        matchId = await txn.insert('matches', {...values, 'sync_status': statusCreated});
      } else {
        final current = await txn.query('matches', where: 'id = ?', whereArgs: [id]);
        final status = current.first['sync_status'] == statusCreated ? statusCreated : statusUpdated;
        await txn.update('matches', {...values, 'sync_status': status}, where: 'id = ?', whereArgs: [id]);
        await txn.delete('sets', where: 'match_id = ?', whereArgs: [id]);
        matchId = id;
      }

      for (var i = 0; i < sets.length; i++) {
        await txn.insert('sets', {
          'match_id': matchId,
          'set_number': i + 1,
          'games_player_a': sets[i][0],
          'games_player_b': sets[i][1],
        });
      }
    });
  }

  Future<void> deleteMatch(int id) async {
    final db = await DatabaseHelper.database;
    final current = await db.query('matches', where: 'id = ?', whereArgs: [id]);

    if (current.first['sync_status'] == statusCreated) {
      await db.delete('matches', where: 'id = ?', whereArgs: [id]);
    } else {
      await db.update('matches', {'sync_status': statusDeleted}, where: 'id = ?', whereArgs: [id]);
    }
  }

  // Regras do backend: set válido é 6x0 a 6x4, 7x5 ou 7x6, e vence quem
  // ganhar 2 sets. Retorna 0 se o jogador A venceu e 1 se foi o B.
  static int winnerOf(List<List<int>> sets) {
    var setsA = 0;
    var setsB = 0;

    for (var i = 0; i < sets.length; i++) {
      final a = sets[i][0];
      final b = sets[i][1];

      if (setsA == 2 || setsB == 2) {
        throw Exception('O set ${i + 1} não deveria existir: a partida já tinha um vencedor.');
      }

      final high = a > b ? a : b;
      final low = a > b ? b : a;
      final valid = (high == 6 && low <= 4) || (high == 7 && (low == 5 || low == 6));
      if (!valid) throw Exception('Set ${i + 1} ($a-$b) tem um placar inválido.');

      if (a > b) {
        setsA++;
      } else {
        setsB++;
      }
    }

    if (setsA < 2 && setsB < 2) {
      throw Exception('Partida incompleta: nenhum jogador venceu 2 sets.');
    }
    return setsA == 2 ? 0 : 1;
  }
}
