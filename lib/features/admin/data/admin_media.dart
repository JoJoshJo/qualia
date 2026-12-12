import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';

/// An audio file picked in the admin, copied into the app's storage.
class PickedAudio {
  const PickedAudio({required this.path, required this.name, required this.durationSec});

  final String path;

  /// Original file name, e.g. "Morning sit.mp3".
  final String name;

  /// Read from the file.
  final int durationSec;
}

/// Picks files for the admin and keeps a copy the app owns (the picker's
/// copy can be cleared). Storage upload later.
abstract interface class AdminMedia {
  /// MP3 or M4A; null if cancelled. Throws [FormatException] when the
  /// file can't be read as audio.
  Future<PickedAudio?> pickAudio();

  /// A cover image; null if cancelled.
  Future<String?> pickImage();
}

class DeviceAdminMedia implements AdminMedia {
  const DeviceAdminMedia();

  static Future<File> _keep(String from, String name) async {
    final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/admin');
    await dir.create(recursive: true);
    final stamp = DateTime.now().microsecondsSinceEpoch;
    return File(from).copy('${dir.path}/$stamp-${name.replaceAll(RegExp(r'[^\w.\-]'), '_')}');
  }

  @override
  Future<PickedAudio?> pickAudio() async {
    final file = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: const ['mp3', 'm4a']);
    final path = file?.path;
    if (file == null || path == null) return null;
    final kept = await _keep(path, file.name);
    final player = AudioPlayer();
    try {
      final d = await player.setFilePath(kept.path);
      if (d == null || d == Duration.zero) throw const FormatException('Couldn\'t read the length of that file.');
      return PickedAudio(path: kept.path, name: file.name, durationSec: d.inSeconds);
    } on PlayerException {
      throw const FormatException('That file doesn\'t play. Try an MP3 or M4A.');
    } finally {
      await player.dispose();
    }
  }

  @override
  Future<String?> pickImage() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1400, imageQuality: 85);
    if (x == null) return null;
    return (await _keep(x.path, x.name)).path;
  }
}

final adminMediaProvider = Provider<AdminMedia>((ref) => const DeviceAdminMedia());
