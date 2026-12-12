import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/motion/hero_cover.dart';
import '../../../core/motion/motion.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_icon_button.dart';
import '../../../core/widgets/gold_button.dart';
import '../../../core/widgets/progress_dots.dart';
import '../../../core/widgets/qualia_background.dart';
import '../../../mock/mock_assets.dart';
import '../data/plan_generator.dart';
import '../data/plan_models.dart';
import '../state/plan_controller.dart';
import 'plan_widgets.dart';

/// One question per screen. Single answers move on by themselves; "What
/// helps you" takes 1–3 and the last screen builds the plan.
class PlanQuizPage extends ConsumerStatefulWidget {
  const PlanQuizPage({super.key, this.returnToPlan = false});

  /// Opened from My plan: pop back to it when done (else replace with it).
  final bool returnToPlan;

  @override
  ConsumerState<PlanQuizPage> createState() => _PlanQuizPageState();
}

class _PlanQuizPageState extends ConsumerState<PlanQuizPage> {
  static const _count = 6;

  int _step = 0;
  bool _forward = true;
  PlanGoal? _goal;
  PlanExperience? _experience;
  int? _minutes;
  PlanTimeOfDay? _time;

  /// The user tapped a "Best time" answer; until then it follows the goal's
  /// suggestion.
  bool _timeChosen = false;
  final _helps = <PlanHelp>{};
  int _days = 5;
  bool _building = false;
  Timer? _advance;

  @override
  void dispose() {
    _advance?.cancel();
    super.dispose();
  }

  bool get _answered => switch (_step) {
    0 => _goal != null,
    1 => _experience != null,
    2 => _minutes != null,
    3 => _time != null,
    4 => _helps.isNotEmpty,
    _ => true,
  };

  void _go(int step) {
    _advance?.cancel();
    setState(() {
      _forward = step > _step;
      _step = step;
      if (step == 3 && !_timeChosen) _time = PlanGenerator.suggestedTime(_goal);
    });
  }

  void _back() => _step == 0 ? context.pop() : _go(_step - 1);

  /// Single choice: show the gold state for a moment, then move on.
  void _pick(VoidCallback set) {
    setState(set);
    _advance?.cancel();
    _advance = Timer(Motion.reduced(context) ? Duration.zero : const Duration(milliseconds: 260), () {
      if (mounted) _go(_step + 1);
    });
  }

  Future<void> _build() async {
    setState(() => _building = true);
    await ref
        .read(planProvider.notifier)
        .create(
          PlanAnswers(
            goal: _goal!,
            experience: _experience!,
            minutes: _minutes!,
            time: _time!,
            helps: {..._helps},
            days: _days,
          ),
        );
    if (!mounted) return;
    widget.returnToPlan ? context.pop() : context.pushReplacement(Routes.plan);
  }

