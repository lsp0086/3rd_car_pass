import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

/// 全局背景：深色渐变 + 两团柔和氛围光（左上暖色 / 右下冷色），
/// 让各页在统一的光影基调上更具层次感。
class AppBackground extends StatelessWidget {
  final Widget child;

  const AppBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF151E29), Color(0xFF0B1016)],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -130,
            left: -90,
            child: _glow(380, const Color(0x2EFFC24B)),
          ),
          Positioned(
            bottom: -150,
            right: -70,
            child: _glow(440, const Color(0x2264B5F6)),
          ),
          child,
        ],
      ),
    );
  }

  static Widget _glow(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
      ),
    );
  }
}

/// 弹层底幕：高斯模糊 + 暗色罩层，让规则 / 结果 / 选题弹窗更有空间感。
class OverlayScrim extends StatelessWidget {
  final Widget child;

  const OverlayScrim({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
        child: ColoredBox(color: const Color(0x99070B10), child: child),
      ),
    );
  }
}

/// 弹层卡片入场动画：淡入 + 轻微放大，统一用于各类弹窗。
Widget overlayEntrance(Widget child, {double fromScale = 0.94}) {
  return TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 260),
    curve: Curves.easeOutCubic,
    builder: (context, t, child) => Opacity(
      opacity: t,
      child: Transform.scale(
        scale: fromScale + (1 - fromScale) * t,
        child: child,
      ),
    ),
    child: child,
  );
}
