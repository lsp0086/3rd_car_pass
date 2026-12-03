import 'package:flutter/material.dart';

import '../data/question_bank.dart';
import '../widgets/app_background.dart';
import '../widgets/buttons.dart';
import 'exam_page.dart';
import 'single_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _topBar(),
                const Spacer(),
                Row(
                  children: [
                    Expanded(
                      child: _ModeCard(
                        accent: const Color(0xFFFFC24B),
                        icon: Icons.touch_app_outlined,
                        title: '单项训练',
                        subtitle: '自由选题练习',
                        tag: '题库 ${QuestionBank.bank.length} 题',
                        bullets: const [
                          '选择题卡练习，也可一键随机抽题',
                          '远近交替组合操作实时记录步骤',
                          '答对自动进入下一题，答错展示正解',
                        ],
                        buttonText: '开始训练',
                        tone: PillTone.amber,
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
                        tag: '8 题 · 限时作答',
                        bullets: const [
                          '按考场规则随机抽题（8 题）',
                          '语音播报结束后按操作限时作答',
                          '超车题为转灯组合操作，实时判定',
                        ],
                        buttonText: '进入模拟',
                        tone: PillTone.blue,
                        onTap: () => _open(context, const ExamPage()),
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                _footer(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 顶部标题栏：应用标识 + 信息标签。
  Widget _topBar() {
    return Row(
      children: [
        Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
              colors: [Color(0xFFFFC24B), Color(0xFFFF9800)],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0x66FFC24B),
                blurRadius: 24,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: const Icon(
            Icons.lightbulb,
            color: Color(0xFF241A00),
            size: 30,
          ),
        ),
        const SizedBox(width: 16),
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '科目三 · 灯光模拟训练',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: Color(0xFFF2F5F9),
                letterSpacing: 0.5,
              ),
            ),
            SizedBox(height: 3),
            Text(
              '夜间灯光考试训练场 · 横屏体验',
              style: TextStyle(fontSize: 13, color: Color(0x99FFFFFF)),
            ),
          ],
        ),
        const Spacer(),
        const _InfoChip(icon: Icons.record_voice_over, label: '真实考场语音'),
        const SizedBox(width: 10),
        _InfoChip(
          icon: Icons.casino,
          label: '题库 ${QuestionBank.bank.length} 题',
        ),
      ],
    );
  }

  /// 底部灯光速记条目。
  Widget _footer() {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          color: const Color(0x0AFFFFFF),
          border: Border.all(color: const Color(0x14FFFFFF)),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.tips_and_updates, size: 15, color: Color(0x66FFFFFF)),
            SizedBox(width: 8),
            Text(
              '前照灯 · 近光灯 · 左转灯 · 右转灯 · 远光灯 · 远近光交替 · 示廓灯+双闪 · 雾灯+双闪',
              style: TextStyle(fontSize: 12, color: Color(0x66FFFFFF)),
            ),
          ],
        ),
      ),
    );
  }

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 280),
        pageBuilder: (context, _, _) => page,
        transitionsBuilder: (context, animation, secondary, child) =>
            FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween(begin: const Offset(0, 0.03), end: Offset.zero)
                    .animate(
                      CurvedAnimation(
                        parent: animation,
                        curve: Curves.easeOutCubic,
                      ),
                    ),
                child: child,
              ),
            ),
      ),
    );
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
          const SizedBox(width: 7),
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
  final String tag;
  final List<String> bullets;
  final String buttonText;
  final PillTone tone;
  final VoidCallback onTap;

  const _ModeCard({
    required this.accent,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.tag,
    required this.bullets,
    required this.buttonText,
    required this.tone,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onTap,
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF18202B), Color(0xFF111821)],
          ),
          border: Border.all(color: accent.withValues(alpha: 0.28)),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: 0.10),
              blurRadius: 34,
              spreadRadius: 2,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: accent.withValues(alpha: 0.16),
                      border: Border.all(color: accent.withValues(alpha: 0.5)),
                      boxShadow: [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.35),
                          blurRadius: 20,
                        ),
                      ],
                    ),
                    child: Icon(icon, color: accent, size: 27),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 23,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFF2F5F9),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      color: accent.withValues(alpha: 0.12),
                      border: Border.all(color: accent.withValues(alpha: 0.35)),
                    ),
                    child: Text(
                      tag,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              for (final b in bullets)
                Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 18,
                        height: 18,
                        margin: const EdgeInsets.only(top: 1),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: accent.withValues(alpha: 0.16),
                        ),
                        child: Icon(Icons.check, size: 11, color: accent),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          b,
                          style: const TextStyle(
                            fontSize: 13.5,
                            height: 1.35,
                            color: Color(0xB3FFFFFF),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: PillButton(
                  label: buttonText,
                  icon: Icons.arrow_forward,
                  tone: tone,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
