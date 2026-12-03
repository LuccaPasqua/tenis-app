import 'package:flutter_application_1/models/player.dart';

sealed class PlayerState {}

final class PlayerInitial extends PlayerState {}

final class PlayerLoading extends PlayerState {}

class PlayerLoaded extends PlayerState {
  final List<Player> players;

  PlayerLoaded(this.players);
}

class PlayerError extends PlayerState {
  final String message;
  final List<Player> players;

  PlayerError(this.message, {this.players = const []});
}
