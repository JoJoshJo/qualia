import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_gradients.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/validators.dart';
import '../../../core/widgets/glass_icon_button.dart';
import '../../../core/widgets/gold_button.dart';
import '../../../core/widgets/qualia_background.dart';
import '../../auth/data/session.dart';
import '../../profile/data/user_profile.dart';
import '../data/interests.dart';
import 'interests_step.dart';
import 'profile_step.dart';
import 'terms_step.dart';

/// Three steps: terms → interests → profile. Saved on Finish.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const _steps = 3;

  final _pages = PageController();
  final _name = TextEditingController();
  final _username = TextEditingController();

  int _step = 0;
  DateTime? _termsAcceptedAt;
  final _interests = <String>{};
  Uint8List? _photo;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name.addListener(_refresh);
    _username.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _pages.dispose();
    _name.dispose();
    _username.dispose();
    super.dispose();
  }

  bool get _canContinue => switch (_step) {
        0 => _termsAcceptedAt != null,
        1 => _interests.length >= kMinInterests,
        _ => Validators.displayName(_name.text) == null &&
            Validators.username(_username.text) == null,
      };

  void _goTo(int step) {
    FocusScope.of(context).unfocus();
    setState(() => _step = step);
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(step);
    } else {
      _pages.animateToPage(
        step,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  Future<void> _back() async {
    if (_step > 0) {
      _goTo(_step - 1);
      return;
    }
    // Leaving the first step signs out, so ask first.
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign out and go back?'),
        content: const Text('You\'ll return to the welcome screen and can sign in again.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Stay', style: AppText.body(color: AppColors.mist)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (ok ?? false) await ref.read(sessionProvider.notifier).signOut();
  }

  Future<void> _next() async {
    if (!_canContinue) return;
    if (_step < _steps - 1) {
      _goTo(_step + 1);
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(sessionProvider.notifier).completeOnboarding(
            UserProfile(
              displayName: _name.text.trim(),
              username: _username.text,
              // Keep the picker's order.
              interests: [
                for (final i in kInterests)
                  if (_interests.contains(i.label)) i.label,
              ],
              termsAcceptedAt: _termsAcceptedAt!,
              photo: _photo,
            ),
          );
      // The router redirect moves us on to Home.
    } on Object catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Couldn\'t save: $e')));
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: QualiaBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Row(
                    children: [
                      GlassIconButton(
                        icon: Icons.arrow_back_rounded,
                        tooltip: 'Back',
                        onPressed: _saving ? null : _back,
                      ),
                      Expanded(child: Center(child: _ProgressDots(step: _step, count: _steps))),
                      const SizedBox(width: 44),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView(
                    controller: _pages,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      TermsStep(
                        accepted: _termsAcceptedAt != null,
                        onChanged: (v) => setState(
                          () => _termsAcceptedAt = v ? DateTime.now() : null,
                        ),
                      ),
                      InterestsStep(
                        selected: _interests,
                        onToggle: (label) => setState(() {
                          if (!_interests.remove(label)) _interests.add(label);
                        }),
                      ),
                      ProfileStep(
                        nameController: _name,
                        usernameController: _username,
                        photo: _photo,
                        onPhotoChanged: (bytes) => setState(() => _photo = bytes),
                        onSubmit: _next,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
                  child: GoldButton(
                    label: _step == _steps - 1 ? 'Finish' : 'Continue',
                    expand: true,
                    loading: _saving,
                    onPressed: _canContinue ? _next : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProgressDots extends StatelessWidget {
  const _ProgressDots({required this.step, required this.count});

  final int step;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Step ${step + 1} of $count',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: i == step ? 24 : 8,
              height: 8,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                gradient: i <= step ? AppGradients.gold : null,
                color: i <= step ? null : AppColors.mist.withValues(alpha: 0.25),
                boxShadow: i == step
                    ? const [BoxShadow(color: Color(0x66D9B26F), blurRadius: 10)]
                    : null,
              ),
            ),
        ],
      ),
    );
  }
}
