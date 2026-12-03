import 'dart:async';

import 'package:flutter/material.dart';

import '../data/question_bank.dart';
import '../models/light_state.dart';
import '../services/audio_service.dart';
import '../widgets/app_background.dart';
import '../widgets/buttons.dart';
import '../widgets/dashboard.dart';
import '../widgets/option_selector.dart';
import '../widgets/question_card.dart';
import '../widgets/stat_chip.dart';

enum _Phase { intro, testing, finished }

/// 模拟训练：按考场合规抽题组合随机抽题，语音播报结束后按操作的考场限时
/// 倒计时作答并即时判定。
class ExamPage extends StatefulWidget {
  const ExamPage({super.key});

  @override
  State<ExamPage> createState() => _ExamPageState();
}

class _ExamPageState extends State<ExamPage> {
  final _audio = AudioService.instance;
  StreamSubscription<void>? _completeSub;

  _Phase _phase = _Phase.intro;
  List<Question> _queue = QuestionBank.composeExam();
  int _index = 0;

  LightOption? _selected;
  int _step = 0; // 组合操作（超车题）的当前步骤索引，普通题恒为 0
  bool _feedback = false; // 判定展示中，锁定选项
  bool _lastCorrect = false;
  bool _timeout = false;

  int _correct = 0;
  int _wrong = 0;
  int _left = 5; // 每题的剩余秒数，开题时按当前操作限时重置
  bool _questionStarted = false;
  bool _counting = false; // 倒计时是否已开始（语音播报结束后才开始）
  Timer? _timer;
  Timer? _countdownGuard; // 语音无回调时的兜底计时触发
  final List<(String, String)> _wrongRecap = []; // (题目, 正确答案)

  /// 当前步骤的限时（秒）：取自该步操作在真实考场中的动作耗时
  /// （单步 5 秒、双闪组合 6 秒、远近光交替 8 秒；组合操作逐步计时）。
  int get _limit => _current.limitAt(_step);

  Question get _current => _queue[_index];

