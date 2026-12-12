import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/validators.dart';
import '../../../core/widgets/gold_button.dart';
import '../../../core/widgets/layout.dart';
import '../../../core/widgets/qualia_avatar.dart';
import '../../../core/widgets/qualia_pill.dart';
import '../../auth/data/session.dart';
import '../../onboarding/data/interests.dart';

/// Profile → Edit profile: photo, name, username, interests.
class EditProfilePage extends ConsumerStatefulWidget {
  const EditProfilePage({super.key});

  @override
  ConsumerState<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends ConsumerState<EditProfilePage> {
  final _form = GlobalKey<FormState>();
  late final _profile = ref.read(sessionProvider).profile!;
  late final _name = TextEditingController(text: _profile.displayName);
  late final _username = TextEditingController(text: _profile.username);
  late Uint8List? _photo = _profile.photo;
  late final _interests = {..._profile.interests};

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    super.dispose();
  }

  bool get _changed =>
      _name.text.trim() != _profile.displayName ||
      _username.text != _profile.username ||
      _photo != _profile.photo ||
      _interests.length != _profile.interests.length ||
      !_interests.containsAll(_profile.interests);

  bool get _ready => _changed && _interests.length >= kMinInterests;

  Future<void> _pickPhoto() async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      setState(() => _photo = bytes);
    } on PlatformException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Couldn\'t open your photos (${e.code})')));
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    await ref.read(sessionProvider.notifier).updateProfile(_profile.copyWith(
          displayName: _name.text.trim(),
          username: _username.text,
          interests: [for (final i in kInterests) if (_interests.contains(i.label)) i.label],
          photo: _photo,
          clearPhoto: _photo == null,
        ));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile saved.')));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final left = kMinInterests - _interests.length;
    return DetailScaffold(
      bottomBar: GoldButton(label: 'Save', expand: true, onPressed: _ready ? _save : null),
      children: [
        Text('Edit profile', style: AppText.display(size: 34)),
        Center(
          child: Column(
            children: [
              Semantics(
                button: true,
                label: _photo == null ? 'Add a profile photo' : 'Change profile photo',
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: _pickPhoto,
                  child: QualiaAvatar(photo: _photo, name: _name.text, size: 104),
                ),
              ),
              TextButton(
                onPressed: _photo == null ? _pickPhoto : () => setState(() => _photo = null),
                child: Text(_photo == null ? 'Add photo' : 'Remove photo'),
              ),
            ],
          ),
        ),
        Form(
          key: _form,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            children: [
              TextFormField(
                controller: _name,
                onChanged: (_) => setState(() {}),
                textCapitalization: TextCapitalization.words,
                inputFormatters: [LengthLimitingTextInputFormatter(Validators.displayNameMax)],
                decoration: const InputDecoration(labelText: 'Name'),
                validator: Validators.displayName,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _username,
                onChanged: (_) => setState(() {}),
                autocorrect: false,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(Validators.usernameMax),
                  FilteringTextInputFormatter.allow(RegExp('[a-z0-9_]')),
                ],
                decoration: const InputDecoration(labelText: 'Username', prefixText: '@'),
                validator: Validators.username,
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Interests', style: AppText.body(weight: FontWeight.w500)),
            const SizedBox(height: 4),
            Text(
              left > 0 ? 'Pick at least $kMinInterests. $left more to go.' : 'Pick as many as you like.',
              style: AppText.sub(context, size: 13).copyWith(color: left > 0 ? c.accent : null),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 8,
              children: [
                for (final i in kInterests)
                  QualiaPill(
                    label: i.label,
                    active: _interests.contains(i.label),
                    onTap: () => setState(() {
                      if (!_interests.remove(i.label)) _interests.add(i.label);
                    }),
                  ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
