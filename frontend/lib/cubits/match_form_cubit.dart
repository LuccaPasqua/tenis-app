import 'package:flutter_application_1/cubits/match_cubit.dart';
import 'package:flutter_application_1/cubits/match_form_state.dart';
import 'package:flutter_application_1/models/match.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class MatchFormCubit extends Cubit<MatchFormState> {
  final MatchCubit matchCubit;

  MatchFormCubit({required this.matchCubit, MatchModel? initialMatch})
      : super(initialMatch == null ? MatchFormState() : MatchFormState.fromMatch(initialMatch));

  void playerAChanged(int? id) => emit(state.copyWith(playerAId: id, errorMessage: null));
  void playerBChanged(int? id) => emit(state.copyWith(playerBId: id, errorMessage: null));
  void dateChanged(DateTime date) => emit(state.copyWith(date: date, errorMessage: null));

  void set1AChanged(String value) => emit(state.copyWith(set1A: value));
  void set1BChanged(String value) => emit(state.copyWith(set1B: value));
  void set2AChanged(String value) => emit(state.copyWith(set2A: value));
  void set2BChanged(String value) => emit(state.copyWith(set2B: value));
  void set3AChanged(String value) => emit(state.copyWith(set3A: value));
  void set3BChanged(String value) => emit(state.copyWith(set3B: value));

  Future<void> saveMatch() async {
    if (state.playerAId == null || state.playerBId == null) {
      emit(state.copyWith(errorMessage: 'Selecione Jogador A e Jogador B.'));
      return;
    }

    // Monta a lista de sets preenchidos. O set 3 é opcional.
    final sets = <List<int>>[];
    final scores = [
      [state.set1A, state.set1B],
      [state.set2A, state.set2B],
      [state.set3A, state.set3B],
    ];
    for (var i = 0; i < scores.length; i++) {
      final a = int.tryParse(scores[i][0]);
      final b = int.tryParse(scores[i][1]);
      if (a != null && b != null) {
        sets.add([a, b]);
      } else if (i < 2) {
        emit(state.copyWith(errorMessage: 'Preencha os placares dos Sets 1 e 2.'));
        return;
      }
    }

    emit(state.copyWith(isSubmitting: true, errorMessage: null));

    try {
      await matchCubit.saveMatch(
        id: state.editingMatchId,
        playerAId: state.playerAId!,
        playerBId: state.playerBId!,
        date: state.date,
        sets: sets,
      );
      emit(state.copyWith(isSubmitting: false, saved: true));
    } catch (e) {
      emit(state.copyWith(
        isSubmitting: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      ));
    }
  }
}
