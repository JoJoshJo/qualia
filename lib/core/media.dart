import 'dart:io';

import 'package:flutter/material.dart';

import 'widgets/gold_blob.dart';

/// Bundled assets live under `assets/`; anything else is a file saved on
/// the phone (e.g. audio and covers added in the admin).
bool isAssetPath(String path) => path.startsWith('assets/');

ImageProvider imageFor(String path) => isAssetPath(path) ? AssetImage(path) : FileImage(File(path));

/// A cover image from an asset or a phone file; with none, a gold blob on
/// a soft background.
class CoverImage extends StatelessWidget {
  const CoverImage(this.path, {super.key, this.fit = BoxFit.cover});

  final String? path;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final p = path;
    if (p != null) {
      return Image(
        image: imageFor(p),
        fit: fit,
        errorBuilder: (_, _, _) => const _BlobCover(),
      );
    }
    return const _BlobCover();
  }
}

class _BlobCover extends StatelessWidget {
  const _BlobCover();

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF22344F), Color(0xFF121D2E)],
          ),
        ),
        child: LayoutBuilder(
          builder: (_, c) => Center(child: GoldBlob(size: c.biggest.shortestSide * 0.55, breathe: false)),
        ),
      );
}
