import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_card.dart';

class TermsStep extends StatefulWidget {
  const TermsStep({super.key, required this.accepted, required this.onChanged});

  final bool accepted;
  final ValueChanged<bool> onChanged;

  @override
  State<TermsStep> createState() => _TermsStepState();
}

class _TermsStepState extends State<TermsStep> {
  late final _termsTap = TapGestureRecognizer()..onTap = () => _showDoc('Terms of Use');
  late final _rulesTap = TapGestureRecognizer()..onTap = () => _showDoc('Community rules');

  @override
  void dispose() {
    _termsTap.dispose();
    _rulesTap.dispose();
    super.dispose();
  }

  void _showDoc(String title) {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppText.display(size: 24)),
            const SizedBox(height: 12),
            Text(
              'The full text is on its way. It will be published here before launch.',
              style: AppText.body(color: context.colors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final link = AppText.body(size: 14, weight: FontWeight.w500, color: context.colors.accent)
        .copyWith(decoration: TextDecoration.underline, decorationColor: context.colors.accent);

    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
      children: [
        Text('Before we begin', style: AppText.display(size: 32)),
        const SizedBox(height: 10),
        Text(
          'Qualia is a space for honest, curious conversation about the inner life. '
          'A few ground rules keep it that way.',
          style: AppText.body(size: 14, color: context.colors.textSecondary).copyWith(height: 1.5),
        ),
        const SizedBox(height: 24),
        for (final (icon, text) in const [
          (Icons.favorite_outline_rounded, 'Be kind. Disagree with ideas, not people.'),
          (Icons.shield_outlined, 'Report anything harmful. We act within 24 hours.'),
          (Icons.copyright_outlined, 'Only share what you own or have the right to share.'),
          (Icons.lock_outline_rounded, 'Your journal is private unless you choose to share it.'),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 20, color: context.colors.accent),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(text, style: AppText.body(size: 14).copyWith(height: 1.4)),
                ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        GlassCard(
          padding: const EdgeInsets.fromLTRB(8, 10, 16, 10),
          borderColor: widget.accepted ? context.colors.highlightBorder : null,
          onTap: () => widget.onChanged(!widget.accepted),
          child: Row(
            children: [
              Checkbox(
                value: widget.accepted,
                onChanged: (v) => widget.onChanged(v ?? false),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    style: AppText.body(size: 14).copyWith(height: 1.4),
                    children: [
                      const TextSpan(text: 'I agree to the '),
                      TextSpan(text: 'Terms of Use', style: link, recognizer: _termsTap),
                      const TextSpan(text: ' and '),
                      TextSpan(text: 'community rules', style: link, recognizer: _rulesTap),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
