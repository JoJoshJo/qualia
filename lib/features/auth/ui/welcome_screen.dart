import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/gold_button.dart';
import '../../../mock/mock_assets.dart';
import '../data/app_user.dart';
import '../data/session.dart';
import 'social_buttons.dart';

/// Welcome / login. Matches design/mockups/qualia-login.html.
/// Always dark (photo + navy fade); the router wraps it in the dark theme.
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  SignInMethod? _busy;

  Future<void> _signIn(SignInMethod method) async {
    setState(() => _busy = method);
    final session = ref.read(sessionProvider.notifier);
    try {
      switch (method) {
        case SignInMethod.apple:
          await session.signInWithApple();
        case SignInMethod.google:
          await session.signInWithGoogle();
        case SignInMethod.email:
          break;
      }
      // The router redirect moves us on to onboarding.
    } on Object catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Sign in failed: $e')));
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = _busy != null;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: context.colors.base,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              Photos.loginBg,
              fit: BoxFit.cover,
              alignment: const Alignment(0, -0.4), // "center 30%"
              excludeFromSemantics: true,
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x261B2A41),
                    Color(0x001B2A41),
                    Color(0x8C1B2A41),
                    context.colors.base,
                    AppColors.navyBottom,
                  ],
                  stops: [0, 0.30, 0.55, 0.78, 1],
                ),
              ),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, c) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: c.maxHeight),
                    child: IntrinsicHeight(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 22),
                        child: Column(
                          children: [
                            SizedBox(height: c.maxHeight * 0.08),
                            const GlowingLogo(size: 128),
                            const Spacer(),
                            const SizedBox(height: 32),
                            Text(
                              'Explore what it\nmeans to be alive',
                              textAlign: TextAlign.center,
                              style: AppText.display(size: 34).copyWith(height: 1.1),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Conversations, meditations and journeys\nfrom voices that make you think.',
                              textAlign: TextAlign.center,
                              style: AppText.body(size: 13, color: context.colors.textSecondary)
                                  .copyWith(height: 1.5),
                            ),
                            const SizedBox(height: 26),
                            AuthButton.apple(
                              loading: _busy == SignInMethod.apple,
                              onPressed: busy ? null : () => _signIn(SignInMethod.apple),
                            ),
                            const SizedBox(height: 10),
                            AuthButton.google(
                              loading: _busy == SignInMethod.google,
                              onPressed: busy ? null : () => _signIn(SignInMethod.google),
                            ),
                            const SizedBox(height: 10),
                            GoldButton(
                              label: 'Sign up with email',
                              expand: true,
                              onPressed: busy ? null : () => context.push(Routes.signUp),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Already a member?',
                                  style: AppText.body(size: 12, color: context.colors.textSubtle),
                                ),
                                TextButton(
                                  onPressed: busy ? null : () => context.push(Routes.logIn),
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 6),
                                    minimumSize: const Size(48, 44),
                                  ),
                                  child: Text(
                                    'Log in',
                                    style: AppText.body(
                                      size: 12,
                                      weight: FontWeight.w500,
                                      color: context.colors.accent,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The podcast-cover logo in a gold-rimmed circle with a pulsing glow (5s).
/// Holds a steady glow when the system asks to reduce motion.
class GlowingLogo extends StatefulWidget {
  const GlowingLogo({super.key, this.size = 128});

  final double size;

  @override
  State<GlowingLogo> createState() => _GlowingLogoState();
}

class _GlowingLogoState extends State<GlowingLogo> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2500), // half of the 5s loop
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse
        ..stop()
        ..value = 0.5;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: 'The Qualia Experience logo',
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (context, child) {
          final t = Curves.easeInOut.transform(_pulse.value);
          return Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0x99D9B26F)),
              boxShadow: [
                // Thin outer ring.
                BoxShadow(
                  color: context.colors.accent.withValues(alpha: 0.08 - 0.03 * t),
                  spreadRadius: 8 + 6 * t,
                ),
                // Soft glow.
                BoxShadow(
                  color: context.colors.accent.withValues(alpha: 0.35 + 0.20 * t),
                  blurRadius: 50 + 30 * t,
                ),
              ],
            ),
            child: child,
          );
        },
        child: ClipOval(
          // The cover has wide black margins; zoom so the ring text fills the circle.
          child: Transform.scale(
            scale: 1.3,
            child: Image.asset(Photos.logo, fit: BoxFit.cover, excludeFromSemantics: true),
          ),
        ),
      ),
    );
  }
}
