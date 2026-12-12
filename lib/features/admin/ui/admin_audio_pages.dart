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
import '../../../core/widgets/qualia_pill.dart';
import '../../audio/data/audio_post.dart';
import '../../audio/data/audio_repository.dart';
import '../../player/data/playable.dart';
import '../../player/state/player_controller.dart';
import '../data/admin_media.dart';
import '../data/roles.dart';
import '../state/admin_controller.dart';
import 'admin_common.dart';

/// Admin → Audio: every post, drafts first.
class AdminAudioPage extends ConsumerWidget {
  const AdminAudioPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final posts = [...?ref.watch(audioLibraryProvider).value]
      ..sort((a, b) => a.isDraft != b.isDraft ? (a.isDraft ? -1 : 1) : b.publishedAt.compareTo(a.publishedAt));
    final ctrl = ref.read(adminProvider.notifier);
    return AdminGate(
      min: UserRole.admin,
      child: DetailScaffold(
        bottomBar: GoldButton(
          label: 'New post',
          icon: Icons.add_rounded,
          expand: true,
          onPressed: () => context.push(Routes.adminAudioEdit),
        ),
        children: [
          const AdminTitle('Audio', subtitle: 'Published posts show in Stan\'s audio and on Home straight away.'),
          for (final p in posts)
            AdminRow(
              key: ValueKey(p.id),
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox.square(dimension: 48, child: CoverImage(p.coverAsset)),
              ),
              title: p.title,
              subtitle: '${p.category.label} · ${Format.duration(p.durationSec)} · '
                  '${p.isDraft ? 'saved' : 'published'} ${Format.shortDate(p.publishedAt)}',
              tags: [Tag(p.isDraft ? 'Draft' : 'Published', strong: !p.isDraft)],
              onTap: () => context.push(Routes.adminAudioEdit, extra: p.id),
              trailing: PopupMenuButton<String>(
                tooltip: 'Actions for ${p.title}',
                onSelected: (v) async {
                  switch (v) {
                    case 'edit':
                      context.push(Routes.adminAudioEdit, extra: p.id);
                    case 'publish':
                      await runAdmin(context, () => ctrl.saveAudio(p, publish: true), done: 'Published.');
                    case 'unpublish':
                      await runAdmin(context, () => ctrl.unpublishAudio(p.id), done: 'Unpublished. It\'s a draft again.');
                    case 'delete':
                      if (await confirm(context, 'Delete "${p.title}"?', 'This can\'t be undone.', 'Delete') &&
                          context.mounted) {
                        await runAdmin(context, () => ctrl.deleteAudio(p.id), done: 'Deleted.');
                      }
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'edit', child: Text('Edit')),
                  if (p.isDraft)
                    const PopupMenuItem(value: 'publish', child: Text('Publish'))
                  else
                    const PopupMenuItem(value: 'unpublish', child: Text('Unpublish')),
                  const PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// New or edit: audio file (length read from it), title, description,
/// category, optional cover, preview; save as draft or publish.
class AdminAudioEditPage extends ConsumerWidget {
  const AdminAudioEditPage({super.key, this.id});

  final String? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (id == null) return const _AudioEditForm(old: null);
    // Waits for the post; keeps the form (and what's typed) on reloads.
    return ref.watch(audioPostProvider(id!)).when(
          data: (post) => _AudioEditForm(old: post),
          error: (_, _) => const _AudioEditForm(old: null),
          loading: () => const Scaffold(body: Center(child: CircularProgressIndicator.adaptive())),
        );
  }
}

class _AudioEditForm extends ConsumerStatefulWidget {
  const _AudioEditForm({required this.old});

  final AudioPost? old;

  @override
  ConsumerState<_AudioEditForm> createState() => _AdminAudioEditPageState();
}

class _AdminAudioEditPageState extends ConsumerState<_AudioEditForm> {
  late final AudioPost? _old = widget.old;
  late final String _id = _old?.id ?? ref.read(adminProvider.notifier).newAudioId();
  late final _title = TextEditingController(text: _old?.title ?? '');
  late final _description = TextEditingController(text: _old?.description ?? '');
  late AudioCategory _category = _old?.category ?? AudioCategory.meditation;
  late String? _cover = _old?.coverAsset;
  late String? _audio = _old?.audioAsset;
  late int _seconds = _old?.durationSec ?? 0;
  String? _fileName;
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  AudioPost _post() => AudioPost(
        id: _id,
        title: _title.text,
        description: _description.text,
        category: _category,
        coverAsset: _cover,
        durationSec: _seconds,
        publishedAt: _old?.publishedAt ?? DateTime.now(),
        audioAsset: _audio ?? '',
        isDraft: _old?.isDraft ?? true,
      );

  Future<void> _pickAudio() async {
    setState(() => _busy = true);
    await runAdmin(context, () async {
      final picked = await ref.read(adminMediaProvider).pickAudio();
      if (picked == null) return;
      setState(() {
        _audio = picked.path;
        _seconds = picked.durationSec;
        _fileName = picked.name;
        if (_title.text.trim().isEmpty) _title.text = picked.name.replaceAll(RegExp(r'\.(mp3|m4a)$', caseSensitive: false), '');
      });
    });
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _pickCover() async {
    await runAdmin(context, () async {
      final path = await ref.read(adminMediaProvider).pickImage();
      if (path != null) setState(() => _cover = path);
    });
  }

  Future<void> _save({required bool publish}) async {
    final ok = await runAdmin(
      context,
      () => ref.read(adminProvider.notifier).saveAudio(_post(), publish: publish),
      done: publish ? 'Published. It\'s in Stan\'s audio now.' : 'Saved as a draft.',
    );
    if (ok && mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hasAudio = _audio != null && _seconds > 0;
    final live = _old != null && !_old.isDraft;
    return AdminGate(
      min: UserRole.admin,
      child: DetailScaffold(
        bottomBarHeight: 52,
        bottomBar: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                onPressed: () => _save(publish: false),
                child: Text(live ? 'Unpublish & save' : 'Save draft'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: GoldButton(label: live ? 'Update' : 'Publish', expand: true, onPressed: () => _save(publish: true))),
          ],
        ),
        children: [
          AdminTitle(_old == null ? 'New audio' : 'Edit audio'),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Audio file', style: AppText.body(weight: FontWeight.w500)),
                const SizedBox(height: 4),
                Text(
                  hasAudio
                      ? '${_fileName ?? 'Current file'} · ${Format.clock(Duration(seconds: _seconds))}'
                      : 'An MP3 or M4A from your phone (e.g. exported from Riverside).',
                  style: AppText.sub(context, size: 13),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _pickAudio,
                      icon: _busy
                          ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.audio_file_outlined),
                      label: Text(hasAudio ? 'Replace file' : 'Pick audio file'),
                    ),
                    if (hasAudio)
                      OutlinedButton.icon(
                        onPressed: () => ref.read(playerProvider.notifier).play(Playable.preview(_post())),
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: const Text('Play preview'),
                      ),
                  ],
                ),
              ],
            ),
          ),
          TextField(controller: _title, decoration: adminField(context, 'Title'), textCapitalization: TextCapitalization.sentences),
          TextField(
            controller: _description,
            minLines: 3,
            maxLines: 8,
            textCapitalization: TextCapitalization.sentences,
            decoration: adminField(context, 'Description'),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Category', style: AppText.body(weight: FontWeight.w500)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 8,
                children: [
                  for (final cat in AudioCategory.values)
                    QualiaPill(label: cat.label, active: _category == cat, onTap: () => setState(() => _category = cat)),
                ],
              ),
            ],
          ),
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox.square(dimension: 88, child: CoverImage(_cover)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Cover (optional)', style: AppText.body(weight: FontWeight.w500)),
                    Text(_cover == null ? 'Without one, a gold blob is shown.' : 'Shown in lists and the player.',
                        style: AppText.sub(context, size: 12)),
                    Row(
                      children: [
                        TextButton(onPressed: _pickCover, child: Text(_cover == null ? 'Add cover' : 'Change')),
                        if (_cover != null)
                          TextButton(
                            onPressed: () => setState(() => _cover = null),
                            style: TextButton.styleFrom(foregroundColor: c.textSecondary),
                            child: const Text('Remove'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
