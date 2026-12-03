import 'package:flutter_application_1/database/database_helper.dart';
import 'package:flutter_application_1/models/player.dart';

class EventModel {
  final int id;
  final int? remoteId;
  final String name;
  final DateTime date;
  final List<Player> players;
  final String syncStatus;

  const EventModel({
    required this.id,
    this.remoteId,
    required this.name,
    required this.date,
    this.players = const [],
    this.syncStatus = statusSynced,
  });

  bool get isPending => syncStatus != statusSynced;

  factory EventModel.fromMap(Map<String, Object?> map, List<Player> players) {
    return EventModel(
      id: map['id'] as int,
      remoteId: map['remote_id'] as int?,
      name: map['name'] as String,
      date: DateTime.parse(map['date'] as String),
      players: players,
      syncStatus: map['sync_status'] as String,
    );
  }
}
