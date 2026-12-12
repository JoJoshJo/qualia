import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format.dart';
import '../../../core/motion/motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/layout.dart';
import '../../../core/widgets/qualia_avatar.dart';
import '../../../core/widgets/qualia_pill.dart';
import '../../../mock/mock_assets.dart';
import '../data/book_club_models.dart';
import '../data/book_club_repository.dart';
import '../data/club_rules.dart';
import '../state/club_local.dart';
import 'book_club_tiles.dart';
import 'club_safety.dart';

/// A thread: the admin's post, then everyone's posts (newest or oldest
/// first) with replies one level deep, and a composer where posting is open.
class ThreadPage extends ConsumerStatefulWidget {
  const ThreadPage({super.key, required this.id, this.initial});

  final String id;
  final ClubThread? initial;

  @override
  ConsumerState<ThreadPage> createState() => _ThreadPageState();
}

class _ThreadPageState extends ConsumerState<ThreadPage> {
  bool _newestFirst = true;
  final _expanded = <String>{};
  final _revealed = <String>{};
  ThreadPost? _replyTo;
  final _composerFocus = FocusNode();

  @override
  void dispose() {
    _composerFocus.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref.invalidate(threadPostsProvider(widget.id));
    await ref.read(threadPostsProvider(widget.id).future);
  }

