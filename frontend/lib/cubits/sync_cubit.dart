import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_application_1/cubits/sync_state.dart';
import 'package:flutter_application_1/services/sync_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SyncCubit extends Cubit<SyncState> {
  final SyncService service;
  StreamSubscription? _subscription;

  SyncCubit({required this.service}) : super(const SyncInitial());

  // Sincroniza ao abrir o app e de novo toda vez que a internet voltar.
  void start() {
    _subscription = Connectivity().onConnectivityChanged.listen((_) => sync());
    sync();
  }

  Future<void> sync() async {
    if (state is SyncInProgress) return;

    final connection = await Connectivity().checkConnectivity();
    if (connection.contains(ConnectivityResult.none)) {
      emit(SyncOffline(pendingCount: await service.pendingCount()));
      return;
    }

    emit(SyncInProgress(pendingCount: state.pendingCount));
    try {
      await service.synchronize();
      emit(SyncDone(pendingCount: await service.pendingCount()));
    } catch (e) {
      emit(SyncError('Não foi possível conectar à API', pendingCount: await service.pendingCount()));
    }
  }

  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
}