  @override
  void initState() {
    super.initState();
    _completeSub = _audio.onComplete.listen((_) {
      if (!mounted) return;
      if (_phase == _Phase.intro) {
        _startQuestion();
      } else if (_phase == _Phase.testing && !_counting && !_feedback) {
        _beginCountdown(); // 语音播报结束后才开始倒计时
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _countdownGuard?.cancel();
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
    _countdownGuard?.cancel();
    _questionStarted = true;
    _counting = false;
    setState(() {
      _selected = null;
      _step = 0;
      _feedback = false;
      _timeout = false;
      _left = _limit;
    });
    _audio.play(_current.voice);
    // 兜底：语音资源异常（无声环境）时最长等待 10 秒后开始计时，避免流程卡死。
    _countdownGuard = Timer(const Duration(seconds: 10), () {
      if (mounted &&
          _phase == _Phase.testing &&
          _questionStarted &&
          !_counting &&
          !_feedback) {
        _beginCountdown();
      }
    });
  }

  /// 语音播报结束后开始倒计时（考规口径：在语音播报结束后 X 秒内完成操作）。
  void _beginCountdown() {
    if (!_questionStarted || _counting || _feedback) return;
    _countdownGuard?.cancel();
    _counting = true;
    _restartTimer();
  }

  /// 按当前步骤的限时重新跑倒计时（开题 / 组合操作进入下一步时调用）。
  void _restartTimer() {
    _timer?.cancel();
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
    final ok =
        LightState.from(option) == LightState.from(_current.steps[_step]);
    if (!ok) {
      _fail(option, timeout: false);
      return;
    }
    if (_step < _current.steps.length - 1) {
      // 组合操作：本步正确，进入下一步并按该步限时重新计时。
      setState(() {
        _step++;
        _selected = null;
        _left = _limit;
      });
      if (_counting) _restartTimer();
      return;
    }
    // 本题全部步骤完成，判对。
    _timer?.cancel();
    _countdownGuard?.cancel();
    _correct++;
    setState(() {
      _selected = option;
      _feedback = true;
      _lastCorrect = true;
      _timeout = false;
    });
    _afterFeedback(true);
  }

  void _onTimeout() {
    if (_feedback) return;
    _fail(null, timeout: true);
  }

  /// 本题判错：任一步骤选错或超时即结束本题，错题回顾记录完整操作序列。
  void _fail(LightOption? option, {required bool timeout}) {
    _timer?.cancel();
    _countdownGuard?.cancel();
    _wrong++;
    _wrongRecap.add((_current.broadcast, _current.answerText));
    setState(() {
      if (option != null) _selected = option;
      _feedback = true;
      _lastCorrect = false;
      _timeout = timeout;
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
    // 答错 / 超时后展示当前步骤的正确灯光。
    if (_feedback && !_lastCorrect) {
      return LightState.from(_current.steps[_step]);
    }
    if (_selected == null) {
      return LightState.off;
    }
    return LightState.from(_selected!);
  }

  // ---------- UI ----------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        child: Stack(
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
      ),
    );
  }

  Widget _header() {
    return SizedBox(
      height: 46,
      child: Row(
        children: [
          RoundIconButton(
            icon: Icons.arrow_back,
            tooltip: '返回首页',
            onTap: () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: 10),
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
    final urgent = _left <= 2;
    final ringColor = _timeout
        ? const Color(0xFFFF5252)
        : (urgent ? const Color(0xFFFF5252) : const Color(0xFF64B5F6));
    return Container(
      padding: const EdgeInsets.only(left: 14, right: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(23),
        color: const Color(0x14FFFFFF),
        border: Border.all(
          color: _timeout ? const Color(0x55FF5252) : const Color(0x1FFFFFFF),
        ),
      ),
      child: Row(
        children: [
          Text(
            active
                ? (_current.steps.length > 1
                      ? '第 ${_step + 1}/${_current.steps.length} 步 · 请在 $_limit 秒内作答'
                      : '请在 $_limit 秒内作答')
                : (_timeout ? '超时未作答' : '已作答'),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _timeout
                  ? const Color(0xFFFF5252)
                  : (active
                        ? const Color(0xCCFFFFFF)
                        : const Color(0xFF3DDC84)),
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
                  valueColor: AlwaysStoppedAnimation(ringColor),
                ),
                Text(
                  '$_left',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: urgent && active ? const Color(0xFFFF5252) : null,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------- 题目区域 ----------
  Widget _questionCard() {
    return QuestionCard(
      question: _current,
      step: _step,
      accent: !_feedback
          ? null
          : (_lastCorrect ? const Color(0xFF3DDC84) : const Color(0xFFFF5252)),
      failed: _feedback && !_lastCorrect,
      onReplay: () => _audio.play(_current.voice),
      footer: _feedbackBanner(),
    );
  }

  Widget _feedbackBanner() {
    if (!_feedback) return const SizedBox.shrink();
    final ok = _lastCorrect;
    final color = ok ? const Color(0xFF3DDC84) : const Color(0xFFFF5252);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: color.withValues(alpha: 0.14),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(ok ? Icons.check_circle : Icons.cancel, size: 17, color: color),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ok ? '回答正确' : (_timeout ? '超时未作答' : '回答错误'),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
              if (!ok)
                Text(
                  '正确答案：${_current.answerText}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
          Container(
            width: 150,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: const Color(0x0AFFFFFF),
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
        ],
      ),
    );
  }

  Widget _introOverlay() {
    final maxHeight = MediaQuery.of(context).size.height * 0.92;
    return OverlayScrim(
      child: Center(
        child: overlayEntrance(
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: Container(
              width: 520,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF18202B), Color(0xFF111821)],
                ),
                border: Border.all(color: const Color(0x22FFFFFF)),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0x66000000),
                    blurRadius: 40,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          color: const Color(0x2264B5F6),
                          border: Border.all(color: const Color(0x6664B5F6)),
                        ),
                        child: const Icon(
                          Icons.fact_check_outlined,
                          color: Color(0xFF64B5F6),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '模拟考试规则',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFFF2F5F9),
                              ),
                            ),
                            SizedBox(height: 1),
                            Text(
                              '按考场规则随机抽 8 题 · 首尾固定',
                              style: TextStyle(
                                fontSize: 11,
                                color: Color(0x66FFFFFF),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Flexible(
                    child: SingleChildScrollView(
                      child: Text(
                        kExamRuleText,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.6,
                          color: Color(0xB3FFFFFF),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Align(
                    alignment: Alignment.centerRight,
                    child: PillButton(
                      icon: Icons.play_arrow,
                      label: '开始考试',
                      onPressed: _startExam,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _resultOverlay() {
    final passed = _correct == _queue.length;
    final accent = passed ? const Color(0xFF3DDC84) : const Color(0xFFFF5252);
    final maxHeight = MediaQuery.of(context).size.height * 0.92;
    return OverlayScrim(
      child: Center(
        child: overlayEntrance(
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: Container(
              width: 560,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF18202B), Color(0xFF111821)],
                ),
                border: Border.all(color: accent.withValues(alpha: 0.6)),
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.18),
                    blurRadius: 40,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: accent.withValues(alpha: 0.16),
                          border: Border.all(
                            color: accent.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Icon(
                          passed
                              ? Icons.emoji_events_outlined
                              : Icons.sentiment_dissatisfied_outlined,
                          color: accent,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            passed ? '恭喜通过！' : '未通过，继续加油',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFF2F5F9),
                            ),
                          ),
                          Text(
                            '答对 $_correct 题 · 答错 $_wrong 题',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0x99FFFFFF),
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        '$_correct / ${_queue.length}',
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          color: accent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: _correct / _queue.length,
                      minHeight: 6,
                      backgroundColor: const Color(0x14FFFFFF),
                      valueColor: AlwaysStoppedAnimation(accent),
                    ),
                  ),
                  const SizedBox(height: 6),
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
                    const SizedBox(height: 6),
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          color: const Color(0x0AFFFFFF),
                          border: Border.all(color: const Color(0x14FFFFFF)),
                        ),
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final (q, a) in _wrongRecap)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 2,
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Icon(
                                        Icons.cancel,
                                        size: 13,
                                        color: Color(0xFFFF5252),
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          '$q  →  $a',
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
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      PillButton(
                        label: '返回首页',
                        tone: PillTone.ghost,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      const SizedBox(width: 10),
                      PillButton(
                        icon: Icons.refresh,
                        label: '再来一次',
                        onPressed: _startExam,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
