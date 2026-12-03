import 'package:flutter/material.dart';

/// 题目播报文字：按可用宽度自动缩放字号，保证长题目完整显示、不溢出卡片。
///
/// 考场的播报句子长短差异大（最短 5 字、最长 18 字），固定字号在窄屏或
/// 判定横幅出现时容易把题目卡片顶爆；这里从 [maxFontSize] 逐级递减试排，
/// 取第一个能容纳进 [maxLines] 行的字号，短题保持大字号、长题自动缩小。
class QuestionText extends StatelessWidget {
  final String text;
  final double maxFontSize;
  final double minFontSize;
  final int maxLines;
  final Color color;

  const QuestionText({
    super.key,
    required this.text,
    this.maxFontSize = 23,
    this.minFontSize = 14,
    this.maxLines = 3,
    this.color = const Color(0xFFF2F5F9),
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 260.0;
        final fontSize = _fitFontSize(
          text: text,
          maxWidth: maxWidth,
          maxFontSize: maxFontSize,
          minFontSize: minFontSize,
          maxLines: maxLines,
          textScaler: MediaQuery.textScalerOf(context),
        );
        return Text(
          text,
          maxLines: maxLines,
          style: TextStyle(
            fontSize: fontSize,
            height: 1.25,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        );
      },
    );
  }
}

/// 从大到小试排，返回第一个在 [maxLines] 行内放得下的字号；
/// 都放不下时退回 [minFontSize]（由 Text 的 ellipsis 兜底截断）。
double _fitFontSize({
  required String text,
  required double maxWidth,
  required double maxFontSize,
  required double minFontSize,
  required int maxLines,
  required TextScaler textScaler,
}) {
  var size = maxFontSize;
  while (size > minFontSize) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: size,
          height: 1.25,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: maxLines,
      textScaler: textScaler,
    )..layout(maxWidth: maxWidth);
    final fits = !painter.didExceedMaxLines;
    painter.dispose();
    if (fits) return size;
    size -= 1;
  }
  return minFontSize;
}
