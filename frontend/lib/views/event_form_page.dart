import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/cubits/event_cubit.dart';
import 'package:flutter_application_1/cubits/player_cubit.dart';
import 'package:flutter_application_1/cubits/player_state.dart';
import 'package:flutter_application_1/models/event.dart';
import 'package:flutter_application_1/views/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class EventFormPage extends StatefulWidget {
  final EventModel? event;

  const EventFormPage({super.key, this.event});

  @override
  State<EventFormPage> createState() => _EventFormPageState();
}

class _EventFormPageState extends State<EventFormPage> {
  late final TextEditingController _nameController;
  late DateTime _date;
  late final Set<int> _playerIds;
  bool _saving = false;

  bool get _isEditing => widget.event != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.event?.name ?? '');
    _date = widget.event?.date.toLocal() ?? DateTime.now();
    _playerIds = {for (final p in widget.event?.players ?? []) p.id!};
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      // Evento novo não pode ser no passado (regra da API).
      firstDate: _isEditing ? DateTime(2000) : today,
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (_nameController.text.trim().length < 3) {
      showMessage(context, 'O nome do evento precisa ter ao menos 3 caracteres.');
      return;
    }

    setState(() => _saving = true);
    try {
      await context.read<EventCubit>().saveEvent(
            id: widget.event?.id,
            name: _nameController.text,
            date: _date,
            playerIds: _playerIds,
          );
      if (!mounted) return;
      showMessage(context, _isEditing ? 'Evento atualizado!' : 'Evento criado!');
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showMessage(context, 'Erro ao salvar evento: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final playerState = context.watch<PlayerCubit>().state;
    final players = playerState is PlayerLoaded ? playerState.players : [];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.event,
        foregroundColor: Colors.white,
        title: Text(_isEditing ? 'Editar evento' : 'Novo evento'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Nome do evento'),
            ),
            const SizedBox(height: 12),
            ListTile(
              tileColor: Colors.white,
              leading: const Icon(Icons.calendar_today),
              title: Text('Data: ${formatDate(_date)}'),
              trailing: const Icon(Icons.edit_calendar),
              onTap: _pickDate,
            ),
            const SizedBox(height: 20),
            Text(
              'Jogadores participantes (${_playerIds.length})',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            if (players.isEmpty) const Text('Nenhum jogador cadastrado ainda.'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final player in players)
                  FilterChip(
                    avatar: PlayerAvatar(player: player, radius: 12),
                    label: Text(player.name),
                    selected: _playerIds.contains(player.id),
                    onSelected: (selected) => setState(() {
                      selected ? _playerIds.add(player.id!) : _playerIds.remove(player.id);
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.event,
                  foregroundColor: Colors.white,
                ),
                onPressed: _saving ? null : _save,
                child: Text(_isEditing ? 'Salvar edição' : 'Criar evento'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
