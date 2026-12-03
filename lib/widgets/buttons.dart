import 'package:flutter/material.dart';

/// 按钮基调：琥珀（主操作）/ 蓝（次操作）/ 绿（确认）/ 幽灵（弱操作）。
enum PillTone { amber, blue, green, ghost }

/// 全局统一的主操作按钮：渐变胶囊 + 轻微辉光，禁用时自动淡出。
class PillButton extends StatelessWidget {
  final IconData? icon;
  final String label;
  final VoidCallback? onPressed;
  final PillTone tone;
  final bool dense;

  const PillButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.tone = PillTone.amber,
    this.dense = false,
  });

  /// (渐变起点, 渐变终点, 前景色/文字色)
  (Color, Color, Color) get _palette => switch (tone) {
    PillTone.amber => (
      const Color(0xFFFFC24B),
      const Color(0xFFFF9E2C),
      const Color(0xFF241A00),
    ),
    PillTone.blue => (
      const Color(0xFF64B5F6),
      const Color(0xFF3E9BEA),
      const Color(0xFF06283D),
    ),
    PillTone.green => (
      const Color(0xFF3DDC84),
      const Color(0xFF2FBF73),
      const Color(0xFF052B18),
    ),
    PillTone.ghost => (
      const Color(0x14FFFFFF),
      const Color(0x14FFFFFF),
      const Color(0xCCFFFFFF),
    ),
  };

  @override
  Widget build(BuildContext context) {
    final p = _palette;
    final enabled = onPressed != null;
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: GestureDetector(
        onTap: enabled ? onPressed : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: EdgeInsets.symmetric(
            horizontal: dense ? 15 : 20,
            vertical: dense ? 8 : 11,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            gradient: tone == PillTone.ghost
                ? null
                : LinearGradient(colors: [p.$1, p.$2]),
            border: tone == PillTone.ghost
                ? Border.all(color: const Color(0x33FFFFFF))
                : null,
            boxShadow: enabled && tone != PillTone.ghost
                ? [
                    BoxShadow(
                      color: p.$1.withValues(alpha: 0.32),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: dense ? 16 : 18, color: p.$3),
                const SizedBox(width: 7),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: dense ? 13 : 15,
                  fontWeight: FontWeight.w700,
                  color: p.$3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 圆角图标按钮：返回 / 关闭等轻量操作。
class RoundIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color color;

  const RoundIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.color = const Color(0xFFE6EBF1),
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: const Color(0x14FFFFFF),
            border: Border.all(color: const Color(0x1FFFFFFF)),
          ),
          child: Icon(icon, size: 19, color: color),
        ),
      ),
    );
  }
}
