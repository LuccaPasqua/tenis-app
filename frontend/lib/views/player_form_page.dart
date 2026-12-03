import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/cubits/player_cubit.dart';
import 'package:flutter_application_1/cubits/player_form_cubit.dart';
import 'package:flutter_application_1/cubits/player_form_state.dart';
import 'package:flutter_application_1/models/player.dart';
import 'package:flutter_application_1/views/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

class PlayerFormPage extends StatefulWidget {
  final Player? playerForEdit;

  const PlayerFormPage({super.key, this.playerForEdit});

  static Route<void> route(BuildContext context, {Player? player}) {
    final playerCubit = context.read<PlayerCubit>();

    return MaterialPageRoute(
      builder: (_) => BlocProvider<PlayerFormCubit>(
        create: (_) => PlayerFormCubit(playerCubit: playerCubit, initialPlayer: player),
        child: PlayerFormPage(playerForEdit: player),
      ),
    );
  }

  @override
  State<PlayerFormPage> createState() => _PlayerFormPageState();
}

class _PlayerFormPageState extends State<PlayerFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;

  bool get _isEditing => widget.playerForEdit != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.playerForEdit?.name ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Widget _buildImagePreview(PlayerFormState state) {
    if (state.pickedImage != null) {
      return Image.file(File(state.pickedImage!.path), fit: BoxFit.cover);
    }

    if (state.existingLocalImage != null) {
      return Image.file(File(state.existingLocalImage!), fit: BoxFit.cover);
    }

    if (state.existingImgUrl != null && state.existingImgUrl!.isNotEmpty) {
      return Image.network(
        state.existingImgUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const Icon(Icons.person, size: 56),
      );
    }

    return const Icon(Icons.add_a_photo, size: 48);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PlayerFormCubit, PlayerFormState>(
      listenWhen: (previous, current) =>
          previous.errorMessage != current.errorMessage || current.saved,
      listener: (context, state) {
        if (state.saved) {
          showMessage(
            context,
            _isEditing ? 'Jogador atualizado com sucesso!' : 'Jogador criado com sucesso!',
          );
          Navigator.of(context).pop();
        } else if (state.errorMessage != null) {
          showMessage(context, state.errorMessage!);
        }
      },
      builder: (context, state) {
        final cubit = context.read<PlayerFormCubit>();

        return Scaffold(
          appBar: AppBar(
            backgroundColor: AppColors.player,
            foregroundColor: Colors.white,
            title: Text(_isEditing ? 'Editar jogador' : 'Novo jogador'),
          ),
          body: SafeArea(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Center(
                    child: Container(
                      width: 140,
                      height: 140,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.black, width: 2),
                      ),
                      child: _buildImagePreview(state),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        onPressed: state.isSubmitting
                            ? null
                            : () => cubit.pickImage(ImageSource.camera),
                        icon: const Icon(Icons.photo_camera),
                        label: const Text('Câmera'),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton.icon(
                        onPressed: state.isSubmitting
                            ? null
                            : () => cubit.pickImage(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library),
                        label: const Text('Galeria'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Nome do jogador'),
                    onChanged: cubit.nameChanged,
                    validator: (value) {
                      if (value == null || value.trim().length < 3) {
                        return 'Nome precisa ter ao menos 3 caracteres.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.player,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: state.isSubmitting
                          ? null
                          : () {
                              if (_formKey.currentState!.validate()) {
                                cubit.nameChanged(_nameController.text);
                                cubit.savePlayer();
                              }
                            },
                      child: state.isSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(_isEditing ? 'Salvar edição' : 'Criar jogador'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
