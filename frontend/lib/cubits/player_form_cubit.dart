import 'package:flutter_application_1/cubits/player_cubit.dart';
import 'package:flutter_application_1/cubits/player_form_state.dart';
import 'package:flutter_application_1/models/player.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

class PlayerFormCubit extends Cubit<PlayerFormState> {
  final PlayerCubit playerCubit;
  final Player? initialPlayer;

  PlayerFormCubit({required this.playerCubit, this.initialPlayer})
      : super(PlayerFormState(
          name: initialPlayer?.name ?? '',
          existingImgUrl: initialPlayer?.imgUrl,
          existingLocalImage: initialPlayer?.localImage,
        ));

  bool get isEditing => initialPlayer != null;

  void nameChanged(String value) => emit(state.copyWith(name: value, clearError: true));

  // Recurso nativo: abre a câmera ou a galeria do aparelho.
  Future<void> pickImage(ImageSource source) async {
    try {
      final image = await ImagePicker().pickImage(source: source, maxWidth: 1024, imageQuality: 80);
      if (image != null) emit(state.copyWith(pickedImage: image, clearError: true));
    } catch (e) {
      emit(state.copyWith(errorMessage: 'Sem permissão para acessar a câmera/galeria.'));
    }
  }

  Future<void> savePlayer() async {
    if (state.name.trim().length < 3) {
      emit(state.copyWith(errorMessage: 'O nome precisa ter ao menos 3 caracteres.'));
      return;
    }

    emit(state.copyWith(isSubmitting: true, clearError: true));

    try {
      if (isEditing) {
        await playerCubit.editPlayer(initialPlayer!.id!, state.name, imagePath: state.pickedImage?.path);
      } else {
        await playerCubit.createPlayer(state.name, imagePath: state.pickedImage?.path);
      }
      emit(state.copyWith(isSubmitting: false, saved: true));
    } catch (e) {
      emit(state.copyWith(isSubmitting: false, errorMessage: e.toString()));
    }
  }
}
