import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/cubits/player_cubit.dart';
import 'package:flutter_application_1/cubits/player_state.dart';
import 'package:flutter_application_1/models/player.dart';
import 'package:flutter_application_1/views/player_form_page.dart';
import 'package:flutter_application_1/views/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PlayerPage extends StatelessWidget {
  const PlayerPage({super.key});

  void _openForm(BuildContext context, {Player? player}) {
    Navigator.of(context).push(PlayerFormPage.route(context, player: player));
  }

  Future<void> _delete(BuildContext context, Player player) async {
    final confirmed = await confirmDelete(context, 'Excluir o jogador "${player.name}"?');
    if (confirmed && context.mounted) {
      context.read<PlayerCubit>().deletePlayer(player.id!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'player_fab',
        backgroundColor: AppColors.player,
        foregroundColor: Colors.white,
        onPressed: () => _openForm(context),
        icon: const Icon(Icons.person_add),
        label: const Text('Novo jogador'),
      ),
      body: Column(
        children: [
          const PageHeader(title: 'Jogadores', color: AppColors.player),
          Expanded(
            child: BlocConsumer<PlayerCubit, PlayerState>(
              listener: (context, state) {
                if (state is PlayerError && state.players.isNotEmpty) {
                  showMessage(context, state.message);
                }
              },
              builder: (context, state) {
                // Cada estado do cubit tem a sua representação na tela.
                final List<Player> players = switch (state) {
                  PlayerInitial() || PlayerLoading() => const [],
                  PlayerLoaded(:final players) => players,
                  PlayerError(:final players) => players,
                };

                if (state is PlayerInitial || state is PlayerLoading) {
                  return const LoadingView();
                }

                if (state is PlayerError && players.isEmpty) {
                  return ErrorView(
                    message: state.message,
                    onRetry: () => context.read<PlayerCubit>().getAllPlayers(),
                  );
                }

                if (players.isEmpty) {
                  return const EmptyView('Nenhum jogador cadastrado.\nToque em "Novo jogador".');
                }

                return RefreshIndicator(
                  onRefresh: () => context.read<PlayerCubit>().getAllPlayers(),
                  child: ListView.separated(
                    padding: const EdgeInsets.only(bottom: 96),
                    itemCount: players.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final player = players[index];

                      return ListTile(
                        leading: PlayerAvatar(player: player),
                        title: Row(
                          children: [
                            Flexible(child: Text(player.name, overflow: TextOverflow.ellipsis)),
                            const SizedBox(width: 6),
                            PendingIcon(isPending: player.isPending),
                          ],
                        ),
                        subtitle: Text('Vitórias: ${player.wins} | Derrotas: ${player.losses}'),
                        onTap: () => _openForm(context, player: player),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _delete(context, player),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
