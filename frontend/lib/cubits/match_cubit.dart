import 'package:flutter_application_1/cubits/match_state.dart';
import 'package:flutter_application_1/cubits/sync_cubit.dart';
import 'package:flutter_application_1/models/match.dart';
import 'package:flutter_application_1/repositories/match_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class MatchCubit extends Cubit<MatchState> {
  final MatchRepository repository;
  final SyncCubit syncCubit;
  List<MatchModel> _matches = [];

  MatchCubit({required this.repository, required this.syncCubit}) : super(MatchInitial());

  Future<void> getAllMatches() async {
    try {
      if (state is! MatchLoaded) emit(MatchLoading());
      _matches = await repository.getAllMatches();
      emit(MatchLoaded(List.unmodifiable(_matches)));
    } catch (e) {
      emit(MatchError('Erro ao carregar partidas: $e', matches: List.of(_matches)));
    }
  }

  Future<void> saveMatch({
    int? id,
    required int playerAId,
    required int playerBId,
    required DateTime date,
    required List<List<int>> sets,
  }) async {
    await repository.saveMatch(
      id: id,
      playerAId: playerAId,
      playerBId: playerBId,
      date: date,
      sets: sets,
    );
    await _saved();
  }

  Future<void> deleteMatch(int id) async {
    try {
      await repository.deleteMatch(id);
      await _saved();
    } catch (e) {
      emit(MatchError('Erro ao excluir partida: $e', matches: List.of(_matches)));
    }
  }

  Future<void> _saved() async {
    await getAllMatches();
    syncCubit.sync();
  }
}
