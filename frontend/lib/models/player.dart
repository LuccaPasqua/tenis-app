import 'package:flutter_application_1/database/database_helper.dart';

class Player {
  final int? id;
  final int? remoteId;
  final String name;
  final String? imgUrl;

  // Caminho da foto tirada no aparelho, enquanto ainda não foi enviada.
  final String? localImage;
  final int wins;
  final int losses;
  final String syncStatus;

  const Player({
    this.id,
    this.remoteId,
    required this.name,
    this.imgUrl,
    this.localImage,
    this.wins = 0,
    this.losses = 0,
    this.syncStatus = statusCreated,
  });

  bool get isPending => syncStatus != statusSynced;

  factory Player.fromMap(Map<String, Object?> map, {String? localImage}) {
    return Player(
      id: map['id'] as int,
      remoteId: map['remote_id'] as int?,
      name: map['name'] as String,
      imgUrl: map['img_url'] as String?,
      localImage: localImage,
      wins: (map['wins'] as int?) ?? 0,
      losses: (map['losses'] as int?) ?? 0,
      syncStatus: map['sync_status'] as String,
    );
  }
}
