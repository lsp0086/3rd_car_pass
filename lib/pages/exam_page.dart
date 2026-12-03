import 'dart:async';

import 'package:flutter/material.dart';

import '../data/question_bank.dart';
import '../models/light_state.dart';
import '../services/audio_service.dart';
import '../widgets/dashboard.dart';
import '../widgets/option_selector.dart';
import '../widgets/stat_chip.dart';

enum _Phase { intro, testing, finished }

/// 模拟训练：按考场合规抽题组合随机抽题，每题 5 秒内作答并即时判定。
class ExamPage extends StatefulWidget {
  const ExamPage({super.key});

  @override
  State<ExamPage> createState() => _ExamPageState();
}

class _ExamPageState extends State<ExamPage> {
  static const _limit = 5; // 每题 5 秒

  final _audio = AudioService.instance;
  StreamSubscription<void>? _completeSub;

  _Phase _phase = _Phase.intro;
  List<Question> _queue = QuestionBank.composeExam();
  int _index = 0;

  LightOption? _selected;
  bool _feedback = false; // 判定展示中，锁定选项
  bool _lastCorrect = false;
  bool _timeout = false;

  int _correct = 0;
  int _wrong = 0;
  int _left = _limit;
  bool _questionStarted = false;
  Timer? _timer;
  final List<(String, String)> _wrongRecap = []; // (题目, 正确答案)

  Question get _current => _queue[_index];

