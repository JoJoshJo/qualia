import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/gold_button.dart';
import '../../../core/widgets/qualia_avatar.dart';
import '../../admin/data/roles.dart';
import '../../admin/state/admin_controller.dart';
import '../../admin/ui/admin_common.dart';
import '../data/book_club_models.dart';
import '../data/club_rules.dart';
import '../state/club_local.dart';

/// Shown after any report (Apple guideline 1.2).
const reportThanks = 'Thanks. We review reports within 24 hours.';

Future<T?> _sheet<T>(BuildContext context, WidgetBuilder builder) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.colors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SafeArea(top: false, child: builder(context)),
      ),
    );

class _Handle extends StatelessWidget {
  const _Handle();

  @override
  Widget build(BuildContext context) => Center(
        child: Container(
          width: 36,
          height: 4,
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(color: context.colors.track, borderRadius: BorderRadius.circular(2)),
        ),
      );
}

Widget _action(BuildContext context, IconData icon, String label, VoidCallback onTap, {bool danger = false}) {
  final c = context.colors;
  final color = danger ? c.error : c.text;
  return ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Icon(icon, color: danger ? c.error : c.accent),
    title: Text(label, style: AppText.body(size: 15, weight: FontWeight.w500, color: color)),
    onTap: onTap,
  );
}

enum _PostAction { edit, delete, reportPost, reportUser, block, remove }

/// Long-press or ⋯ on a post. Own posts: edit, delete. Others: report the
/// post, report the member, block them.
Future<void> showPostActions(BuildContext context, WidgetRef ref, ThreadPost post) async {
  final mine = ref.read(clubLocalProvider.notifier).isMine(post);
  final mod = ref.read(currentRoleProvider).atLeast(UserRole.moderator);
  final name = post.author.name;
  HapticFeedback.selectionClick();
  final action = await _sheet<_PostAction>(
    context,
    (context) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _Handle(),
          if (mine) ...[
            _action(context, Icons.edit_outlined, 'Edit', () => Navigator.pop(context, _PostAction.edit)),
            _action(context, Icons.delete_outline_rounded, 'Delete',
                () => Navigator.pop(context, _PostAction.delete), danger: true),
          ] else ...[
            _action(context, Icons.flag_outlined, 'Report post', () => Navigator.pop(context, _PostAction.reportPost)),
            _action(context, Icons.person_off_outlined, 'Report $name',
                () => Navigator.pop(context, _PostAction.reportUser)),
            _action(context, Icons.block_rounded, 'Block $name', () => Navigator.pop(context, _PostAction.block),
                danger: true),
          ],
          if (mod && !mine)
            _action(context, Icons.shield_outlined, 'Remove (moderator)',
                () => Navigator.pop(context, _PostAction.remove), danger: true),
        ],
      ),
    ),
  );
  if (action == null || !context.mounted) return;
  switch (action) {
    case _PostAction.remove:
      if (await confirm(context, 'Remove this post?',
              'It\'s hidden for everyone and logged. Replies from others stay under a placeholder.', 'Remove') &&
          context.mounted) {
        await runAdmin(context, () => ref.read(adminProvider.notifier).removePost(post.id), done: 'Post removed.');
      }
    case _PostAction.edit:
      await showEditPost(context, ref, post);
    case _PostAction.delete:
      await confirmDelete(context, ref, post);
    case _PostAction.reportPost:
      await showReportSheet(context, ref, target: ReportTarget.post, targetId: post.id, what: 'this post');
    case _PostAction.reportUser:
      await showReportSheet(context, ref, target: ReportTarget.profile, targetId: post.author.id, what: name);
    case _PostAction.block:
      await confirmBlock(context, ref, post.author);
  }
}

/// Tap a member's name or photo: their card with Report and Block.
Future<void> showMemberSheet(BuildContext context, WidgetRef ref, ClubMember m) async {
  if (m.id == ref.read(clubMeProvider).id) return;
  final action = await _sheet<_PostAction>(
    context,
    (context) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _Handle(),
          QualiaAvatar(name: m.name, size: 64),
          const SizedBox(height: 10),
          Text(m.name, style: AppText.display(size: 24)),
          Text(m.isAdmin ? 'Host' : 'Member', style: AppText.sub(context)),
          const SizedBox(height: 12),
          _action(context, Icons.flag_outlined, 'Report ${m.name}', () => Navigator.pop(context, _PostAction.reportUser)),
          _action(context, Icons.block_rounded, 'Block ${m.name}', () => Navigator.pop(context, _PostAction.block),
              danger: true),
        ],
      ),
    ),
  );
  if (action == null || !context.mounted) return;
  if (action == _PostAction.reportUser) {
    await showReportSheet(context, ref, target: ReportTarget.profile, targetId: m.id, what: m.name);
  } else {
    await confirmBlock(context, ref, m);
  }
}

/// Reason (Spam, Harassment, Hate, Spoilers not marked, Inappropriate,
/// Other) plus optional details; "Other" needs details.
Future<void> showReportSheet(
  BuildContext context,
  WidgetRef ref, {
  required ReportTarget target,
  required String targetId,
  required String what,
}) async {
  final sent = await _sheet<bool>(context, (context) => _ReportForm(target: target, targetId: targetId, what: what));
  if (sent == true && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(reportThanks)));
  }
}

class _ReportForm extends ConsumerStatefulWidget {
  const _ReportForm({required this.target, required this.targetId, required this.what});

  final ReportTarget target;
  final String targetId;
  final String what;

  @override
  ConsumerState<_ReportForm> createState() => _ReportFormState();
}

