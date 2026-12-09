import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_gradients.dart';
import '../theme/app_theme.dart';

/// Round profile photo, or the name's initial on gold when there's no photo.
class QualiaAvatar extends StatelessWidget {
  const QualiaAvatar({super.key, this.photo, required this.name, this.size = 88});

  final Uint8List? photo;
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty ? '?' : name.trim().characters.first.toUpperCase();
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: photo == null ? AppGradients.gold : null,
        border: Border.all(color: const Color(0x99D9B26F)),
        boxShadow: const [BoxShadow(color: Color(0x40D9B26F), blurRadius: 30)],
        image: photo == null
            ? null
            : DecorationImage(image: MemoryImage(photo!), fit: BoxFit.cover),
      ),
      alignment: Alignment.center,
      child: photo == null
          ? Text(initial, style: AppText.display(size: size * 0.42, color: AppColors.base))
          : null,
    );
  }
}
