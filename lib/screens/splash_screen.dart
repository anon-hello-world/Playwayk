import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_text.dart';
import '../theme/tokens.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.destination});

  final String destination;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  static const _tagline = 'Play To Wake';
  static const _typingDelay = Duration(milliseconds: 280);
  static const _characterDelay = Duration(milliseconds: 85);
  static const _departureDelay = Duration(milliseconds: 520);

  Timer? _startTimer;
  Timer? _typingTimer;
  Timer? _departureTimer;
  int _visibleCharacters = 0;

  @override
  void initState() {
    super.initState();
    _startTimer = Timer(_typingDelay, _startTyping);
  }

  void _startTyping() {
    if (!mounted) return;
    _typingTimer = Timer.periodic(_characterDelay, (timer) {
      if (!mounted) return;
      if (_visibleCharacters < _tagline.length) {
        setState(() => _visibleCharacters += 1);
      }
      if (_visibleCharacters == _tagline.length) {
        timer.cancel();
        _departureTimer = Timer(_departureDelay, _continue);
      }
    });
  }

  void _continue() {
    if (mounted) context.go(widget.destination);
  }

  @override
  void dispose() {
    _startTimer?.cancel();
    _typingTimer?.cancel();
    _departureTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visibleText = _tagline.substring(0, _visibleCharacters);
    final typing = _visibleCharacters < _tagline.length;

    return Scaffold(
      backgroundColor: PwColors.bgBase,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.18),
            radius: 0.92,
            colors: [Color(0xFF3B126D), Color(0xFF160624), PwColors.bgBase],
            stops: [0, 0.58, 1],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  'assets/logo/playwayk_logo.png',
                  width: 190,
                  height: 190,
                  fit: BoxFit.contain,
                  semanticLabel: 'Playwayk logo',
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 36,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        visibleText,
                        key: const ValueKey('splash-tagline'),
                        style: PwText.titleLg(Colors.white).copyWith(
                          fontSize: 21,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 2.4,
                        ),
                      ),
                      AnimatedOpacity(
                        opacity: typing ? 1 : 0,
                        duration: PwDurations.fast,
                        child: Container(
                          width: 2,
                          height: 24,
                          margin: const EdgeInsets.only(left: 3),
                          decoration: BoxDecoration(
                            color: PwColors.magenta,
                            borderRadius: PwRadii.all(PwRadii.pill),
                          ),
                        ),
                      ),
                    ],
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
