import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../routing/app_routes.dart';
import '../services/auth_service.dart';
import '../theme/app_text.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';

class AuthenticationScreen extends StatelessWidget {
  const AuthenticationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -1),
            radius: 1.2,
            colors: [Color(0xFF5B0B54), Color(0xFF26082F), PwColors.bgBase],
            stops: [0, 0.45, 1],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(32, 18, 32, 34),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(
                  onPressed: context.canPop() ? context.pop : null,
                  icon: const Icon(Icons.arrow_back_rounded),
                  color: Colors.white70,
                  tooltip: 'Back',
                ),
                Expanded(child: AuthIntro(showReturningCopy: true)),
                AuthButtons(
                  onAuthenticated: () async {
                    if (context.mounted) context.go(AppRoutes.alarms);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AuthIntro extends StatelessWidget {
  const AuthIntro({super.key, this.showReturningCopy = false});

  final bool showReturningCopy;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 76,
          height: 76,
          decoration: BoxDecoration(
            gradient: PwColors.primaryGradient,
            borderRadius: PwRadii.all(24),
            boxShadow: PwShadows.glow(PwColors.magenta),
          ),
          alignment: Alignment.center,
          child: Text('P', style: PwText.display(38)),
        ),
        const SizedBox(height: 18),
        Text(
          showReturningCopy
              ? 'Welcome back'
              : 'Save your streak\nacross devices',
          style: PwText.titleXl(Colors.white).copyWith(fontSize: 36),
        ),
        const SizedBox(height: 18),
        Text(
          showReturningCopy
              ? 'Sign in to get back to your alarms, high scores and streak.'
              : 'Sign in and your alarms, high scores and 14-day streak '
                    'follow you to a new phone.',
          style: PwText.body(Colors.white.withValues(alpha: 0.55)),
        ),
      ],
    );
  }
}

enum _AuthMethod { google, apple }

class AuthButtons extends ConsumerStatefulWidget {
  const AuthButtons({super.key, required this.onAuthenticated});

  final Future<void> Function() onAuthenticated;

  @override
  ConsumerState<AuthButtons> createState() => _AuthButtonsState();
}

class _AuthButtonsState extends ConsumerState<AuthButtons> {
  _AuthMethod? _busyMethod;

  @override
  Widget build(BuildContext context) {
    final isIOS = defaultTargetPlatform == TargetPlatform.iOS;
    return Column(
      children: [
        _button(_AuthMethod.google),
        if (isIOS) ...[const SizedBox(height: 12), _button(_AuthMethod.apple)],
      ],
    );
  }

  Widget _button(_AuthMethod method) {
    final isApple = method == _AuthMethod.apple;
    final isBusy = _busyMethod == method;
    final disabled = _busyMethod != null;
    final label = isApple ? 'Continue with Apple' : 'Continue with Google';

    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: isApple ? Colors.black : Colors.white,
        shape: StadiumBorder(
          side: isApple
              ? BorderSide(color: Colors.white.withValues(alpha: 0.18))
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: disabled ? null : () => _authenticate(method),
          child: SizedBox(
            height: PwSizes.primaryButton,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (isBusy)
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: isApple ? Colors.white : Colors.black,
                    ),
                  )
                else
                  Icon(
                    isApple ? Icons.apple : Icons.g_mobiledata_rounded,
                    size: 25,
                    color: isApple ? Colors.white : Colors.black,
                  ),
                const SizedBox(width: 10),
                Text(
                  isBusy ? 'Signing in…' : label,
                  style: PwText.rowTitle(
                    isApple ? Colors.white : PwColors.bgBase,
                  ).copyWith(fontSize: 16),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _authenticate(_AuthMethod method) async {
    setState(() => _busyMethod = method);
    try {
      final service = ref.read(authServiceProvider);
      if (method == _AuthMethod.apple) {
        await service.signInWithApple();
      } else {
        await service.signInWithGoogle();
      }
      if (mounted) await widget.onAuthenticated();
    } on AuthCancelledException {
      // Closing the provider sheet is an expected user action.
    } on AuthException catch (error) {
      if (mounted) showPwToast(context, error.message);
    } on Object {
      if (mounted) {
        showPwToast(context, 'Authentication failed. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _busyMethod = null);
    }
  }
}
