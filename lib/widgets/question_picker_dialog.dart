import 'dart:math';

import 'package:flutter/material.dart';

import '../data/question_bank.dart';
import 'buttons.dart';

/// 「选择题库」弹窗：从题库列表中指定要在单项训练中练习的题目。
///
/// 顶部内置「随机抽一题」入口（替代原右上角「随机抽题」按钮），
/// 列表支持按题面 / 答案关键字搜索，当前题目高亮标记。
class QuestionPickerDialog extends StatefulWidget {
  final Question current;

  const QuestionPickerDialog({super.key, required this.current});

  /// 弹出选题列表，返回用户选中的题目（取消或点遮罩返回 null）。
  static Future<Question?> show(
    BuildContext context, {
    required Question current,
  }) {
    return showDialog<Question>(
      context: context,
      barrierColor: const Color(0xBB05080C),
      builder: (_) => QuestionPickerDialog(current: current),
    );
  }

  @override
  State<QuestionPickerDialog> createState() => _QuestionPickerDialogState();
}

class _QuestionPickerDialogState extends State<QuestionPickerDialog> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() => _query = _searchController.text.trim());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Question> get _filtered {
    if (_query.isEmpty) return QuestionBank.bank;
    return QuestionBank.bank
        .where(
          (q) => q.broadcast.contains(_query) || q.answerText.contains(_query),
        )
        .toList();
  }

  void _pick(Question question) => Navigator.of(context).pop(question);

  void _random() {
    final pool = QuestionBank.bank.where((q) => q != widget.current).toList();
    _pick(pool[Random().nextInt(pool.length)]);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF141B24),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0x1FFFFFFF)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 580, maxHeight: 540),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _header(),
              const SizedBox(height: 12),
              _searchField(),
              const SizedBox(height: 10),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    _randomTile(),
                    if (_filtered.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 28),
                        child: Center(
                          child: Text(
                            '没有匹配的题目，换个关键字试试',
                            style: TextStyle(
                              fontSize: 13,
                              color: Color(0x66FFFFFF),
                            ),
                          ),
                        ),
                      ),
                    for (final question in _filtered) _questionTile(question),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                '点按题目立即开始训练 · 组合题（超越前方车辆）需按顺序完成 4 步',
                style: TextStyle(fontSize: 11, color: Color(0x55FFFFFF)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: const Color(0x1FFFFFFF),
            border: Border.all(color: const Color(0x1FFFFFFF)),
          ),
          child: const Icon(
            Icons.menu_book,
            size: 19,
            color: Color(0xFF64B5F6),
          ),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '选择题库',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFF2F5F9),
                ),
              ),
              SizedBox(height: 1),
              Text(
                '指定要练习的题目，或随机抽一题',
                style: TextStyle(fontSize: 11, color: Color(0x66FFFFFF)),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: const Color(0x1A64B5F6),
            border: Border.all(color: const Color(0x4464B5F6)),
          ),
          child: Text(
            '共 ${QuestionBank.bank.length} 题',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF64B5F6),
            ),
          ),
        ),
        const SizedBox(width: 6),
        RoundIconButton(
          icon: Icons.close,
          tooltip: '关闭',
          onTap: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }

  Widget _searchField() {
    return Container(
      height: 42,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: const Color(0xFF0F151C),
        border: Border.all(color: const Color(0x1FFFFFFF)),
      ),
      child: TextField(
        controller: _searchController,
        cursorColor: const Color(0xFFFFC24B),
        style: const TextStyle(fontSize: 14, color: Color(0xFFF2F5F9)),
        decoration: const InputDecoration(
          hintText: '搜索题目 / 灯光操作，如：路口、远近光',
          hintStyle: TextStyle(fontSize: 13, color: Color(0x55FFFFFF)),
          prefixIcon: Icon(Icons.search, size: 18, color: Color(0x66FFFFFF)),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(vertical: 11),
        ),
      ),
    );
  }

  Widget _randomTile() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GestureDetector(
        onTap: _random,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: const LinearGradient(
              colors: [Color(0x33FFC24B), Color(0x1AFF9E2C)],
            ),
            border: Border.all(color: const Color(0x66FFC24B)),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0x33FFC24B),
                ),
                child: const Icon(
                  Icons.casino,
                  size: 18,
                  color: Color(0xFFFFC24B),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '随机抽一题',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFFFE9B3),
                      ),
                    ),
                    SizedBox(height: 1),
                    Text(
                      '从题库随机抽取（与当前题目不同）',
                      style: TextStyle(fontSize: 11, color: Color(0x99FFFFFF)),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward,
                size: 16,
                color: Color(0xFFFFC24B),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _questionTile(Question question) {
    final isCurrent = question == widget.current;
    final multi = question.steps.length > 1;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GestureDetector(
        onTap: () => _pick(question),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: isCurrent
                ? const Color(0x1AFFC24B)
                : const Color(0x0AFFFFFF),
            border: Border.all(
              color: isCurrent
                  ? const Color(0x66FFC24B)
                  : const Color(0x14FFFFFF),
            ),
          ),
          child: Row(
            children: [
              // 题号徽标
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(9),
                  color: const Color(0x14FFFFFF),
                  border: Border.all(color: const Color(0x1FFFFFFF)),
                ),
                alignment: Alignment.center,
                child: Text(
                  '${QuestionBank.bank.indexOf(question) + 1}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Color(0x99FFFFFF),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      question.broadcast,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        height: 1.25,
                        fontWeight: isCurrent
                            ? FontWeight.w800
                            : FontWeight.w700,
                        color: isCurrent
                            ? const Color(0xFFFFE9B3)
                            : const Color(0xFFF2F5F9),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(
                          question.steps.first.icon,
                          size: 12,
                          color: const Color(0x88FFFFFF),
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            question.answerText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Color(0x88FFFFFF),
                            ),
                          ),
                        ),
                        if (multi) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(6),
                              color: const Color(0x2264B5F6),
                            ),
                            child: const Text(
                              '组合 4 步',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF64B5F6),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              if (isCurrent)
                const Padding(
                  padding: EdgeInsets.only(left: 8),
                  child: Row(
                    children: [
                      Icon(
                        Icons.play_circle,
                        size: 16,
                        color: Color(0xFFFFC24B),
                      ),
                      SizedBox(width: 4),
                      Text(
                        '当前',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFFFC24B),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
