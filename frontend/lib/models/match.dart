import 'package:flutter_application_1/database/database_helper.dart';

class MatchSet {
  final int setNumber;
  final int gamesPlayerA;
  final int gamesPlayerB;

  const MatchSet({
    required this.setNumber,
    required this.gamesPlayerA,
    required this.gamesPlayerB,
  });

  factory MatchSet.fromMap(Map<String, Object?> map) {
    return MatchSet(
      setNumber: map['set_number'] as int,
      gamesPlayerA: map['games_player_a'] as int,
      gamesPlayerB: map['games_player_b'] as int,
    );
  }
}

class MatchModel {
  final int id;
  final int? remoteId;
  final int playerAId;
  final int playerBId;
  final int winnerId;
  final String playerAName;
  final String playerBName;
  final DateTime date;
  final List<MatchSet> sets;
  final String syncStatus;

  const MatchModel({
    required this.id,
    this.remoteId,
    required this.playerAId,
    required this.playerBId,
    required this.winnerId,
    required this.playerAName,
    required this.playerBName,
    required this.date,
    this.sets = const [],
    this.syncStatus = statusSynced,
  });

  bool get isPending => syncStatus != statusSynced;

  factory MatchModel.fromMap(Map<String, Object?> map, List<MatchSet> sets) {
    return MatchModel(
      id: map['id'] as int,
      remoteId: map['remote_id'] as int?,
      playerAId: map['player_a_id'] as int,
      playerBId: map['player_b_id'] as int,
      winnerId: map['winner_id'] as int,
      playerAName: map['player_a_name'] as String,
      playerBName: map['player_b_name'] as String,
      date: DateTime.parse(map['date'] as String),
      sets: sets,
      syncStatus: map['sync_status'] as String,
    );
  }
}
