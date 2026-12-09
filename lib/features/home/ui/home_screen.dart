import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_gradients.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_bottom_nav.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/photo_card.dart';
import '../../../core/widgets/qualia_pill.dart';
import '../../auth/data/session.dart';
import '../../journeys/data/journey_repository.dart';

/// Placeholder Home: greeting, category pills, featured journey from the mock repo.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  static const _categories = ['All', 'Meditate', 'Walks', 'Soundscapes', 'Groups'];
  int _selected = 0;

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 18) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final featured = ref.watch(featuredJourneyProvider);
    final firstName = ref.watch(sessionProvider.select((s) => s.profile?.firstName));
    final greeting = firstName == null ? _greeting : '$_greeting, $firstName';

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          GlassBottomNav.barHeight + GlassBottomNav.margin * 2 +
              MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Text(greeting, style: AppText.sub()),
          const SizedBox(height: 4),
          Text('What are you\nexploring today?', style: AppText.display()),
          const SizedBox(height: 16),
          SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (_, i) => QualiaPill(
                label: _categories[i],
                active: i == _selected,
                onTap: () => setState(() => _selected = i),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('Featured journey', style: AppText.sub()),
          const SizedBox(height: 8),
          featured.when(
            data: (j) => j == null
                ? const SizedBox.shrink()
                : PhotoCard(
                    imageAsset: j.coverAsset,
                    title: j.title,
                    subtitle: '${j.daysCount} days · ${j.audioCount} audio',
                    height: 230,
                    trailing: const _GoldPlayIcon(),
                  ),
            loading: () => const SizedBox(
              height: 230,
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Text('Could not load: $e', style: AppText.sub()),
          ),
          const SizedBox(height: 16),
          GlassCard(
            child: Row(
              children: [
                const Icon(Icons.auto_awesome, color: AppColors.accent),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'More of Home is on its way: continue listening, creators you follow, live events.',
                    style: AppText.sub(size: 13),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GoldPlayIcon extends StatelessWidget {
  const _GoldPlayIcon();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: const BoxDecoration(gradient: AppGradients.gold, shape: BoxShape.circle),
      child: const Icon(Icons.play_arrow_rounded, color: AppColors.base),
    );
  }
}
