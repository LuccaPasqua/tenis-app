import 'package:flutter_application_1/cubits/player_state.dart';
import 'package:flutter_application_1/cubits/sync_cubit.dart';
import 'package:flutter_application_1/models/player.dart';
import 'package:flutter_application_1/repositories/player_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PlayerCubit extends Cubit<PlayerState> {
  final PlayerRepository repository;
  final SyncCubit syncCubit;
  List<Player> _players = [];

  PlayerCubit({required this.repository, required this.syncCubit}) : super(PlayerInitial());

  Future<void> getAllPlayers() async {
    try {
      if (state is! PlayerLoaded) emit(PlayerLoading());
      _players = await repository.getAllPlayers();
      emit(PlayerLoaded(List.unmodifiable(_players)));
    } catch (e) {
      emit(PlayerError('Erro ao carregar jogadores: $e', players: List.of(_players)));
    }
  }

  Future<void> createPlayer(String name, {String? imagePath}) async {
    await repository.createPlayer(name: name, imagePath: imagePath);
    await _saved();
  }

  Future<void> editPlayer(int id, String name, {String? imagePath}) async {
    await repository.editPlayer(id, name: name, imagePath: imagePath);
    await _saved();
  }

  Future<void> deletePlayer(int id) async {
    try {
      await repository.deletePlayer(id);
      await _saved();
    } catch (e) {
      emit(PlayerError(e.toString().replaceFirst('Exception: ', ''), players: List.of(_players)));
    }
  }

  // Salvou no SQLite: atualiza a lista e tenta mandar para a API.
  Future<void> _saved() async {
    await getAllPlayers();
    syncCubit.sync();
  }
}
