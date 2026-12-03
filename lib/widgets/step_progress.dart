import 'package:flutter/material.dart';

/// 组合操作（如「超越前方车辆」）的步骤进度条：
/// 已完成步骤绿色打勾，当前步高亮（失败时变红），后续步骤灰色。
class StepProgress extends StatelessWidget {
  final List<String> labels;
  final int current; // 当前步骤索引
  final bool failed; // 当前步是否已判错

  const StepProgress({
    super.key,
    required this.labels,
    required this.current,
    this.failed = false,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (var i = 0; i < labels.length; i++) ...[
          if (i > 0)
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Icon(
                Icons.arrow_forward,
                size: 11,
                color: Color(0x55FFFFFF),
              ),
            ),
          _chip(i),
        ],
      ],
    );
  }

  Widget _chip(int i) {
    final done = i < current;
    final active = i == current;
    final color = done
        ? const Color(0xFF3DDC84)
        : (active
              ? (failed ? const Color(0xFFFF5252) : const Color(0xFF64B5F6))
              : const Color(0x55FFFFFF));
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: active ? color.withValues(alpha: 0.16) : const Color(0x0AFFFFFF),
        border: Border.all(color: active ? color : const Color(0x1FFFFFFF)),
        boxShadow: active
            ? [BoxShadow(color: color.withValues(alpha: 0.30), blurRadius: 12)]
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (done)
            Icon(Icons.check, size: 12, color: color)
          else
            Text(
              '${i + 1}',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          const SizedBox(width: 4),
          Text(
            labels[i],
            style: TextStyle(
              fontSize: 11,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