  void _reply(ThreadPost p) {
    setState(() => _replyTo = p);
    _composerFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    // Live first, so pin / lock changes show at once.
    final thread = ref.watch(threadProvider(widget.id)).value ?? widget.initial;
    final suspended = ref.watch(mySuspensionProvider);
    if (thread == null) return const DetailScaffold(children: []);
    final posts = ref.watch(threadViewProvider(thread.id));
    final liked = ref.watch(clubLocalProvider.select((s) => s.liked));
    final me = ref.watch(clubMeProvider);
    final nodes = ClubRules.nest(posts.value ?? const [], newestFirst: _newestFirst);
    final count = posts.value?.length ?? 0;

    Widget card(ThreadPost p, {bool reply = false}) => p.deleted
        ? DeletedPostCard(key: ValueKey(p.id), removed: p.removed)
        : PostCard(
          key: ValueKey(p.id),
          post: p,
          mine: p.author.id == me.id,
          liked: liked.contains(p.id),
          revealed: _revealed.contains(p.id),
          isReply: reply,
          onReveal: () => setState(() => _revealed.add(p.id)),
          onReply: thread.canPost ? () => _reply(p) : null,
        );

    return DetailScaffold(
      onRefresh: _refresh,
      bottomBarHeight: thread.canPost && suspended == null ? (_replyTo == null ? 92 : 124) : 52,
      bottomBar: suspended != null && thread.canPost
          ? _LockedBar(text: suspended, icon: Icons.pause_circle_outline_rounded)
          : thread.canPost
          ? Composer(
              thread: thread,
              replyTo: _replyTo,
              focusNode: _composerFocus,
              onCancelReply: () => setState(() => _replyTo = null),
              onPosted: (replyTo) => setState(() {
                if (replyTo != null) _expanded.add(ClubRules.rootOf(replyTo));
                _replyTo = null;
              }),
            )
          : const _LockedBar(),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (thread.isOpenDiscussion) const GoldChip('Open discussion', icon: Icons.forum_outlined),
                if (thread.isPinned) const GoldChip('Pinned', icon: Icons.push_pin_rounded),
                if (thread.isLocked) const GoldChip('Locked', icon: Icons.lock_outline_rounded),
              ],
            ),
            const SizedBox(height: 14),
            Semantics(header: true, child: Text(thread.title, style: AppText.display(size: 30))),
          ],
        ),
        _OriginalPost(thread: thread),
        Row(
          children: [
            Expanded(
              child: Text('$count ${count == 1 ? 'reply' : 'replies'}', style: AppText.sub(context, size: 13)),
            ),
            QualiaPill(label: 'Newest', active: _newestFirst, onTap: () => setState(() => _newestFirst = true)),
            const SizedBox(width: 6),
            QualiaPill(label: 'Oldest', active: !_newestFirst, onTap: () => setState(() => _newestFirst = false)),
          ],
        ),
        if (posts.hasValue && nodes.isEmpty) _Empty(canPost: thread.canPost),
        for (final n in nodes)
          Column(
            key: ValueKey('node-${n.post.id}'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              card(n.post),
              if (n.replies.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(left: 18, top: 8),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border(left: BorderSide(color: context.colors.glassBorder, width: 2)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.only(left: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final r in ClubRules.shownReplies(n, expanded: _expanded.contains(n.post.id)))
                            Padding(padding: const EdgeInsets.only(bottom: 8), child: card(r, reply: true)),
                          if (ClubRules.hiddenReplies(n, expanded: _expanded.contains(n.post.id)) case final more
                              when more > 0)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton(
                                onPressed: () => setState(() => _expanded.add(n.post.id)),
                                child: Text('Show $more more ${more == 1 ? 'reply' : 'replies'}'),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _OriginalPost extends ConsumerWidget {
  const _OriginalPost({required this.thread});

  final ClubThread thread;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    return GlassCard(
      borderColor: thread.isOpenDiscussion ? c.highlightBorder : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              QualiaAvatar(name: thread.author.name, size: 34),
              const SizedBox(width: 10),
              Text(thread.author.name, style: AppText.body(size: 14, weight: FontWeight.w500)),
              const SizedBox(width: 6),
              const GoldChip('Host'),
              const Spacer(),
              Text(Format.relative(thread.createdAt), style: AppText.sub(context)),
              IconButton(
                tooltip: 'More',
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.more_horiz_rounded, color: c.textSecondary),
                onPressed: () => showReportSheet(context, ref,
                    target: ReportTarget.post, targetId: thread.id, what: 'this post'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(thread.body, style: AppText.body(size: 15).copyWith(height: 1.55)),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.canPost});

  final bool canPost;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: AspectRatio(aspectRatio: 16 / 10, child: Image.asset(Photos.empty1, fit: BoxFit.cover)),
        ),
        const SizedBox(height: 16),
        Text('Start the conversation', style: AppText.display(size: 22)),
        const SizedBox(height: 4),
        Text(
          canPost ? 'Nobody has posted yet. Say what stayed with you.' : 'Nothing here yet.',
          textAlign: TextAlign.center,
          style: AppText.sub(context, size: 13),
        ),
      ],
    );
  }
}

/// One post: author, time, "edited", spoiler blur, like and reply.
/// Long-press or ⋯ for edit/delete (own) or report/block (others).
class PostCard extends ConsumerWidget {
  const PostCard({
    super.key,
    required this.post,
    required this.mine,
    required this.liked,
    required this.revealed,
    required this.onReveal,
    this.onReply,
    this.isReply = false,
  });

  final ThreadPost post;
  final bool mine;
  final bool liked;
  final bool revealed;
  final bool isReply;
  final VoidCallback onReveal;
  final VoidCallback? onReply;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final hidden = post.spoiler && !revealed;
    final body = Text(post.body, style: AppText.body(size: 14).copyWith(height: 1.45));
    return GestureDetector(
      onLongPress: () => showPostActions(context, ref, post),
      child: GlassCard(
        padding: EdgeInsets.fromLTRB(14, isReply ? 10 : 12, 6, 6),
        radius: isReply ? 16 : 20,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Semantics(
                  button: !mine,
                  label: mine ? null : '${post.author.name}, profile',
                  child: GestureDetector(
                    onTap: () => showMemberSheet(context, ref, post.author),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        QualiaAvatar(name: post.author.name, size: isReply ? 26 : 30),
                        const SizedBox(width: 8),
                        Text(post.author.name, style: AppText.body(size: 14, weight: FontWeight.w500)),
                      ],
                    ),
                  ),
                ),
                if (post.author.isAdmin) ...[const SizedBox(width: 6), const GoldChip('Host')],
                if (mine) ...[const SizedBox(width: 6), Text('· You', style: AppText.sub(context))],
                const Spacer(),
                Text(
                  [Format.relative(post.postedAt), if (post.edited) 'edited'].join(' · '),
                  style: AppText.sub(context),
                ),
                IconButton(
                  tooltip: mine ? 'Edit or delete' : 'Report or block',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(Icons.more_horiz_rounded, size: 20, color: c.textSecondary),
                  onPressed: () => showPostActions(context, ref, post),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: hidden
                  ? Semantics(
                      button: true,
                      label: 'Spoiler hidden. Double tap to show.',
                      excludeSemantics: true,
                      child: GestureDetector(
                        onTap: onReveal,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            ImageFiltered(imageFilter: ImageFilter.blur(sigmaX: 7, sigmaY: 7), child: body),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(20),
                                color: c.surface.withValues(alpha: 0.9),
                                border: Border.all(color: c.highlightBorder),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.visibility_off_outlined, size: 14, color: c.accent),
                                  const SizedBox(width: 6),
                                  Text('Spoiler · tap to show', style: AppText.body(size: 12, color: c.accent)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : body,
            ),
            Row(
              children: [
                LikeButton(
                  liked: liked,
                  count: post.likes,
                  onTap: () => ref.read(clubLocalProvider.notifier).toggleLike(post.id),
                ),
                if (onReply != null)
                  TextButton.icon(
                    onPressed: onReply,
                    style: TextButton.styleFrom(foregroundColor: c.textSecondary),
                    icon: const Icon(Icons.reply_rounded, size: 18),
                    label: Text('Reply', style: AppText.body(size: 13, color: c.textSecondary)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// What's left of a deleted post that others replied to: no author, no
/// likes, no menu. Its replies stay underneath.
class DeletedPostCard extends StatelessWidget {
  const DeletedPostCard({super.key, this.removed = false});

  /// Removed by a moderator rather than deleted by its author.
  final bool removed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.glassBorder),
      ),
      child: Row(
        children: [
          ExcludeSemantics(child: Icon(Icons.remove_circle_outline_rounded, size: 18, color: c.textSubtle)),
          const SizedBox(width: 8),
          Text(
            removed ? 'Removed by a moderator' : 'This post was deleted',
            style: AppText.body(size: 14, color: c.textSecondary).copyWith(fontStyle: FontStyle.italic),
          ),
        ],
      ),
    );
  }
}

/// Heart with a small gold pop when liked.
class LikeButton extends StatelessWidget {
  const LikeButton({super.key, required this.liked, required this.count, required this.onTap});

  final bool liked;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final reduced = Motion.reduced(context);
    return Semantics(
      button: true,
      toggled: liked,
      label: 'Like, $count',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          if (!liked) HapticFeedback.lightImpact();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TweenAnimationBuilder<double>(
                key: ValueKey(liked),
                tween: Tween(begin: liked && !reduced ? 0.6 : 1, end: 1),
                duration: const Duration(milliseconds: 420),
                curve: Curves.elasticOut,
                builder: (_, s, child) => Transform.scale(scale: s, child: child),
                child: liked
                    ? ShaderMask(
                        shaderCallback: (r) => c.gold.createShader(r),
                        child: const Icon(Icons.favorite_rounded, size: 18, color: Colors.white),
                      )
                    : Icon(Icons.favorite_border_rounded, size: 18, color: c.textSecondary),
              ),
              const SizedBox(width: 5),
              Text('$count', style: AppText.body(size: 13, color: liked ? c.accent : c.textSecondary)),
            ],
          ),
        ),
      ),
    );
  }
}

