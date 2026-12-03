import 'package:flutter_application_1/cubits/event_state.dart';
import 'package:flutter_application_1/cubits/sync_cubit.dart';
import 'package:flutter_application_1/models/event.dart';
import 'package:flutter_application_1/repositories/event_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class EventCubit extends Cubit<EventState> {
  final EventRepository repository;
  final SyncCubit syncCubit;
  List<EventModel> _events = [];

  EventCubit({required this.repository, required this.syncCubit}) : super(EventInitial());

  Future<void> getAllEvents() async {
    try {
      if (state is! EventLoaded) emit(EventLoading());
      _events = await repository.getAllEvents();
      emit(EventLoaded(List.unmodifiable(_events)));
    } catch (e) {
      emit(EventError('Erro ao carregar eventos: $e', events: List.of(_events)));
    }
  }

  Future<void> saveEvent({
    int? id,
    required String name,
    required DateTime date,
    required Set<int> playerIds,
  }) async {
    await repository.saveEvent(id: id, name: name, date: date, playerIds: playerIds);
    await _saved();
  }

  Future<void> deleteEvent(int id) async {
    try {
      await repository.deleteEvent(id);
      await _saved();
    } catch (e) {
      emit(EventError('Erro ao excluir evento: $e', events: List.of(_events)));
    }
  }

  Future<void> _saved() async {
    await getAllEvents();
    syncCubit.sync();
  }
}
