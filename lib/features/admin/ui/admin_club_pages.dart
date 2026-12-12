import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format.dart';
import '../../../core/media.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/gold_button.dart';
import '../../../core/widgets/layout.dart';
import '../../../mock/mock_book_club.dart';
import '../../book_club/data/book_club_models.dart';
import '../../book_club/data/book_club_repository.dart';
import '../../book_club/data/club_rules.dart';
import '../../book_club/state/club_local.dart';
import '../../player/state/sleep_timer_controller.dart' show clockProvider;
import '../data/admin_media.dart';
import '../data/admin_state.dart';
import '../data/roles.dart';
import '../state/admin_controller.dart';
import 'admin_common.dart';

// ── Threads ────────────────────────────────────────────────────────────

class AdminThreadsPage extends ConsumerWidget {
  const AdminThreadsPage({super.key});

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final title = TextEditingController();
    final body = TextEditingController();
    var pinned = false;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.colors.surface,
      builder: (sheet) => StatefulBuilder(
        builder: (sheet, set) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.viewInsetsOf(sheet).bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('New thread', style: AppText.display(size: 24)),
              const SizedBox(height: 14),
              TextField(
                controller: title,
                textCapitalization: TextCapitalization.sentences,
                decoration: adminField(sheet, 'Title'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: body,
                minLines: 3,
                maxLines: 8,
                textCapitalization: TextCapitalization.sentences,
                decoration: adminField(sheet, 'First post', hint: 'What should members talk about?'),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Pin as an announcement'),
                value: pinned,
                onChanged: (v) => set(() => pinned = v),
              ),
              GoldButton(label: 'Create thread', expand: true, onPressed: () => Navigator.pop(sheet, true)),
            ],
          ),
        ),
      ),
    );
    if (ok == true && context.mounted) {
      await runAdmin(
        context,
        () => ref.read(adminProvider.notifier).createThread(title: title.text, body: body.text, pinned: pinned),
        done: 'Thread created.',
      );
    }
    title.dispose();
    body.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final threads = ref.watch(threadsProvider).value ?? const [];
    final ctrl = ref.read(adminProvider.notifier);
    return AdminGate(
      min: UserRole.admin,
      child: DetailScaffold(
        bottomBar: GoldButton(
          label: 'New thread',
          icon: Icons.add_rounded,
          expand: true,
          onPressed: () => _create(context, ref),
        ),
        children: [
          const AdminTitle('Threads', subtitle: 'Only admins start threads. Members post and reply.'),
          for (final t in threads)
            AdminRow(
              key: ValueKey(t.id),
              title: t.title,
              subtitle: 'Started ${Format.shortDate(t.createdAt)} by ${t.author.name}',
              tags: [
                if (t.isOpenDiscussion) const Tag('Open discussion', strong: true),
                if (t.isPinned) const Tag('Pinned', strong: true),
                if (t.isLocked) const Tag('Locked'),
              ],
              onTap: () => context.push(Routes.thread(t.id), extra: t),
              trailing: PopupMenuButton<String>(
                tooltip: 'Actions for ${t.title}',
                onSelected: (v) async {
                  switch (v) {
                    case 'pin':
                      await runAdmin(context, () => ctrl.setPinned(t.id, !t.isPinned));
                    case 'lock':
                      await runAdmin(context, () => ctrl.setLocked(t.id, !t.isLocked),
                          done: t.isLocked ? 'Unlocked. Members can post again.' : 'Locked. Nobody can post.');
                    case 'delete':
                      if (await confirm(context, 'Delete "${t.title}"?',
                              'The thread and its posts disappear for everyone.', 'Delete') &&
                          context.mounted) {
                        await runAdmin(context, () => ctrl.deleteThread(t.id), done: 'Thread deleted.');
                      }
                  }
                },
                itemBuilder: (_) => [
                  if (!t.isOpenDiscussion) PopupMenuItem(value: 'pin', child: Text(t.isPinned ? 'Unpin' : 'Pin')),
                  PopupMenuItem(value: 'lock', child: Text(t.isLocked ? 'Unlock' : 'Lock')),
                  if (!t.isOpenDiscussion) const PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ── This month's book ──────────────────────────────────────────────────

class AdminBookPage extends ConsumerStatefulWidget {
  const AdminBookPage({super.key});

  @override
  ConsumerState<AdminBookPage> createState() => _AdminBookPageState();
}

class _AdminBookPageState extends ConsumerState<AdminBookPage> {
  final _title = TextEditingController();
  final _author = TextEditingController();
  final _description = TextEditingController();
  final _links = {for (final l in const ['Bookshop', 'Library', 'Audiobook']) l: TextEditingController()};
  final _weeks = <TextEditingController>[];
  String? _cover;
  String? _bookId;
  bool _weekThreads = true;
  bool _filled = false;

  void _fill(Book book, List<String> weeks) {
    _bookId = book.id;
    _title.text = book.title;
    _author.text = book.author;
    _description.text = book.description;
    _cover = book.coverPath;
    for (final l in book.links) {
      _links[l.label]?.text = l.url;
    }
    _setWeeks(weeks.isEmpty ? 4 : weeks.length, weeks);
  }

  void _setWeeks(int n, [List<String> values = const []]) {
    while (_weeks.length < n) {
      _weeks.add(TextEditingController(text: values.length > _weeks.length ? values[_weeks.length] : ''));
    }
    while (_weeks.length > n) {
      _weeks.removeLast().dispose();
    }
  }

  @override
  void dispose() {
    for (final c in [_title, _author, _description, ..._links.values, ..._weeks]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final now = ref.read(clockProvider)();
    final book = Book(
      id: _bookId ?? 'book-${now.microsecondsSinceEpoch}',
      title: _title.text.trim(),
      author: _author.text.trim(),
      description: _description.text.trim(),
      whereToGet: 'Any bookshop, library or audiobook app',
      links: [
        for (final e in _links.entries)
          if (e.value.text.trim().isNotEmpty) BookLink(e.key, e.value.text.trim()),
      ],
      coverStyle: now.month,
      coverPath: _cover,
    );
    final ok = await runAdmin(
      context,
      () => ref
          .read(adminProvider.notifier)
          .setMonth(book, [for (final w in _weeks) w.text.trim()], weekThreads: _weekThreads),
      done: _weekThreads ? 'This month\'s book is set, with weekly threads.' : 'This month\'s book is set.',
    );
    if (ok && mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final next = ref.watch(adminProvider.select((a) => a.nextBook));
    final month = ref.watch(clubMonthProvider).value;
    if (!_filled && month != null) {
      _filled = true;
      if (next != null) {
        _fill(next, const []);
      } else {
        _fill(month.book, month.weeks);
      }
    }
    return AdminGate(
      min: UserRole.admin,
      child: DetailScaffold(
        bottomBar: GoldButton(label: 'Set this month\'s book', expand: true, onPressed: _save),
        children: [
          AdminTitle('This month\'s book',
              subtitle: next != null && _bookId == next.id ? 'Filled in with the vote\'s winner.' : null),
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(width: 64, height: 96, child: CoverImage(_cover)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Wrap(
                  children: [
                    TextButton(
                      onPressed: () => runAdmin(context, () async {
                        final p = await ref.read(adminMediaProvider).pickImage();
                        if (p != null) setState(() => _cover = p);
                      }),
                      child: Text(_cover == null ? 'Add cover image' : 'Change cover'),
                    ),
                    if (_cover != null)
                      TextButton(onPressed: () => setState(() => _cover = null), child: const Text('Use drawn cover')),
                  ],
                ),
              ),
            ],
          ),
          TextField(controller: _title, decoration: adminField(context, 'Title')),
          TextField(controller: _author, decoration: adminField(context, 'Author')),
          TextField(
            controller: _description,
            minLines: 2,
            maxLines: 6,
            decoration: adminField(context, 'Short description'),
          ),
          Text('Where to get it (optional links)', style: AppText.body(weight: FontWeight.w500)),
          for (final e in _links.entries)
            TextField(
              controller: e.value,
              keyboardType: TextInputType.url,
              decoration: adminField(context, e.key, hint: 'https://'),
            ),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text('Reading schedule', style: AppText.body(weight: FontWeight.w500))),
                    IconButton(
                      tooltip: 'One week fewer',
                      onPressed: _weeks.length > 1 ? () => setState(() => _setWeeks(_weeks.length - 1)) : null,
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text('${_weeks.length} weeks', style: AppText.body(size: 14)),
                    IconButton(
                      tooltip: 'One more week',
                      onPressed: _weeks.length < 6 ? () => setState(() => _setWeeks(_weeks.length + 1)) : null,
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
                for (final (i, w) in _weeks.indexed)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: TextField(
                      controller: w,
                      decoration: adminField(context, 'Week ${i + 1} chapters', hint: 'e.g. 1–5'),
                    ),
                  ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Create the weekly chapter threads'),
                  value: _weekThreads,
                  onChanged: (v) => setState(() => _weekThreads = v),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Votes ──────────────────────────────────────────────────────────────

class AdminVotesPage extends ConsumerStatefulWidget {
  const AdminVotesPage({super.key});

  @override
  ConsumerState<AdminVotesPage> createState() => _AdminVotesPageState();
}

class _AdminVotesPageState extends ConsumerState<AdminVotesPage> {
  final _options = <(TextEditingController title, TextEditingController author, String? recId)>[];
  DateTime? _closes;

  @override
  void dispose() {
    for (final (t, a, _) in _options) {
      t.dispose();
      a.dispose();
    }
    super.dispose();
  }

  void _add({String title = '', String author = '', String? recId}) => setState(() => _options.add(
        (TextEditingController(text: title), TextEditingController(text: author), recId),
      ));

  Future<void> _open() async {
    final now = ref.read(clockProvider)();
    final books = [
      for (final (i, (t, a, rec)) in _options.indexed)
        if (t.text.trim().isNotEmpty && a.text.trim().isNotEmpty)
          Book(
            id: rec != null ? 'rec:$rec' : 'vote-${now.microsecondsSinceEpoch}-$i',
            title: t.text.trim(),
            author: a.text.trim(),
            description: '',
            whereToGet: 'Any bookshop, library or audiobook app',
            coverStyle: i,
          ),
    ];
    final ok = await runAdmin(
      context,
      () => ref.read(adminProvider.notifier).openVote(books, _closes ?? now.add(const Duration(days: 7))),
      done: 'Vote is open.',
    );
    if (ok) setState(() => _options.clear());
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final now = ref.watch(clockProvider)();
    final poll = ref.watch(activePollProvider).value;
    final myVote = poll == null ? null : ref.watch(clubLocalProvider.select((s) => s.votes[poll.id]));
    final next = ref.watch(adminProvider.select((a) => a.nextBook));
    final open = poll != null && ClubRules.isOpen(poll, now);
    final ctrl = ref.read(adminProvider.notifier);
    final shortlisted = ref.watch(allRecommendationsProvider).where((r) => r.status == RecStatus.shortlisted);
    final closes = _closes ?? now.add(const Duration(days: 7));
    return AdminGate(
      min: UserRole.admin,
      child: DetailScaffold(
        children: [
          const AdminTitle('Votes'),
          if (poll != null)
            GlassCard(
              borderColor: open ? c.highlightBorder : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(poll.title, style: AppText.body(weight: FontWeight.w500))),
                      Tag(open ? 'Open' : 'Closed', strong: open),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${open ? 'Closes' : 'Closed'} ${Format.shortDate(poll.closesAt)} · '
                    '${ClubRules.total(poll, myVote)} votes',
                    style: AppText.sub(context, size: 13),
                  ),
                  const SizedBox(height: 10),
                  for (final b in poll.options)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: [
                          Expanded(child: Text('${b.title} · ${b.author}', style: AppText.body(size: 14))),
                          Text('${ClubRules.percents(poll, myVote)[b.id]}%', style: AppText.body(size: 14, color: c.accent)),
                        ],
                      ),
                    ),
                  const SizedBox(height: 10),
                  if (open)
                    OutlinedButton(
                      onPressed: () async {
                        if (await confirm(context, 'Close the vote now?', 'Members can\'t vote after this.', 'Close vote') &&
                            context.mounted) {
                          await runAdmin(context, ctrl.closeVote, done: 'Vote closed.');
                        }
                      },
                      child: const Text('Close early'),
                    )
                  else if (next?.id != ClubRules.winner(poll, myVote).id)
                    GoldButton(
                      label: 'Make "${ClubRules.winner(poll, myVote).title}" next month\'s book',
                      onPressed: () => runAdmin(context, ctrl.pickWinner, done: 'Next month\'s book is picked.'),
                    )
                  else
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Next month\'s book: ${next!.title}', style: AppText.body(size: 14, color: c.accent)),
                        TextButton(
                          onPressed: () => context.push(Routes.adminBook),
                          child: const Text('Set it as this month\'s book'),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          if (!open) ...[
            Text('Open a new vote', style: AppText.display(size: 22)),
            Text('3 or 4 books. Members can change their vote until it closes.', style: AppText.sub(context, size: 13)),
            if (shortlisted.isNotEmpty)
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final r in shortlisted)
                    if (!_options.any((o) => o.$3 == r.id))
                      ActionChip(
                        avatar: const Icon(Icons.add_rounded, size: 16),
                        label: Text(r.rec.title),
                        onPressed: _options.length < 4
                            ? () => _add(title: r.rec.title, author: r.rec.author, recId: r.id)
                            : null,
                      ),
                ],
              ),
            for (final (i, (t, a, _)) in _options.indexed)
              Row(
                key: ObjectKey(t),
                children: [
                  Expanded(child: TextField(controller: t, decoration: adminField(context, 'Book ${i + 1} title'))),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(controller: a, decoration: adminField(context, 'Author'))),
                  IconButton(
                    tooltip: 'Remove book ${i + 1}',
                    onPressed: () => setState(() => _options.removeAt(i)),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            if (_options.length < 4)
              OutlinedButton.icon(
                onPressed: () => _add(),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add a book'),
              ),
            AdminRow(
              title: 'Closes ${Format.shortDate(closes)}',
              subtitle: 'Tap to change',
              leading: Icon(Icons.event_outlined, color: c.accent),
              onTap: () async {
                final d = await showDatePicker(
                  context: context,
                  firstDate: now.add(const Duration(days: 1)),
                  lastDate: now.add(const Duration(days: 60)),
                  initialDate: closes,
                );
                if (d != null) setState(() => _closes = DateTime(d.year, d.month, d.day, 21));
              },
            ),
            GoldButton(label: 'Open vote', expand: true, onPressed: _options.length >= 3 ? _open : null),
          ],
        ],
      ),
    );
  }
}

// ── Recommendations ────────────────────────────────────────────────────

/// A recommendation from a member with its admin status.
class AdminRec {
  const AdminRec(this.id, this.from, this.rec, this.status);

  final String id;
  final ClubMember from;
  final BookRecommendation rec;
  final RecStatus status;
}

/// Members' recommendations (mock members + the user's own), newest first.
final allRecommendationsProvider = Provider<List<AdminRec>>((ref) {
  final status = ref.watch(adminProvider.select((a) => a.recStatus));
  final me = ref.watch(clubMeProvider);
  final mine = ref.watch(clubLocalProvider.select((s) => s.recommendations));
  return [
    for (final (id, from, rec) in mockRecommendations) AdminRec(id, from, rec, status[id] ?? RecStatus.fresh),
    for (final r in mine)
      AdminRec('mine-${r.createdAt.microsecondsSinceEpoch}', me, r,
          status['mine-${r.createdAt.microsecondsSinceEpoch}'] ?? RecStatus.fresh),
  ]..sort((a, b) => b.rec.createdAt.compareTo(a.rec.createdAt));
});

class AdminRecsPage extends ConsumerWidget {
  const AdminRecsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recs = ref.watch(allRecommendationsProvider);
    final ctrl = ref.read(adminProvider.notifier);
    return AdminGate(
      min: UserRole.admin,
      child: DetailScaffold(
        children: [
          const AdminTitle('Recommendations', subtitle: 'Shortlisted books can be added to the next vote.'),
          if (recs.isEmpty) Text('No recommendations yet.', style: AppText.sub(context, size: 14)),
          for (final r in recs)
            AdminRow(
              key: ValueKey(r.id),
              title: '${r.rec.title} · ${r.rec.author}',
              subtitle: [
                'From ${r.from.name}, ${Format.shortDate(r.rec.createdAt)}',
                if (r.rec.reason.isNotEmpty) '"${r.rec.reason}"',
              ].join('\n'),
              tags: [Tag(r.status.label, strong: r.status != RecStatus.fresh)],
              trailing: PopupMenuButton<RecStatus>(
                tooltip: 'Mark ${r.rec.title}',
                onSelected: (s) => runAdmin(context, () => ctrl.setRecStatus(r.id, s)),
                itemBuilder: (_) => [
                  for (final s in RecStatus.values)
                    if (s != r.status)
                      PopupMenuItem(
                        value: s,
                        child: Text(switch (s) {
                          RecStatus.fresh => 'Back to new',
                          RecStatus.shortlisted => 'Shortlist',
                          RecStatus.used => 'Mark used',
                        }),
                      ),
                ],
              ),
            ),
          if (recs.any((r) => r.status == RecStatus.shortlisted))
            OutlinedButton.icon(
              onPressed: () => context.push(Routes.adminVotes),
              icon: const Icon(Icons.how_to_vote_outlined),
              label: const Text('Add shortlisted books to a vote'),
            ),
        ],
      ),
    );
  }
}
