import 'package:flutter/material.dart';

import '../../../core/widgets/tab_placeholder.dart';
import '../../../mock/mock_assets.dart';

class CommunityScreen extends StatelessWidget {
  const CommunityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const TabPlaceholder(
      eyebrow: 'Community',
      title: 'Groups, book clubs\nand live events',
      imageAsset: Photos.categoryGroups,
      cardTitle: 'Find your people',
      cardSubtitle: 'Coming soon',
    );
  }
}
