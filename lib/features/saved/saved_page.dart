import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/layout.dart';
import '../../mock/mock_assets.dart';
import '../audio/data/audio_repository.dart';
import '../audio/ui/audio_tiles.dart';
import '../podcast/data/podcast_repository.dart';
import '../podcast/ui/episode_tiles.dart';
import 'saved_controller.dart';

/// Profile → Saved: episodes and Stan's audio, most recently saved first.
class SavedPage extends ConsumerWidget {
  const SavedPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(savedProvider);
    final episodes = {for (final e in ref.watch(episodesProvider).value ?? const []) e.id: e};
    final audio = {for (final a in ref.watch(audioPostsProvider).value ?? const []) a.id: a};
    final savedEpisodes = [
      for (final s in saved)
        if (s.kind == SavedKind.episode && episodes[s.id] != null) episodes[s.id]!,
    ];
    final savedAudio = [
      for (final s in saved)
        if (s.kind == SavedKind.audio && audio[s.id] != null) audio[s.id]!,
    ];
    return DetailScaffold(
      children: [
        Text('Saved', style: AppText.display(size: 34)),
        if (saved.isEmpty) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: AspectRatio(aspectRatio: 4 / 3, child: Image.asset(Photos.empty3, fit: BoxFit.cover, excludeFromSemantics: true)),
          ),
          Text(
            'Nothing saved yet. Tap Save on an episode or one of Stan\'s audios to keep it here.',
            textAlign: TextAlign.center,
            style: AppText.body(size: 15, color: context.colors.textSecondary),
          ),
        ],
        if (savedEpisodes.isNotEmpty) ...[
          Text('Episodes', style: AppText.sub(context)),
          for (final e in savedEpisodes) EpisodeRow(key: ValueKey('e-${e.id}'), episode: e),
        ],
        if (savedAudio.isNotEmpty) ...[
          Text('Stan\'s audio', style: AppText.sub(context)),
          for (final a in savedAudio) AudioRow(key: ValueKey('a-${a.id}'), post: a),
        ],
      ],
    );
  }
}
