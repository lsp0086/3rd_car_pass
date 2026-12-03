import 'package:flutter/material.dart';

import '../data/question_bank.dart';
import 'question_text.dart';
import 'step_progress.dart';

/// 题目卡片（单项训练 / 模拟训练共用）：
/// 左上角语音重播按钮 + 自动缩放的题目文字 +（组合题）步骤进度 + 底部反馈区。
class QuestionCard extends StatelessWidget {
  final Question question;
  final int step;
  final Color? accent; // 边框强调色（判定反馈），null 为默认
  final bool failed;
  final Color replayColor;
  final VoidCallback onReplay;
  final Widget footer;

  const QuestionCard({
    super.key,
    required this.question,
    required this.step,
    required this.onReplay,
    required this.footer,
    this.accent,
    this.failed = false,
    this.replayColor = const Color(0xFF64B5F6),
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      padding: const EdgeInsets.fromLTRB(16, 13, 16, 11),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF18202B), Color(0xFF111821)],
        ),
        border: Border.all(
          color: accent ?? const Color(0x1FFFFFFF),
          width: accent != null ? 1.6 : 1,
        ),
        boxShadow: [
          if (accent != null)
            BoxShadow(
              color: accent!.withValues(alpha: 0.22),
              blurRadius: 26,
              offset: const Offset(0, 4),
            ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 重播语音播报
              GestureDetector(
                onTap: onReplay,
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: replayColor.withValues(alpha: 0.14),
                    border: Border.all(
                      color: replayColor.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Icon(Icons.campaign, color: replayColor, size: 20),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '语音播报',
                      style: TextStyle(
                        fontSize: 11,
                        color: Color(0x55FFFFFF),
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    // 换题时淡入上浮，题目文字按可用宽度自动缩放字号。
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 240),
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position:
                              Tween(
                                begin: const Offset(0, 0.18),
                                end: Offset.zero,
                              ).animate(
                                CurvedAnimation(
                                  parent: animation,
                                  curve: Curves.easeOutCubic,
                                ),
                              ),
                          child: child,
                        ),
                      ),
                      child: QuestionText(
                        key: ValueKey(question.broadcast),
                        text: question.broadcast,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (question.steps.length > 1) ...[
            const SizedBox(height: 8),
            StepProgress(
              labels: question.steps.map((e) => e.label).toList(),
              current: step,
              failed: failed,
            ),
          ],
          const Spacer(),
          Align(alignment: Alignment.bottomLeft, child: footer),
        ],
      ),
    );
  }
}
