import 'package:flutter/material.dart';

import '../../../core/widgets/tab_placeholder.dart';
import '../../../mock/mock_assets.dart';

class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const TabPlaceholder(
      eyebrow: 'Explore',
      title: 'Meditations, walks\nand soundscapes',
      imageAsset: Photos.categorySoundscapes,
      cardTitle: 'Search and browse',
      cardSubtitle: 'Coming soon',
    );
  }
}
