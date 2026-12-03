import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_application_1/views/widgets.dart';
import 'package:flutter_application_1/cubits/match_cubit.dart';
import 'package:flutter_application_1/cubits/match_form_cubit.dart';
import 'package:flutter_application_1/cubits/match_form_state.dart';
import 'package:flutter_application_1/cubits/player_cubit.dart';
import 'package:flutter_application_1/cubits/player_state.dart';
import 'package:flutter_application_1/models/match.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class MatchFormPage extends StatelessWidget {
  final MatchModel? matchForEdit;

  const MatchFormPage({super.key, this.matchForEdit});

  static Route<void> route(BuildContext context, {MatchModel? match}) {
    final matchCubit = context.read<MatchCubit>();

    return MaterialPageRoute(
      builder: (_) => BlocProvider<MatchFormCubit>(
        create: (_) => MatchFormCubit(matchCubit: matchCubit, initialMatch: match),
        child: MatchFormPage(matchForEdit: match),
      ),
    );
  }

  // Opções dos dropdowns. Ao editar uma partida antiga, inclui também
  // jogadores que já foram removidos, para o campo não ficar vazio.
  Map<int, String> _playerOptions(BuildContext context) {
    final playerState = context.watch<PlayerCubit>().state;
    final options = <int, String>{
      if (playerState is PlayerLoaded)
        for (final p in playerState.players) p.id!: p.name,
    };

    final match = matchForEdit;
    if (match != null) {
      options.putIfAbsent(match.playerAId, () => match.playerAName);
      options.putIfAbsent(match.playerBId, () => match.playerBName);
    }
    return options;
  }

  Future<void> _pickDate(BuildContext context, MatchFormState state) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: state.date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && context.mounted) {
      context.read<MatchFormCubit>().dateChanged(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final options = _playerOptions(context);
    final items = options.entries
        .map((e) => DropdownMenuItem<int>(value: e.key, child: Text(e.value)))
        .toList();

    return BlocConsumer<MatchFormCubit, MatchFormState>(
      listenWhen: (previous, current) =>
          previous.errorMessage != current.errorMessage || current.saved,
      listener: (context, state) {
        if (state.saved) {
          showMessage(
            context,
            state.isEditing ? 'Partida atualizada!' : 'Partida registrada!',
          );
          Navigator.of(context).pop();
        } else if (state.errorMessage != null) {
          showMessage(context, state.errorMessage!);
        }
      },
      builder: (context, state) {
        final cubit = context.read<MatchFormCubit>();
        final enabled = !state.isSubmitting;

        return Scaffold(
          appBar: AppBar(
            backgroundColor: AppColors.match,
            foregroundColor: Colors.white,
            title: Text(state.isEditing ? 'Editar partida' : 'Nova partida'),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                DropdownButtonFormField<int>(
                  initialValue: state.playerAId,
                  decoration: const InputDecoration(labelText: 'Jogador A'),
                  items: items,
                  onChanged: enabled ? cubit.playerAChanged : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  initialValue: state.playerBId,
                  decoration: const InputDecoration(labelText: 'Jogador B'),
                  items: items,
                  onChanged: enabled ? cubit.playerBChanged : null,
                ),
                const SizedBox(height: 12),
                ListTile(
                  tileColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    side: const BorderSide(color: Colors.black26),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  leading: const Icon(Icons.calendar_today),
                  title: Text('Data: ${formatDate(state.date)}'),
                  trailing: const Icon(Icons.edit_calendar),
                  onTap: enabled ? () => _pickDate(context, state) : null,
                ),
                const SizedBox(height: 20),
                const Text(
                  'Placar (games por set)',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                _SetRow(
                  label: 'Set 1',
                  valueA: state.set1A,
                  valueB: state.set1B,
                  onChangedA: cubit.set1AChanged,
                  onChangedB: cubit.set1BChanged,
                  enabled: enabled,
                ),
                _SetRow(
                  label: 'Set 2',
                  valueA: state.set2A,
                  valueB: state.set2B,
                  onChangedA: cubit.set2AChanged,
                  onChangedB: cubit.set2BChanged,
                  enabled: enabled,
                ),
                _SetRow(
                  label: 'Set 3',
                  valueA: state.set3A,
                  valueB: state.set3B,
                  onChangedA: cubit.set3AChanged,
                  onChangedB: cubit.set3BChanged,
                  enabled: enabled,
                  hint: 'opcional',
                ),
                const SizedBox(height: 4),
                const Text(
                  'Set válido: 6x0 a 6x4, 7x5 ou 7x6. Vence quem ganhar 2 sets.',
                  style: TextStyle(color: Colors.black54, fontSize: 12),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.match,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: enabled ? cubit.saveMatch : null,
                    child: state.isSubmitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(state.isEditing ? 'Salvar edição' : 'Registrar partida'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SetRow extends StatelessWidget {
  final String label;
  final String valueA;
  final String valueB;
  final ValueChanged<String> onChangedA;
  final ValueChanged<String> onChangedB;
  final bool enabled;
  final String? hint;

  const _SetRow({
    required this.label,
    required this.valueA,
    required this.valueB,
    required this.onChangedA,
    required this.onChangedB,
    required this.enabled,
    this.hint,
  });

  Widget _field(String initial, String labelText, ValueChanged<String> onChanged) {
    return Expanded(
      child: TextFormField(
        initialValue: initial,
        enabled: enabled,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(1),
        ],
        textAlign: TextAlign.center,
        decoration: InputDecoration(labelText: labelText, hintText: hint, isDense: true),
        onChanged: onChanged,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          SizedBox(width: 56, child: Text(label)),
          _field(valueA, 'Jogador A', onChangedA),
          const SizedBox(width: 12),
          _field(valueB, 'Jogador B', onChangedB),
        ],
      ),
    );
  }
}