class _LockedBar extends StatelessWidget {
  const _LockedBar({this.text = 'This thread is locked', this.icon = Icons.lock_outline_rounded});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return _Glass(
      child: SizedBox(
        height: 52,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: c.textSecondary),
            const SizedBox(width: 8),
            Flexible(child: Text(text, style: AppText.body(size: 14, color: c.textSecondary))),
          ],
        ),
      ),
    );
  }
}

class _Glass extends StatelessWidget {
  const _Glass({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: c.glass,
            color: c.glassFill,
            border: Border.all(color: c.glassBorder),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Glass composer pinned at the bottom: 1–1000 characters, counter near the
/// limit, spoiler switch, and the community rules link.
class Composer extends ConsumerStatefulWidget {
  const Composer({
    super.key,
    required this.thread,
    required this.onPosted,
    required this.onCancelReply,
    this.replyTo,
    this.focusNode,
  });

  final ClubThread thread;
  final ThreadPost? replyTo;
  final FocusNode? focusNode;
  final VoidCallback onCancelReply;
  final ValueChanged<ThreadPost?> onPosted;

  @override
  ConsumerState<Composer> createState() => _ComposerState();
}

class _ComposerState extends ConsumerState<Composer> {
  final _text = TextEditingController();
  bool _spoiler = false;
  bool _sending = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _sending = true);
    final replyTo = widget.replyTo;
    final error = await ref
        .read(clubLocalProvider.notifier)
        .post(widget.thread, _text.text, replyTo: replyTo, spoiler: _spoiler);
    if (!mounted) return;
    setState(() => _sending = false);
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    _text.clear();
    setState(() => _spoiler = false);
    FocusScope.of(context).unfocus();
    widget.onPosted(replyTo);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = _text.text;
    final ok = ClubRules.postError(text) == null && !_sending;
    final reply = widget.replyTo;
    return _Glass(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 8, 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (reply != null)
              Row(
                children: [
                  Icon(Icons.reply_rounded, size: 16, color: c.accent),
                  const SizedBox(width: 6),
                  Expanded(child: Text('Replying to ${reply.author.name}', style: AppText.sub(context))),
                  IconButton(
                    tooltip: 'Cancel reply',
                    visualDensity: VisualDensity.compact,
                    icon: Icon(Icons.close_rounded, size: 18, color: c.textSecondary),
                    onPressed: widget.onCancelReply,
                  ),
                ],
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: _text,
                    focusNode: widget.focusNode,
                    minLines: 1,
                    maxLines: 5,
                    onChanged: (_) => setState(() {}),
                    inputFormatters: [LengthLimitingTextInputFormatter(ClubRules.maxPost)],
                    textCapitalization: TextCapitalization.sentences,
                    style: AppText.body(size: 15),
                    decoration: InputDecoration(
                      hintText: reply == null ? 'Add to the discussion…' : 'Write a reply…',
                      hintStyle: AppText.body(size: 15, color: c.textSubtle),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: _spoiler ? 'Spoiler on' : 'Mark as spoiler',
                  isSelected: _spoiler,
                  onPressed: () => setState(() => _spoiler = !_spoiler),
                  icon: Icon(Icons.visibility_off_outlined, color: _spoiler ? c.accent : c.textSecondary),
                ),
                Semantics(
                  button: true,
                  enabled: ok,
                  label: 'Post',
                  excludeSemantics: true,
                  child: GestureDetector(
                    onTap: ok ? _send : null,
                    child: AnimatedOpacity(
                      duration: Motion.short,
                      opacity: ok ? 1 : 0.4,
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(shape: BoxShape.circle, gradient: c.gold),
                        child: Icon(Icons.arrow_upward_rounded, color: c.onAccent, size: 20),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Row(
              children: [
                GestureDetector(
                  onTap: () => showCommunityRules(context),
                  child: Text.rich(
                    TextSpan(children: [
                      TextSpan(text: 'Be kind. Mark spoilers. ', style: AppText.sub(context, size: 12)),
                      TextSpan(
                        text: 'Rules',
                        style: AppText.body(size: 12, weight: FontWeight.w500, color: c.accent)
                            .copyWith(decoration: TextDecoration.underline, decorationColor: c.accent),
                      ),
                    ]),
                  ),
                ),
                const Spacer(),
                if (_spoiler) ...[
                  Text('Spoiler', style: AppText.body(size: 12, color: c.accent)),
                  const SizedBox(width: 10),
                ],
                if (ClubRules.showCounter(text))
                  Text(
                    '${ClubRules.length(text)} / ${ClubRules.maxPost}',
                    style: AppText.body(
                      size: 12,
                      color: ClubRules.length(text) >= ClubRules.maxPost ? c.error : c.textSecondary,
                    ),
                  ),
                const SizedBox(width: 6),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
