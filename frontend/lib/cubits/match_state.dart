import 'package:flutter_application_1/models/match.dart';

sealed class MatchState {}

final class MatchInitial extends MatchState {}

final class MatchLoading extends MatchState {}

class MatchLoaded extends MatchState {
  final List<MatchModel> matches;

  MatchLoaded(this.matches);
}

class MatchError extends MatchState {
  final String message;
  final List<MatchModel> matches;

  MatchError(this.message, {this.matches = const []});
}
