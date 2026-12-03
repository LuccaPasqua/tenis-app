import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/views/widgets.dart';
import 'package:flutter_application_1/cubits/match_cubit.dart';
import 'package:flutter_application_1/cubits/match_state.dart';
import 'package:flutter_application_1/cubits/player_cubit.dart';
import 'package:flutter_application_1/cubits/player_state.dart';
import 'package:flutter_application_1/models/match.dart';
import 'package:flutter_application_1/views/match_form_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class MatchPage extends StatelessWidget {
  const MatchPage({super.key});

  void _openForm(BuildContext context, {MatchModel? match}) {
    final playerState = context.read<PlayerCubit>().state;
    final playerCount = playerState is PlayerLoaded ? playerState.players.length : 0;

    if (match == null && playerCount < 2) {
      showMessage(context, 'Cadastre ao menos 2 jogadores para registrar uma partida.');
      return;
    }

    Navigator.of(context).push(MatchFormPage.route(context, match: match));
  }

  Future<void> _delete(BuildContext context, MatchModel match) async {
    final confirmed = await confirmDelete(
      context,
      'Excluir a partida ${match.playerAName} x ${match.playerBName}?',
    );
    if (confirmed && context.mounted) {
      context.read<MatchCubit>().deleteMatch(match.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'match_fab',
        backgroundColor: AppColors.match,
        foregroundColor: Colors.white,
        onPressed: () => _openForm(context),
        icon: const Icon(Icons.sports_tennis),
        label: const Text('Nova partida'),
      ),
      body: Column(
        children: [
          const PageHeader(title: 'Partidas', color: AppColors.match),
          Expanded(
            child: BlocConsumer<MatchCubit, MatchState>(
              listener: (context, state) {
                if (state is MatchError && state.matches.isNotEmpty) {
                  showMessage(context, state.message);
                }
              },
              builder: (context, state) {
                switch (state) {
                  case MatchInitial():
                  case MatchLoading():
                    return const LoadingView();

                  case MatchError(:final message, :final matches) when matches.isEmpty:
                    return ErrorView(
                      message: message,
                      onRetry: () => context.read<MatchCubit>().getAllMatches(),
                    );

                  case MatchError(:final matches):
                  case MatchLoaded(:final matches):
                    if (matches.isEmpty) {
                      return const EmptyView('Nenhuma partida registrada.');
                    }
                    return _MatchList(
                      matches: matches,
                      onEdit: (match) => _openForm(context, match: match),
                      onDelete: (match) => _delete(context, match),
                    );
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MatchList extends StatelessWidget {
  final List<MatchModel> matches;
  final ValueChanged<MatchModel> onEdit;
  final ValueChanged<MatchModel> onDelete;

  const _MatchList({required this.matches, required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () => context.read<MatchCubit>().getAllMatches(),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 96),
        itemCount: matches.length,
        itemBuilder: (context, index) {
          final match = matches[index];
          final winnerA = match.winnerId == match.playerAId;

          return Card(
            child: InkWell(
              onTap: () => onEdit(match),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                formatDate(match.date),
                                style: const TextStyle(color: Colors.black54, fontSize: 12),
                              ),
                              const SizedBox(width: 6),
                              PendingIcon(isPending: match.isPending),
                            ],
                          ),
                          const SizedBox(height: 6),
                          _ScoreRow(
                            name: match.playerAName,
                            games: match.sets.map((s) => s.gamesPlayerA).toList(),
                            isWinner: winnerA,
                          ),
                          const SizedBox(height: 4),
                          _ScoreRow(
                            name: match.playerBName,
                            games: match.sets.map((s) => s.gamesPlayerB).toList(),
                            isWinner: !winnerA,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => onDelete(match),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// Uma linha do placar: nome do jogador + games de cada set.
class _ScoreRow extends StatelessWidget {
  final String name;
  final List<int> games;
  final bool isWinner;

  const _ScoreRow({required this.name, required this.games, required this.isWinner});

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: 16,
      fontWeight: isWinner ? FontWeight.bold : FontWeight.normal,
    );

    return Row(
      children: [
        SizedBox(
          width: 18,
          child: isWinner
              ? const Icon(Icons.emoji_events, size: 16, color: Colors.amber)
              : null,
        ),
        const SizedBox(width: 4),
        Expanded(child: Text(name, style: style, overflow: TextOverflow.ellipsis)),
        for (final g in games)
          SizedBox(
            width: 28,
            child: Text('$g', style: style, textAlign: TextAlign.center),
          ),
      ],
    );
  }
}
