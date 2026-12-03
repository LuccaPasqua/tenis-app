import 'package:flutter_application_1/models/match.dart';

class MatchFormState {
  static const Object _unset = Object();

  final int? editingMatchId;
  final int? playerAId;
  final int? playerBId;
  final DateTime date;
  final String set1A;
  final String set1B;
  final String set2A;
  final String set2B;
  final String set3A;
  final String set3B;
  final bool isSubmitting;
  final String? errorMessage;
  final bool saved;

  MatchFormState({
    this.editingMatchId,
    this.playerAId,
    this.playerBId,
    DateTime? date,
    this.set1A = '',
    this.set1B = '',
    this.set2A = '',
    this.set2B = '',
    this.set3A = '',
    this.set3B = '',
    this.isSubmitting = false,
    this.errorMessage,
    this.saved = false,
  }) : date = date ?? DateTime.now();

  factory MatchFormState.fromMatch(MatchModel match) {
    String games(int index, bool playerA) {
      if (match.sets.length <= index) return '';
      final set = match.sets[index];
      return (playerA ? set.gamesPlayerA : set.gamesPlayerB).toString();
    }

    return MatchFormState(
      editingMatchId: match.id,
      playerAId: match.playerAId,
      playerBId: match.playerBId,
      date: match.date.toLocal(),
      set1A: games(0, true),
      set1B: games(0, false),
      set2A: games(1, true),
      set2B: games(1, false),
      set3A: games(2, true),
      set3B: games(2, false),
    );
  }

  bool get isEditing => editingMatchId != null;

  MatchFormState copyWith({
    Object? playerAId = _unset,
    Object? playerBId = _unset,
    DateTime? date,
    String? set1A,
    String? set1B,
    String? set2A,
    String? set2B,
    String? set3A,
    String? set3B,
    bool? isSubmitting,
    Object? errorMessage = _unset,
    bool? saved,
  }) {
    return MatchFormState(
      editingMatchId: editingMatchId,
      playerAId: playerAId == _unset ? this.playerAId : playerAId as int?,
      playerBId: playerBId == _unset ? this.playerBId : playerBId as int?,
      date: date ?? this.date,
      set1A: set1A ?? this.set1A,
      set1B: set1B ?? this.set1B,
      set2A: set2A ?? this.set2A,
      set2B: set2B ?? this.set2B,
      set3A: set3A ?? this.set3A,
      set3B: set3B ?? this.set3B,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: errorMessage == _unset ? this.errorMessage : errorMessage as String?,
      saved: saved ?? this.saved,
    );
  }
}