  @override
  Widget build(BuildContext context) {
    final reduced = Motion.reduced(context);
    final last = _step == _count - 1;
    return QualiaBackground(
      child: Stack(
        children: [
          const Positioned.fill(child: _SoftPhoto()),
          Scaffold(
            backgroundColor: Colors.transparent,
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        GlassIconButton(icon: Icons.arrow_back_rounded, tooltip: 'Back', onPressed: _back),
                        Expanded(
                          child: Center(
                            child: ProgressDots(step: _step, count: _count),
                          ),
                        ),
                        const SizedBox(width: 44),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const Center(child: PlanBadge(heroTag: HeroTags.planCard, size: 56)),
                    const SizedBox(height: 8),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: reduced ? Motion.short : Motion.medium,
                        switchInCurve: Motion.curve,
                        switchOutCurve: Curves.easeIn,
                        transitionBuilder: (child, anim) {
                          final incoming = child.key == ValueKey(_step);
                          final dx = (_forward == incoming ? 1 : -1) * 0.12;
                          final fade = FadeTransition(opacity: anim, child: child);
                          if (reduced) return fade;
                          return SlideTransition(
                            position: Tween(begin: Offset(dx, 0), end: Offset.zero).animate(anim),
                            child: fade,
                          );
                        },
                        child: KeyedSubtree(key: ValueKey(_step), child: _question()),
                      ),
                    ),
                    GoldButton(
                      label: last ? 'Build my plan' : 'Next',
                      icon: last ? Icons.auto_awesome_rounded : Icons.arrow_forward_rounded,
                      expand: true,
                      loading: _building,
                      onPressed: !_answered ? null : (last ? _build : () => _go(_step + 1)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _question() => switch (_step) {
    0 => _Question(
      title: 'What would you like more of?',
      children: [
        for (final g in PlanGoal.values)
          PlanChoice(label: g.label, selected: _goal == g, onTap: () => _pick(() => _goal = g)),
      ],
    ),
    1 => _Question(
      title: 'How familiar is this?',
      children: [
        for (final e in PlanExperience.values)
          PlanChoice(label: e.label, selected: _experience == e, onTap: () => _pick(() => _experience = e)),
      ],
    ),
    2 => _Question(
      title: 'How much time a day?',
      subtitle: 'Short and often works better than long and rare.',
      children: [
        for (final m in planMinuteOptions)
          PlanChoice(label: '$m minutes', selected: _minutes == m, onTap: () => _pick(() => _minutes = m)),
      ],
    ),
    3 => _Question(
      title: 'When suits you best?',
      subtitle: !_timeChosen && _time != null
          ? 'Suggested for ${_goal!.label.toLowerCase()}. Pick another if it suits you better.'
          : 'Your reminder will be at this time.',
      children: [
        for (final t in PlanTimeOfDay.values)
          PlanChoice(
            label: t.label,
            selected: _time == t,
            onTap: () => _pick(() {
              _time = t;
              _timeChosen = true;
            }),
          ),
      ],
    ),
    4 => _Question(
      title: 'What helps you?',
      subtitle: 'Pick one to three.',
      children: [
        for (final h in PlanHelp.values)
          PlanChoice(
            label: h.label,
            selected: _helps.contains(h),
            multi: true,
            onTap: () => setState(() => _helps.contains(h) ? _helps.remove(h) : _helps.add(h)),
          ),
      ],
    ),
    _ => _Question(
      title: 'How many days a week?',
      subtitle: 'Rest days are spread out. You can change them later.',
      children: [
        for (final d in planDayOptions)
          PlanChoice(label: '$d days', selected: _days == d, onTap: () => setState(() => _days = d)),
      ],
    ),
  };
}

class _Question extends StatelessWidget {
  const _Question({required this.title, required this.children, this.subtitle});

  final String title;
  final String? subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(6, 16, 6, 16),
      children: [
        Semantics(
          header: true,
          child: Text(title, textAlign: TextAlign.center, style: AppText.display(size: 28)),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 8),
          Text(
            subtitle!,
            textAlign: TextAlign.center,
            style: AppText.body(size: 14, color: context.colors.textSecondary),
          ),
        ],
        const SizedBox(height: 24),
        for (final c in children) Padding(padding: const EdgeInsets.only(bottom: 10), child: c),
      ],
    );
  }
}

/// A softly blurred photo behind the quiz, under a scrim of the page colour
/// so text keeps its contrast. Decoded tiny and scaled up: the blur costs
/// nothing per frame (a live blur filter would redraw on every slide).
class _SoftPhoto extends StatelessWidget {
  const _SoftPhoto();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image(
            image: ResizeImage(const AssetImage(Photos.categoryMeditate), width: 36),
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
            gaplessPlayback: true,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  c.base.withValues(alpha: c.isDark ? 0.55 : 0.62),
                  c.base.withValues(alpha: c.isDark ? 0.72 : 0.8),
                  c.base.withValues(alpha: 0.94),
                ],
                stops: const [0, 0.55, 1],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
