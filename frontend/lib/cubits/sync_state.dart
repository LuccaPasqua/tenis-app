sealed class SyncState {
  final int pendingCount;

  const SyncState({this.pendingCount = 0});
}

class SyncInitial extends SyncState {
  const SyncInitial();
}

class SyncInProgress extends SyncState {
  const SyncInProgress({super.pendingCount});
}

class SyncDone extends SyncState {
  const SyncDone({super.pendingCount});
}

class SyncOffline extends SyncState {
  const SyncOffline({super.pendingCount});
}

class SyncError extends SyncState {
  final String message;

  const SyncError(this.message, {super.pendingCount});
}
