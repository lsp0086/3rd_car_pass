import 'package:flutter/material.dart';

import '../data/question_bank.dart';
import 'exam_page.dart';
import 'single_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF131C26), Color(0xFF0B1016)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFFC24B), Color(0xFFFF9800)],
                        ),
                      ),
                      child: const Icon(
                        Icons.lightbulb,
                        color: Color(0xFF241A00),
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '科目三 · 灯光模拟训练',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFF2F5F9),
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          '夜间灯光考试训练场（横屏）',
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0x99FFFFFF),
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    _InfoChip(icon: Icons.record_voice_over, label: '真实考场语音'),
                    const SizedBox(width: 10),
                    _InfoChip(
                      icon: Icons.quiz_outlined,
                      label: '题库 ${QuestionBank.bank.length} 题',
                    ),
                  ],
                ),
                const Spacer(),
                Row(
                  children: [
                    Expanded(
                      child: _ModeCard(
                        accent: const Color(0xFFFFC24B),
                        icon: Icons.touch_app_outlined,
                        title: '单项训练',
                        subtitle: '随机单项练习',
                        bullets: const [
                          '随机播报一题，连续抽题不重复',
                          '底部选项翻页选择灯光操作',
                          '提交即时校验，自动抽下一题',
                        ],
                        buttonText: '开始训练',
                        onTap: () => _open(context, const SinglePage()),
                      ),
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      child: _ModeCard(
                        accent: const Color(0xFF64B5F6),
                        icon: Icons.timer_outlined,
                        title: '模拟训练',
                        subtitle: '全真模拟考试',
                        bullets: const [
                          '按考场规则随机抽题（8 题）',
                          '每题 5 秒倒计时，选完即判',
                          '全部答完评定成绩与错题回顾',
                        ],
                        buttonText: '进入模拟',
                        onTap: () => _open(context, const ExamPage()),
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                const Center(
                  child: Text(
                    '请开启前照灯 · 近光灯 · 远光灯 · 远近光交替 · 示廓灯+双闪 · 雾灯+双闪',
                    style: TextStyle(fontSize: 12, color: Color(0x55FFFFFF)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: const Color(0x14FFFFFF),
        border: Border.all(color: const Color(0x1FFFFFFF)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 15, color: const Color(0xAAFFFFFF)),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: Color(0xCCFFFFFF)),
          ),
        ],
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  final Color accent;
  final IconData icon;
  final String title;
  final String subtitle;
  final List<String> bullets;
  final String buttonText;
  final VoidCallback onTap;

  const _ModeCard({
    required this.accent,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.bullets,
    required this.buttonText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          color: const Color(0xFF161D26),
          border: Border.all(color: const Color(0x1FFFFFFF)),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: 0.08),
              blurRadius: 30,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent.withValues(alpha: 0.16),
                    border: Border.all(color: accent.withValues(alpha: 0.5)),
                  ),
                  child: Icon(icon, color: accent, size: 26),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFF2F5F9),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 13, color: accent),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (final b in bullets)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      size: 15,
                      color: accent.withValues(alpha: 0.9),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      b,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xB3FFFFFF),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: accent.withValues(alpha: 0.14),
                  border: Border.all(color: accent.withValues(alpha: 0.45)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      buttonText,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(Icons.arrow_forward, size: 16, color: accent),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
