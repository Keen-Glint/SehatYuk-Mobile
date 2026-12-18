import 'package:flutter/material.dart';

/// Sistem motion ringan SehatYuk (tanpa package eksternal) berdasarkan 5 prinsip:
/// 1. Easing: ease-out (Curves.easeOutCubic)
/// 2. Stagger: 50 ms per item (dibatasi agar daftar panjang tetap responsif)
/// 3. Press: skala 0.96 saat ditekan + pantulan halus saat dilepas
/// 4. Durasi: 200–300 ms
/// 5. Origin: transisi layar membesar lembut dari tombol/tengah
class AppMotion {
  const AppMotion._();

  static const Duration fast = Duration(milliseconds: 200);
  static const Duration medium = Duration(milliseconds: 260);
  static const Duration route = Duration(milliseconds: 280);
  static const Duration staggerStep = Duration(milliseconds: 50);
  static const int maxStaggerIndex = 5;

  static const Curve easeOut = Curves.easeOutCubic;
  static const Curve springOut = Curves.easeOutBack;
}

/// Efek tekan 0.96 + spring lembut untuk kartu dan tombol pintasan utama.
class PressableScale extends StatefulWidget {
  const PressableScale({
    super.key,
    required this.child,
    this.pressedScale = 0.96,
    this.enabled = true,
  });

  final Widget child;
  final double pressedScale;
  final bool enabled;

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _isPressed = false;

  void _setPressed(bool value) {
    if (!widget.enabled || _isPressed == value) return;
    setState(() => _isPressed = value);
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return widget.child;
    }

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _isPressed ? widget.pressedScale : 1.0,
        duration: _isPressed
            ? const Duration(milliseconds: 110)
            : AppMotion.fast,
        curve: _isPressed ? AppMotion.easeOut : AppMotion.springOut,
        child: widget.child,
      ),
    );
  }
}

/// Animasi masuk berurutan (stagger 50 ms, dibatasi 6 item pertama) dengan
/// fade + slide lembut ke atas. Tidak memakai Timer terpisah agar aman untuk test.
class StaggeredFadeSlide extends StatelessWidget {
  const StaggeredFadeSlide({
    super.key,
    required this.index,
    required this.child,
    this.offsetY = 12.0,
  });

  final int index;
  final Widget child;
  final double offsetY;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return child;
    }

    final int clampedIndex = index.clamp(0, AppMotion.maxStaggerIndex);
    final int delayMs = clampedIndex * AppMotion.staggerStep.inMilliseconds;
    final int totalMs = AppMotion.medium.inMilliseconds + delayMs;
    final double startFraction = totalMs == 0 ? 0.0 : delayMs / totalMs;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: totalMs),
      curve: Interval(startFraction, 1.0, curve: AppMotion.easeOut),
      child: child,
      builder: (BuildContext context, double value, Widget? builtChild) {
        return Opacity(
          opacity: value.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, (1.0 - value) * offsetY),
            child: builtChild,
          ),
        );
      },
    );
  }
}

/// Transisi halaman halus (280 ms, ease-out, skala 0.94 -> 1.0 + fade)
/// untuk membuka layar fitur unggulan dari tombol pintasan.
Route<T> buildOriginRoute<T>({
  required WidgetBuilder builder,
  Alignment alignment = Alignment.center,
}) {
  return PageRouteBuilder<T>(
    transitionDuration: AppMotion.route,
    reverseTransitionDuration: AppMotion.fast,
    pageBuilder: (
      BuildContext context,
      Animation<double> animation,
      Animation<double> secondaryAnimation,
    ) {
      return builder(context);
    },
    transitionsBuilder: (
      BuildContext context,
      Animation<double> animation,
      Animation<double> secondaryAnimation,
      Widget child,
    ) {
      if (MediaQuery.disableAnimationsOf(context)) {
        return child;
      }

      final Animation<double> curved = CurvedAnimation(
        parent: animation,
        curve: AppMotion.easeOut,
        reverseCurve: Curves.easeInCubic,
      );

      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.95, end: 1.0).animate(curved),
          alignment: alignment,
          child: child,
        ),
      );
    },
  );
}
