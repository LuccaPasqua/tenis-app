import 'dart:io';

import 'package:flutter_application_1/database/database_helper.dart';
import 'package:flutter_application_1/models/player.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';

// CRUD de jogadores no SQLite. Cada alteração fica marcada como pendente
// e o SyncService envia para a API depois.
class PlayerRepository {
  Future<List<Player>> getAllPlayers() async {
    final db = await DatabaseHelper.database;

    // Vitórias e derrotas contadas pelas partidas salvas no aparelho.
    final rows = await db.rawQuery('''
      SELECT p.*,
        (SELECT COUNT(*) FROM matches m
          WHERE m.winner_id = p.id AND m.sync_status != ?) AS wins,
        (SELECT COUNT(*) FROM matches m
          WHERE (m.player_a_id = p.id OR m.player_b_id = p.id)
            AND m.winner_id != p.id AND m.sync_status != ?) AS losses
      FROM players p
      WHERE p.sync_status != ?
      ORDER BY p.name COLLATE NOCASE
    ''', [statusDeleted, statusDeleted, statusDeleted]);

    final players = <Player>[];
    for (final row in rows) {
      players.add(Player.fromMap(row, localImage: await imagePath(row['local_image'] as String?)));
    }
    return players;
  }

  Future<void> createPlayer({required String name, String? imagePath}) async {
    final db = await DatabaseHelper.database;
    await db.insert('players', {
      'name': name.trim(),
      'local_image': imagePath != null ? await _saveImage(imagePath) : null,
      'sync_status': statusCreated,
    });
  }

  Future<void> editPlayer(int id, {required String name, String? imagePath}) async {
    final db = await DatabaseHelper.database;
    final current = await db.query('players', where: 'id = ?', whereArgs: [id]);

    await db.update(
      'players',
      {
        'name': name.trim(),
        if (imagePath != null) 'local_image': await _saveImage(imagePath),
        // Se ainda nem foi enviado, continua como "created".
        'sync_status': current.first['sync_status'] == statusCreated ? statusCreated : statusUpdated,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deletePlayer(int id) async {
    final db = await DatabaseHelper.database;

    final matches = await db.query(
      'matches',
      where: '(player_a_id = ? OR player_b_id = ?) AND sync_status != ?',
      whereArgs: [id, id, statusDeleted],
    );
    if (matches.isNotEmpty) {
      throw Exception('Este jogador tem partidas. Exclua as partidas primeiro.');
    }

    final current = await db.query('players', where: 'id = ?', whereArgs: [id]);
    await db.delete('event_players', where: 'player_id = ?', whereArgs: [id]);

    if (current.first['sync_status'] == statusCreated) {
      // Nunca foi para a API, então pode apagar direto.
      await db.delete('players', where: 'id = ?', whereArgs: [id]);
    } else {
      await db.update('players', {'sync_status': statusDeleted}, where: 'id = ?', whereArgs: [id]);
    }
  }

  // Copia a foto para a pasta do app, para ela continuar disponível offline.
  // No banco fica só o nome do arquivo, porque a pasta do app no iOS muda
  // a cada instalação.
  Future<String> _saveImage(String sourcePath) async {
    final fileName = 'player_${DateTime.now().millisecondsSinceEpoch}${extension(sourcePath)}';
    await File(sourcePath).copy(join(await _imagesDir(), fileName));
    return fileName;
  }

  static Future<String?> imagePath(String? fileName) async {
    if (fileName == null) return null;
    final file = File(join(await _imagesDir(), fileName));
    return await file.exists() ? file.path : null;
  }

  static Future<String> _imagesDir() async {
    final dir = Directory(join((await getApplicationDocumentsDirectory()).path, 'player_images'));
    await dir.create(recursive: true);
    return dir.path;
  }
}
