import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/cubits/event_cubit.dart';
import 'package:flutter_application_1/cubits/match_cubit.dart';
import 'package:flutter_application_1/cubits/player_cubit.dart';
import 'package:flutter_application_1/cubits/sync_cubit.dart';
import 'package:flutter_application_1/cubits/sync_state.dart';
import 'package:flutter_application_1/views/event_page.dart';
import 'package:flutter_application_1/views/match_page.dart';
import 'package:flutter_application_1/views/player_page.dart';
import 'package:flutter_application_1/views/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  // As 3 telas principais
  final List<Widget> _pages = const [
    MatchPage(),
    EventPage(),
    PlayerPage(),
  ];

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Primeiro mostra o que já está no SQLite, depois sincroniza.
      context.read<PlayerCubit>().getAllPlayers();
      context.read<MatchCubit>().getAllMatches();
      context.read<EventCubit>().getAllEvents();
      context.read<SyncCubit>().start();
    });
  }

  void _reloadAll() {
    context.read<PlayerCubit>().getAllPlayers();
    context.read<MatchCubit>().getAllMatches();
    context.read<EventCubit>().getAllEvents();
  }

  void _onSelectTab(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Ao fim de cada sincronização o SQLite pode ter dados novos do servidor,
    // então as listas são recarregadas.
    return BlocListener<SyncCubit, SyncState>(
      listenWhen: (previous, current) => previous is SyncInProgress,
      listener: (context, state) => _reloadAll(),
      child: Scaffold(
        body: Column(
          children: [
            const SafeArea(bottom: false, child: SyncBanner()),
            Expanded(
              child: IndexedStack(
                index: _currentIndex,
                children: _pages,
              ),
            ),
            TennisBottom(
              currentIndex: _currentIndex,
              onSelect: _onSelectTab,
            ),
          ],
        ),
      ),
    );
  }
}

class TennisBottom extends StatelessWidget {
  const TennisBottom({
    super.key,
    required this.currentIndex,
    required this.onSelect,
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;

  Widget _buildNavButton({
    required int index,
    required String label,
    required Color color,
  }) {
    final bool isSelected = currentIndex == index;

    return Expanded(
      child: SizedBox(
        height: 72,
        child: ElevatedButton(
          onPressed: () => onSelect(index),
          style: ElevatedButton.styleFrom(
            backgroundColor: color,
            foregroundColor: Colors.white,
            elevation: isSelected ? 6 : 0,
            side: BorderSide(
              color: Colors.black,
              width: isSelected ? 3.5 : 2,
            ),
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.zero,
            ),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Row(
        children: [
          _buildNavButton(index: 0, label: 'PARTIDA', color: AppColors.match),
          const SizedBox(width: 3),
          _buildNavButton(index: 1, label: 'EVENTO', color: AppColors.event),
          const SizedBox(width: 3),
          _buildNavButton(index: 2, label: 'JOGADOR', color: AppColors.player),
        ],
      ),
    );
  }
}

// Faixa no topo que mostra se o app está online e quantas alterações
// faltam enviar para a API.
class SyncBanner extends StatelessWidget {
  const SyncBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SyncCubit, SyncState>(
      builder: (context, state) {
        final pending = state.pendingCount > 0 ? ' • ${state.pendingCount} pendente(s)' : '';

        final (Color color, String text) = switch (state) {
          SyncInitial() => (Colors.grey, 'Iniciando...'),
          SyncInProgress() => (Colors.blueGrey, 'Sincronizando...'),
          SyncOffline() => (Colors.red.shade700, 'Offline$pending'),
          SyncError() => (Colors.red.shade700, state.message),
          SyncDone() => (Colors.green.shade700, 'Sincronizado$pending'),
        };

        return Material(
          color: color,
          child: ListTile(
            dense: true,
            visualDensity: VisualDensity.compact,
            title: Text(text, style: const TextStyle(color: Colors.white)),
            trailing: IconButton(
              icon: const Icon(Icons.refresh, color: Colors.white),
              onPressed: () => context.read<SyncCubit>().sync(),
            ),
          ),
        );
      },
    );
  }
}