class _ReportFormState extends ConsumerState<_ReportForm> {
  ReportReason? _reason;
  final _details = TextEditingController();

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  bool get _ready =>
      _reason != null && (_reason != ReportReason.other || _details.text.trim().isNotEmpty);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Handle(),
          Text('Report ${widget.what}', style: AppText.display(size: 24)),
          const SizedBox(height: 4),
          Text('What\'s wrong? Only the team sees this.', style: AppText.sub(context)),
          const SizedBox(height: 8),
          RadioGroup<ReportReason>(
            groupValue: _reason,
            onChanged: (r) => setState(() => _reason = r),
            child: Column(
              children: [
                for (final r in ReportReason.values)
                  RadioListTile<ReportReason>(
                    value: r,
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    activeColor: c.accent,
                    title: Text(r.label, style: AppText.body(size: 15)),
                  ),
              ],
            ),
          ),
          TextField(
            controller: _details,
            onChanged: (_) => setState(() {}),
            maxLines: 3,
            maxLength: 500,
            style: AppText.body(size: 14),
            decoration: InputDecoration(
              labelText: _reason == ReportReason.other ? 'Details (needed)' : 'Details (optional)',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 8),
          GoldButton(
            label: 'Send report',
            expand: true,
            onPressed: !_ready
                ? null
                : () async {
                    await ref
                        .read(clubLocalProvider.notifier)
                        .report(widget.target, widget.targetId, _reason!, _details.text);
                    if (context.mounted) Navigator.pop(context, true);
                  },
          ),
        ],
      ),
    );
  }
}

/// Blocking hides their posts and replies everywhere straight away. Undo:
/// Profile → Settings → Blocked users (or the snackbar).
Future<void> confirmBlock(BuildContext context, WidgetRef ref, ClubMember m) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Block ${m.name}?'),
      content: const Text(
        'You won\'t see their posts or replies anywhere. They aren\'t told. '
        'Undo any time in Profile → Settings → Blocked users.',
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Block')),
      ],
    ),
  );
  if (ok != true) return;
  final ctrl = ref.read(clubLocalProvider.notifier);
  await ctrl.block(m);
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text('${m.name} blocked.'),
    action: SnackBarAction(label: 'Undo', onPressed: () => ctrl.unblock(m.id)),
  ));
}

Future<void> confirmDelete(BuildContext context, WidgetRef ref, ThreadPost post) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Delete this post?'),
      content: Text(post.isReply
          ? 'This can\'t be undone.'
          : 'If others have replied, their replies stay and your post shows as deleted. '
              'This can\'t be undone.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
      ],
    ),
  );
  if (ok == true) await ref.read(clubLocalProvider.notifier).delete(post.id);
}

Future<void> showEditPost(BuildContext context, WidgetRef ref, ThreadPost post) =>
    _sheet<void>(context, (context) => _EditForm(post: post));

class _EditForm extends ConsumerStatefulWidget {
  const _EditForm({required this.post});

  final ThreadPost post;

  @override
  ConsumerState<_EditForm> createState() => _EditFormState();
}

class _EditFormState extends ConsumerState<_EditForm> {
  late final _text = TextEditingController(text: widget.post.body);
  late bool _spoiler = widget.post.spoiler;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final error = ClubRules.postError(_text.text);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Handle(),
          Text('Edit post', style: AppText.display(size: 24)),
          const SizedBox(height: 12),
          TextField(
            controller: _text,
            autofocus: true,
            minLines: 3,
            maxLines: 8,
            onChanged: (_) => setState(() {}),
            inputFormatters: [LengthLimitingTextInputFormatter(ClubRules.maxPost)],
            style: AppText.body(size: 15),
            decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(14))),
          ),
          if (ClubRules.showCounter(_text.text))
            Align(
              alignment: Alignment.centerRight,
              child: Text('${ClubRules.length(_text.text)} / ${ClubRules.maxPost}', style: AppText.sub(context)),
            ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _spoiler,
            activeTrackColor: c.accent,
            onChanged: (v) => setState(() => _spoiler = v),
            title: Text('Contains spoilers', style: AppText.body(size: 15)),
          ),
          GoldButton(
            label: 'Save',
            expand: true,
            onPressed: error != null
                ? null
                : () async {
                    await ref.read(clubLocalProvider.notifier).edit(widget.post.id, _text.text, spoiler: _spoiler);
                    if (context.mounted) Navigator.pop(context);
                  },
          ),
        ],
      ),
    );
  }
}

/// "Be kind. Mark spoilers." from the composer.
Future<void> showCommunityRules(BuildContext context) => _sheet<void>(
      context,
      (context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _Handle(),
            Text('Community rules', style: AppText.display(size: 24)),
            const SizedBox(height: 12),
            for (final (title, body) in const [
              ('Be kind.', 'Disagree with ideas, never with people. Assume good intent.'),
              ('Mark spoilers.', 'Anything past this week\'s chapters goes behind the spoiler switch.'),
              ('No hate or harassment.', 'No slurs, threats, bullying or personal attacks.'),
              ('No spam.', 'No ads, links farming or repeated posts.'),
              ('Report, don\'t reply.', 'If something feels wrong, report it. We review reports within 24 hours.'),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text.rich(TextSpan(children: [
                  TextSpan(text: '$title ', style: AppText.body(size: 15, weight: FontWeight.w600)),
                  TextSpan(text: body, style: AppText.body(size: 15, color: context.colors.textSecondary)),
                ])),
              ),
          ],
        ),
      ),
    );
