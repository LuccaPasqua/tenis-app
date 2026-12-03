import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/views/widgets.dart';
import 'package:flutter_application_1/cubits/event_cubit.dart';
import 'package:flutter_application_1/cubits/event_state.dart';
import 'package:flutter_application_1/models/event.dart';
import 'package:flutter_application_1/views/event_form_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class EventPage extends StatelessWidget {
  const EventPage({super.key});

  void _openForm(BuildContext context, {EventModel? event}) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => EventFormPage(event: event)));
  }

  Future<void> _delete(BuildContext context, EventModel event) async {
    final confirmed = await confirmDelete(context, 'Excluir o evento "${event.name}"?');
    if (confirmed && context.mounted) {
      context.read<EventCubit>().deleteEvent(event.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'event_fab',
        backgroundColor: AppColors.event,
        foregroundColor: Colors.white,
        onPressed: () => _openForm(context),
        icon: const Icon(Icons.event),
        label: const Text('Novo evento'),
      ),
      body: Column(
        children: [
          const PageHeader(title: 'Eventos', color: AppColors.event),
          Expanded(
            child: BlocConsumer<EventCubit, EventState>(
              listener: (context, state) {
                if (state is EventError && state.events.isNotEmpty) {
                  showMessage(context, state.message);
                }
              },
              builder: (context, state) {
                switch (state) {
                  case EventInitial():
                  case EventLoading():
                    return const LoadingView();

                  case EventError(:final message, :final events) when events.isEmpty:
                    return ErrorView(
                      message: message,
                      onRetry: () => context.read<EventCubit>().getAllEvents(),
                    );

                  case EventError(:final events):
                  case EventLoaded(:final events):
                    if (events.isEmpty) {
                      return const EmptyView('Nenhum evento cadastrado.');
                    }

                    return RefreshIndicator(
                      onRefresh: () => context.read<EventCubit>().getAllEvents(),
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 96),
                        itemCount: events.length,
                        itemBuilder: (context, index) => _EventCard(
                          event: events[index],
                          onTap: () => _openForm(context, event: events[index]),
                          onDelete: () => _delete(context, events[index]),
                        ),
                      ),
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

class _EventCard extends StatelessWidget {
  final EventModel event;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _EventCard({required this.event, required this.onTap, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            event.name,
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        PendingIcon(isPending: event.isPending),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${formatDate(event.date)} • ${event.players.length} jogador(es)',
                      style: const TextStyle(color: Colors.black54),
                    ),
                    if (event.players.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final player in event.players)
                            Chip(
                              avatar: PlayerAvatar(player: player, radius: 12),
                              label: Text(player.name),
                              visualDensity: VisualDensity.compact,
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: onDelete,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
