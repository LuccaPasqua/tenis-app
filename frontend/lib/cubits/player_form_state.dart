import 'package:image_picker/image_picker.dart';

class PlayerFormState {
  final String name;
  final String? existingImgUrl;
  final String? existingLocalImage;
  final XFile? pickedImage;
  final bool isSubmitting;
  final String? errorMessage;
  final bool saved;

  const PlayerFormState({
    this.name = '',
    this.existingImgUrl,
    this.existingLocalImage,
    this.pickedImage,
    this.isSubmitting = false,
    this.errorMessage,
    this.saved = false,
  });

  PlayerFormState copyWith({
    String? name,
    XFile? pickedImage,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
    bool? saved,
  }) {
    return PlayerFormState(
      name: name ?? this.name,
      existingImgUrl: existingImgUrl,
      existingLocalImage: existingLocalImage,
      pickedImage: pickedImage ?? this.pickedImage,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      saved: saved ?? this.saved,
    );
  }
}