  @override
  void initState() {
    super.initState();
    _completeSub = _audio.onComplete.listen((_) {
      if (_phase == _Phase.intro) _startQuestion();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _completeSub?.cancel();
    _audio.stop();
    super.dispose();
  }

  // ---------- 流程 ----------

  void _startExam() {
    setState(() {
      _queue = QuestionBank.composeExam();
      _index = 0;
      _correct = 0;
      _wrong = 0;
      _wrongRecap.clear();
      _phase = _Phase.testing;
      _questionStarted = false;
    });
    _audio.play(kVoiceIntro); // 播放开场语音，结束后自动开始第 1 题
    // 兜底：语音资源异常（无声环境）时，最长等待 6 秒后自动开题，避免流程卡死。
    Future<void>.delayed(const Duration(seconds: 6)).then((_) {
      if (mounted && _phase == _Phase.testing && !_questionStarted) {
        _startQuestion();
      }
    });
  }

  void _startQuestion() {
    _timer?.cancel();
    _questionStarted = true;
    setState(() {
      _selected = null;
      _feedback = false;
      _timeout = false;
      _left = _limit;
    });
    _audio.play(_current.voice);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_left <= 1) {
        timer.cancel();
        _onTimeout();
      } else {
        setState(() => _left--);
      }
    });
  }

  void _onAnswer(LightOption option) {
    if (_feedback || _phase != _Phase.testing) return;
    _timer?.cancel();
    final ok = LightState.from(option) == LightState.from(_current.answer);
    if (!ok) {
      _wrong++;
      _wrongRecap.add((_current.broadcast, _current.answer.label));
    } else {
      _correct++;
    }
    setState(() {
      _selected = option;
      _feedback = true;
      _lastCorrect = ok;
      _timeout = false;
    });
    _afterFeedback(ok);
  }

  void _onTimeout() {
    if (_feedback) return;
    _wrong++;
    _wrongRecap.add((_current.broadcast, _current.answer.label));
    setState(() {
      _feedback = true;
      _lastCorrect = false;
      _timeout = true;
    });
    _afterFeedback(false);
  }

  void _afterFeedback(bool ok) {
    // 正确延迟进入下一题；错误展示正误与正确答案后继续。
    Future<void>.delayed(
      ok
          ? const Duration(milliseconds: 900)
          : const Duration(milliseconds: 2200),
    ).then((_) {
      if (!mounted) return;
      _next();
    });
  }

  void _next() {
    if (_phase != _Phase.testing) return;
    if (_index >= _queue.length - 1) {
      _timer?.cancel();
      setState(() => _phase = _Phase.finished);
      _audio.play(kVoiceClose); // 收场语音：请关闭所有灯光
      return;
    }
    setState(() => _index++);
    _startQuestion();
  }

  LightState get _previewState {
    if (_feedback && !_lastCorrect) return LightState.from(_current.answer);
    if (_selected == null) return LightState.off;
    return LightState.from(_selected!);
  }

  // ---------- UI ----------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // 横屏下刘海/挖孔位于屏幕边缘，SafeArea 保证顶部返回键等按钮可点击。
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              child: Column(
                children: [
                  _header(),
                  const SizedBox(height: 8),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(flex: 2, child: _questionCard()),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 3,
                          child: Dashboard(state: _previewState),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  _bottomBar(),
                ],
              ),
            ),
          ),
          if (_phase == _Phase.intro) _introOverlay(),
          if (_phase == _Phase.finished) _resultOverlay(),
        ],
      ),
    );
  }

  Widget _header() {
    return SizedBox(
      height: 46,
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back, color: Color(0xFFE6EBF1)),
            tooltip: '返回首页',
          ),
          const SizedBox(width: 2),
          const Text(
            '模拟考试',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Color(0xFFF2F5F9),
            ),
          ),
          const SizedBox(width: 12),
          StatChip(label: '第 ${_index + 1} / ${_queue.length} 题'),
          const SizedBox(width: 8),
          StatChip(label: '答对 $_correct', color: const Color(0xFF3DDC84)),
          const SizedBox(width: 8),
          StatChip(label: '答错 $_wrong', color: const Color(0xFFFF5252)),
          const Spacer(),
          if (_phase == _Phase.testing) _countdown(),
        ],
      ),
    );
  }

  Widget _countdown() {
    final active = !_feedback;
    return Row(
      children: [
        Text(
          active ? '请在 5 秒内作答' : (_timeout ? '超时未作答' : '已作答'),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: _timeout
                ? const Color(0xFFFF5252)
                : (active ? const Color(0xCCFFFFFF) : const Color(0xFF3DDC84)),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 40,
          height: 40,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CircularProgressIndicator(
                value: _left / _limit,
                strokeWidth: 4,
                backgroundColor: const Color(0x22FFFFFF),
                valueColor: AlwaysStoppedAnimation(
                  _left <= 2
                      ? const Color(0xFFFF5252)
                      : const Color(0xFF64B5F6),
                ),
              ),
              Text(
                '$_left',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ---------- 题目区域 ----------
  Widget _questionCard() {
    final border = !_feedback
        ? const Color(0x1FFFFFFF)
        : (_lastCorrect ? const Color(0xFF3DDC84) : const Color(0xFFFF5252));
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: const Color(0xFF161D26),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: () => _audio.play(_current.voice),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0x3364B5F6),
                    border: Border.all(color: const Color(0x6664B5F6)),
                  ),
                  child: const Icon(
                    Icons.campaign,
                    color: Color(0xFF64B5F6),
                    size: 22,
                  ),
                ),
              ),
              const SizedBox(width: 14),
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
                    const SizedBox(height: 6),
                    Text(
                      _current.broadcast,
                      maxLines: 3,
                      style: const TextStyle(
                        fontSize: 23,
                        height: 1.25,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFF2F5F9),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Spacer(),
          Align(alignment: Alignment.bottomLeft, child: _feedbackBanner()),
        ],
      ),
    );
  }

  Widget _feedbackBanner() {
    if (!_feedback) return const SizedBox.shrink();
    final ok = _lastCorrect;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: ok ? const Color(0x223DDC84) : const Color(0x33FF5252),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            ok ? Icons.check_circle : Icons.cancel,
            color: ok ? const Color(0xFF3DDC84) : const Color(0xFFFF5252),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ok ? '回答正确' : (_timeout ? '超时未作答' : '回答错误'),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: ok ? const Color(0xFF3DDC84) : const Color(0xFFFF5252),
                ),
              ),
              if (!ok)
                Text(
                  '正确答案：${_current.answer.label}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xCCFFFFFF),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------- 底部：选项 + 提示 ----------
  Widget _bottomBar() {
    final locked = _phase != _Phase.testing || _feedback;
    return SizedBox(
      height: 78,
      child: Row(
        children: [
          Expanded(
            child: OptionSelector(selected: _selected, onSelected: _onAnswer),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 150,
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: const Color(0xFF161D26),
                border: Border.all(color: const Color(0x1FFFFFFF)),
              ),
              child: Text(
                locked ? '选择后自动判定' : '选择即判定 · 无需提交',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0x88FFFFFF),
                  height: 1.4,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _introOverlay() {
    return Container(
      color: const Color(0xCC0B1016),
      alignment: Alignment.center,
      child: Container(
        width: 520,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: const Color(0xFF161D26),
          border: Border.all(color: const Color(0x1FFFFFFF)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.fact_check_outlined, color: Color(0xFF64B5F6)),
                SizedBox(width: 8),
                Text(
                  '模拟考试规则',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFF2F5F9),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              kExamRuleText,
              style: TextStyle(
                fontSize: 13,
                height: 1.6,
                color: Color(0xB3FFFFFF),
              ),
            ),
            const SizedBox(height: 18),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF64B5F6),
                  foregroundColor: const Color(0xFF08222F),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _startExam,
                icon: const Icon(Icons.play_arrow),
                label: const Text(
                  '开始考试',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _resultOverlay() {
    final passed = _correct == _queue.length;
    return Container(
      color: const Color(0xCC0B1016),
      alignment: Alignment.center,
      child: Container(
        width: 560,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: const Color(0xFF161D26),
          border: Border.all(
            color: passed ? const Color(0xFF3DDC84) : const Color(0xFFFF5252),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  passed
                      ? Icons.emoji_events_outlined
                      : Icons.sentiment_dissatisfied_outlined,
                  color: passed
                      ? const Color(0xFF3DDC84)
                      : const Color(0xFFFF5252),
                  size: 28,
                ),
                const SizedBox(width: 10),
                Text(
                  passed ? '恭喜通过！' : '未通过，继续加油',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFF2F5F9),
                  ),
                ),
                const Spacer(),
                Text(
                  '$_correct / ${_queue.length}',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: passed
                        ? const Color(0xFF3DDC84)
                        : const Color(0xFFFF5252),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              '考试已结束，请关闭所有灯光并起步继续完成考试。',
              style: TextStyle(fontSize: 12, color: Color(0x88FFFFFF)),
            ),
            if (_wrongRecap.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text(
                '错题回顾',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFFF5252),
                ),
              ),
              const SizedBox(height: 4),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final (q, a) in _wrongRecap)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Text(
                            '· $q  →  $a',
                            style: const TextStyle(
                              fontSize: 13,
                              height: 1.5,
                              color: Color(0xB3FFFFFF),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text(
                    '返回首页',
                    style: TextStyle(color: Color(0xAAFFFFFF)),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFC24B),
                    foregroundColor: const Color(0xFF241A00),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _startExam,
                  icon: const Icon(Icons.refresh),
                  label: const Text(
                    '再来一次',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
