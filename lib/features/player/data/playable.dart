import '../../audio/data/audio_post.dart';
import '../../podcast/data/episode.dart';

enum PlayableKind { episode, audio }

/// Something the voice player can play: a podcast episode or one of Stan's
/// audio posts. Ambient sounds go through the mixer instead.
class Playable {
  const Playable({
    required this.id,
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.audioAsset,
    this.artAsset,
    this.durationHint,
    this.showBlob = false,
    this.counts = true,
  });

  factory Playable.episode(Episode e) => Playable(
        id: e.id,
        kind: PlayableKind.episode,
        title: e.title,
        subtitle: 'Episode ${e.number} · The Qualia Experience',
        audioAsset: e.audioAsset,
        artAsset: e.imageAsset,
        durationHint: Duration(seconds: e.durationSec),
      );

  factory Playable.audio(AudioPost p) => Playable(
        id: p.id,
        kind: PlayableKind.audio,
        title: p.title,
        subtitle: '${p.authorName} · ${p.category.label}',
        audioAsset: p.audioAsset,
        artAsset: p.coverAsset,
        durationHint: Duration(seconds: p.durationSec),
        // Guided practice shows the breathing blob instead of the cover.
        showBlob: switch (p.category) {
          AudioCategory.meditation || AudioCategory.breathing || AudioCategory.sleep => true,
          _ => false,
        },
      );

  final String id;
  final PlayableKind kind;
  final String title;

  /// Eyebrow line, e.g. "Episode 24 · The Qualia Experience".
  final String subtitle;

  /// Bundled asset for now; the RSS / Storage URL later.
  final String audioAsset;
  final String? artAsset;

  /// From the feed / database; the player's own duration wins once loaded.
  final Duration? durationHint;
  final bool showBlob;

  /// False for an admin preview: not logged as practice, no finish sheet,
  /// position not saved.
  final bool counts;

  /// An admin listening to a post before (or after) publishing it.
  factory Playable.preview(AudioPost p) => Playable(
        id: 'preview:${p.id}',
        kind: PlayableKind.audio,
        title: p.title,
        subtitle: 'Preview',
        audioAsset: p.audioAsset,
        artAsset: p.coverAsset,
        durationHint: Duration(seconds: p.durationSec),
        counts: false,
      );

  /// Unique across kinds; used for saved positions.
  String get key => '${kind.name}:$id';

  /// Speed control is for podcasts only.
  bool get allowSpeed => kind == PlayableKind.episode;

  @override
  bool operator ==(Object other) => other is Playable && other.key == key;

  @override
  int get hashCode => key.hashCode;
}
