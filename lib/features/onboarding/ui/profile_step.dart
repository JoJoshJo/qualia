import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_gradients.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/validators.dart';
import '../../../core/widgets/qualia_avatar.dart';

class ProfileStep extends StatelessWidget {
  const ProfileStep({
    super.key,
    required this.nameController,
    required this.usernameController,
    required this.photo,
    required this.onPhotoChanged,
    required this.onSubmit,
  });

  final TextEditingController nameController;
  final TextEditingController usernameController;
  final Uint8List? photo;
  final ValueChanged<Uint8List?> onPhotoChanged;
  final VoidCallback onSubmit;

  Future<void> _pickPhoto(BuildContext context) async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80,
      );
      if (file == null) return;
      onPhotoChanged(await file.readAsBytes());
    } on PlatformException catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Couldn\'t open your photos (${e.code})')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
      children: [
        Text('Make it yours', style: AppText.display(size: 32)),
        const SizedBox(height: 10),
        Text(
          'This is how others will see you in groups and journeys.',
          style: AppText.body(size: 14, color: AppColors.mist),
        ),
        const SizedBox(height: 28),
        Center(
          child: Semantics(
            button: true,
            label: photo == null ? 'Add a profile photo' : 'Change profile photo',
            child: GestureDetector(
              onTap: () => _pickPhoto(context),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  ListenableBuilder(
                    listenable: nameController,
                    builder: (context, _) => photo == null
                        ? Container(
                            width: 104,
                            height: 104,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: AppGradients.glass,
                              border: Border.all(color: AppColors.glassBorder),
                            ),
                            child: const Icon(
                              Icons.add_a_photo_outlined,
                              color: AppColors.mist,
                              size: 30,
                            ),
                          )
                        : QualiaAvatar(photo: photo, name: nameController.text, size: 104),
                  ),
                  Positioned(
                    right: -2,
                    bottom: -2,
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: AppGradients.gold,
                        border: Border.all(color: AppColors.base, width: 2),
                      ),
                      child: Icon(
                        photo == null ? Icons.add_rounded : Icons.edit_rounded,
                        size: 18,
                        color: AppColors.base,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (photo != null)
          Center(
            child: TextButton(
              onPressed: () => onPhotoChanged(null),
              child: const Text('Remove photo'),
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text('Photo is optional', textAlign: TextAlign.center, style: AppText.sub()),
          ),
        const SizedBox(height: 24),
        TextFormField(
          controller: nameController,
          decoration: const InputDecoration(
            labelText: 'Display name',
            prefixIcon: Icon(Icons.person_outline_rounded),
          ),
          textCapitalization: TextCapitalization.words,
          autofillHints: const [AutofillHints.name],
          maxLength: Validators.displayNameMax,
          buildCounter: _noCounter,
          textInputAction: TextInputAction.next,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: Validators.displayName,
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: usernameController,
          decoration: InputDecoration(
            labelText: 'Username',
            prefixText: '@',
            prefixIcon: const Icon(Icons.alternate_email_rounded),
            helperText: '${Validators.usernameMin}–${Validators.usernameMax} characters: '
                'lowercase letters, numbers and _',
            helperStyle: AppText.sub(),
          ),
          autocorrect: false,
          enableSuggestions: false,
          autofillHints: const [AutofillHints.newUsername],
          inputFormatters: [
            _LowerCaseFormatter(),
            LengthLimitingTextInputFormatter(Validators.usernameMax),
          ],
          textInputAction: TextInputAction.done,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: Validators.username,
          onFieldSubmitted: (_) => onSubmit(),
        ),
      ],
    );
  }

  static Widget? _noCounter(
    BuildContext context, {
    required int currentLength,
    required bool isFocused,
    required int? maxLength,
  }) =>
      null;
}

class _LowerCaseFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) =>
      newValue.copyWith(text: newValue.text.toLowerCase());
}
