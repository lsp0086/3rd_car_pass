import 'package:flutter/material.dart';

/// 顶部统计小标签（已练/正确率/进度等）。
class StatChip extends StatelessWidget {
  final String label;
  final Color color;

  const StatChip({
    super.key,
    required this.label,
    this.color = const Color(0xAAFFFFFF),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: color.withValues(alpha: 0.10),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
