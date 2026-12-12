import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/layout.dart';

/// The documents behind Profile → About.
enum AboutDoc {
  terms('Terms of Use'),
  privacy('Privacy'),
  rules('Community rules'),
  contact('Contact');

  const AboutDoc(this.title);
  final String title;

  static AboutDoc? byName(String name) => values.where((d) => d.name == name).firstOrNull;
}

/// Terms, privacy, community rules and contact. Final legal text and the
/// contact address are added before launch.
class AboutPage extends StatelessWidget {
  const AboutPage({super.key, required this.doc});

  final AboutDoc doc;

  static const _rules = [
    'Be kind. Disagree with ideas, not people.',
    'Mark spoilers.',
    'No spam, harassment or hate.',
    'Only share what you own or have the right to share.',
    'Report anything harmful. We review reports within 24 hours.',
  ];

  static const _privacy = [
    'Right now everything you do in Qualia stays on this phone: your profile, journal, plan, progress, saved items and book club posts.',
    'Your journal is private. It is never shown to anyone else.',
    'Signing out or deleting your account removes your data from this phone.',
  ];

  @override
  Widget build(BuildContext context) {
    final (intro, points) = switch (doc) {
      AboutDoc.terms => ('The full Terms of Use will be published here before launch.', const <String>[]),
      AboutDoc.privacy => ('The full privacy policy will be published here before launch. For now:', _privacy),
      AboutDoc.rules => ('A few ground rules keep Qualia a kind place.', _rules),
      AboutDoc.contact => ('A way to reach the Qualia team will be added here before launch.', const <String>[]),
    };
    return DetailScaffold(
      children: [
        Text(doc.title, style: AppText.display(size: 34)),
        Text(intro, style: AppText.body(size: 15, color: context.colors.textSecondary).copyWith(height: 1.5)),
        if (points.isNotEmpty)
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final p in points)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 7, right: 10),
                          child: Icon(Icons.circle, size: 6, color: context.colors.accent),
                        ),
                        Expanded(child: Text(p, style: AppText.body(size: 15).copyWith(height: 1.45))),
                      ],
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
