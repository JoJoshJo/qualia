import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/motion/motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/gold_button.dart';
import '../../../core/widgets/layout.dart';
import '../state/club_local.dart';

/// Recommend a book: title, author, why (optional). Saved on the phone for
/// now; Stan picks vote candidates from these later.
class RecommendPage extends ConsumerStatefulWidget {
  const RecommendPage({super.key});

  @override
  ConsumerState<RecommendPage> createState() => _RecommendPageState();
}

class _RecommendPageState extends ConsumerState<RecommendPage> {
  final _title = TextEditingController();
  final _author = TextEditingController();
  final _why = TextEditingController();
  bool _sent = false;

  @override
  void dispose() {
    _title.dispose();
    _author.dispose();
    _why.dispose();
    super.dispose();
  }

  bool get _ready => _title.text.trim().isNotEmpty && _author.text.trim().isNotEmpty;

  Future<void> _submit() async {
    final ok = await ref
        .read(clubLocalProvider.notifier)
        .recommend(title: _title.text, author: _author.text, reason: _why.text);
    if (ok && mounted) {
      FocusScope.of(context).unfocus();
      setState(() => _sent = true);
    }
  }

  void _again() {
    _title.clear();
    _author.clear();
    _why.clear();
    setState(() => _sent = false);
  }

  InputDecoration _field(String label) => InputDecoration(
        labelText: label,
        filled: true,
        fillColor: context.colors.glassFill,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: context.colors.glassBorder),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DetailScaffold(
      bottomBar: _sent
          ? null
          : GoldButton(label: 'Send recommendation', expand: true, onPressed: _ready ? _submit : null),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Recommend a book', style: AppText.body(size: 12, color: c.accent)),
            const SizedBox(height: 4),
            Text('What should we read?', style: AppText.display(size: 32)),
            const SizedBox(height: 6),
            Text(
              'Stan picks next month\'s vote from what members suggest.',
              style: AppText.body(size: 15, color: c.textSecondary),
            ),
          ],
        ),
        AnimatedSwitcher(
          duration: Motion.medium,
          child: _sent
              ? GlassCard(
                  key: const ValueKey('thanks'),
                  borderColor: c.highlightBorder,
                  child: Column(
                    children: [
                      Icon(Icons.check_circle_rounded, color: c.accent, size: 40),
                      const SizedBox(height: 10),
                      Text('Thanks, Stan will see it.', style: AppText.display(size: 22)),
                      const SizedBox(height: 10),
                      TextButton(onPressed: _again, child: const Text('Recommend another')),
                    ],
                  ),
                )
              : Column(
                  key: const ValueKey('form'),
                  children: [
                    TextField(
                      controller: _title,
                      onChanged: (_) => setState(() {}),
                      maxLength: 200,
                      textCapitalization: TextCapitalization.words,
                      decoration: _field('Title'),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _author,
                      onChanged: (_) => setState(() {}),
                      maxLength: 200,
                      textCapitalization: TextCapitalization.words,
                      decoration: _field('Author'),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _why,
                      minLines: 3,
                      maxLines: 6,
                      maxLength: 1000,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: _field('Why this book? (optional)'),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}
