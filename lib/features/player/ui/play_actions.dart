import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format.dart';
import '../../../core/motion/hero_cover.dart';
import '../../../core/router/routes.dart';
import '../../../core/widgets/gold_button.dart';
import '../data/playable.dart';
import '../state/player_controller.dart';

/// Start [track] (resuming where it was left) and slide the player up.
/// [coverTag] is the Hero tag of the cover that was tapped, so it grows into
/// the player; tracks that show the blob skip the flight.
void playAndOpen(BuildContext context, WidgetRef ref, Playable track, {Object? coverTag}) {
  ref.read(playerProvider.notifier).play(track);
  context.push(
    Routes.player,
    extra: track.showBlob || coverTag == null ? HeroTags.player : coverTag,
  );
}

/// Gold Play button for detail pages: "Play", "Resume from 04:12", or
/// "Open player" when the track is already playing.
class PlayTrackButton extends ConsumerWidget {
  const PlayTrackButton({super.key, required this.track, this.coverTag, this.label = 'Play'});

  final Playable track;
  final Object? coverTag;
  final String label;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(playerProvider.select((p) => p.track == track));
    final playing = ref.watch(playerProvider.select((p) => p.track == track && p.status.playing));
    final resume = current ? null : ref.read(playerProvider.notifier).resumePosition(track);
    final text = playing
        ? 'Open player'
        : current
            ? 'Continue'
            : resume != null && resume > Duration.zero
                ? 'Resume from ${Format.clock(resume)}'
                : label;
    return GoldButton(
      label: text,
      icon: playing ? Icons.graphic_eq_rounded : Icons.play_arrow_rounded,
      expand: true,
      onPressed: () => playAndOpen(context, ref, track, coverTag: coverTag),
    );
  }
}
