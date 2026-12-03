import 'package:flutter_application_1/database/database_helper.dart';
import 'package:flutter_application_1/models/event.dart';
import 'package:flutter_application_1/models/player.dart';

class EventRepository {
  Future<List<EventModel>> getAllEvents() async {
    final db = await DatabaseHelper.database;

    final rows = await db.query(
      'events',
      where: 'sync_status != ?',
      whereArgs: [statusDeleted],
      orderBy: 'date DESC, id DESC',
    );

    final events = <EventModel>[];
    for (final row in rows) {
      final players = await db.rawQuery('''
        SELECT p.* FROM event_players ep
        JOIN players p ON p.id = ep.player_id
        WHERE ep.event_id = ? AND p.sync_status != ?
        ORDER BY p.name COLLATE NOCASE
      ''', [row['id'], statusDeleted]);

      events.add(EventModel.fromMap(row, players.map(Player.fromMap).toList()));
    }
    return events;
  }

  // Cria (id nulo) ou edita um evento junto com a lista de jogadores (N:N).
  Future<void> saveEvent({
    int? id,
    required String name,
    required DateTime date,
    required Set<int> playerIds,
  }) async {
    final db = await DatabaseHelper.database;

    await db.transaction((txn) async {
      final values = {'name': name.trim(), 'date': date.toUtc().toIso8601String()};

      int eventId;
      if (id == null) {
        eventId = await txn.insert('events', {...values, 'sync_status': statusCreated});
      } else {
        final current = await txn.query('events', where: 'id = ?', whereArgs: [id]);
        final status = current.first['sync_status'] == statusCreated ? statusCreated : statusUpdated;
        await txn.update('events', {...values, 'sync_status': status}, where: 'id = ?', whereArgs: [id]);
        eventId = id;
      }

      await txn.delete('event_players', where: 'event_id = ?', whereArgs: [eventId]);
      for (final playerId in playerIds) {
        await txn.insert('event_players', {'event_id': eventId, 'player_id': playerId});
      }
    });
  }

  Future<void> deleteEvent(int id) async {
    final db = await DatabaseHelper.database;
    final current = await db.query('events', where: 'id = ?', whereArgs: [id]);

    if (current.first['sync_status'] == statusCreated) {
      await db.delete('events', where: 'id = ?', whereArgs: [id]);
    } else {
      await db.update('events', {'sync_status': statusDeleted}, where: 'id = ?', whereArgs: [id]);
    }
  }
}
