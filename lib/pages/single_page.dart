import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../data/question_bank.dart';
import '../models/light_state.dart';
import '../services/audio_service.dart';
import '../widgets/app_background.dart';
import '../widgets/buttons.dart';
import '../widgets/dashboard.dart';
import '../widgets/option_selector.dart';
import '../widgets/question_card.dart';
import '../widgets/question_picker_dialog.dart';
import '../widgets/stat_chip.dart';

/// 单项训练：从题库选择题卡练习（或随机抽题），选项即时预览灯光；
/// 单步题选完提交判定，多步组合题（超越前方车辆）实时监测每一步操作，
/// 选对即自动记录该步并进入下一步，无需手动提交。
class SinglePage extends StatefulWidget {
  const SinglePage({super.key});

  @override
  State<SinglePage> createState() => _SinglePageState();
}

class _SinglePageState extends State<SinglePage> {
  final _audio = AudioService.instance;
  final _random = Random();

  late Question _current;
  LightOption? _selected;
  int _step = 0; // 组合操作（超车题）的当前步骤索引，普通题恒为 0
  _Result _result = _Result.idle;
  String? _stepFlash; // 实时记录步骤后的短暂提示
  Timer? _flashTimer;

  int _trained = 0;
  int _right = 0;
  Timer? _nextTimer; // 判定后自动进入下一题的定时器

  bool get _multi => _current.steps.length > 1;

  bool get _locked => _result == _Result.correct || _result == _Result.wrong;

  @override
  void initState() {
    super.initState();
    _current = _pickRandom();
    WidgetsBinding.instance.addPostFrameCallback((_) => _broadcast());
  }

  @override
  void dispose() {
    _nextTimer?.cancel();
    _flashTimer?.cancel();
    _audio.stop();
    super.dispose();
  }

  Question _pickRandom({Question? excluding}) {
    final pool = QuestionBank.bank.where((q) => q != excluding).toList();
    return pool[_random.nextInt(pool.length)];
  }

  void _broadcast() => _audio.play(_current.voice);

  /// 选项点击：多步组合题实时监测（选对即记录一步、选错即判错），
  /// 单步题仅选中预览，由「提交」完成判定。
  void _onSelected(LightOption option) {
    if (_locked) return;
    if (_multi) {
      _judgeStep(option);
      return;
    }
    setState(() {
      _selected = option;
      _result = _Result.idle;
    });
  }

  /// 实时判定当前步骤：正确则记录并推进（最后一步直接判对结束本题），
  /// 错误则立即结束本题并展示正确答案。
  void _judgeStep(LightOption option) {
    final ok =
        LightState.from(option) == LightState.from(_current.steps[_step]);
    if (!ok) {
      _finish(option, false);
      return;
    }
    if (_step < _current.steps.length - 1) {
      setState(() {
        _step++;
        _selected = option;
        _stepFlash = '第 $_step 步已记录';
      });
      _flashTimer?.cancel();
      _flashTimer = Timer(const Duration(milliseconds: 1000), () {
        if (mounted) setState(() => _stepFlash = null);
      });
      return;
    }
    _finish(option, true);
  }

  /// 单步题提交判定（多步组合题为实时判定，不经过这里）。
  void _submit() {
    if (_locked || _multi) return;
    if (_selected == null) {
      setState(() => _result = _Result.tip);
      return;
    }
    final ok =
        LightState.from(_selected!) == LightState.from(_current.steps.first);
    _finish(_selected!, ok);
  }

  /// 本题判定完毕：计入统计、展示反馈，随后自动抽取下一题并播报。
  void _finish(LightOption option, bool ok) {
    setState(() {
      _selected = option;
      _trained++;
      _result = ok ? _Result.correct : _Result.wrong;
      if (ok) _right++;
    });
    _scheduleNext();
  }

  void _scheduleNext() {
    _nextTimer?.cancel();
    _nextTimer = Timer(
      Duration(milliseconds: _result == _Result.correct ? 1100 : 1900),
      () {
        if (mounted) _randomQuestion();
      },
    );
  }

  /// 应用一道题目：重置作答状态并立即播报语音。
  void _applyQuestion(Question question) {
    _nextTimer?.cancel();
    _flashTimer?.cancel();
    setState(() {
      _current = question;
      _selected = null;
      _step = 0;
      _result = _Result.idle;
      _stepFlash = null;
    });
    _broadcast();
  }

  /// 手动「随机抽题」与判定后的自动抽题共用：抽取一题（与当前题不同）。
  void _randomQuestion() => _applyQuestion(_pickRandom(excluding: _current));

  Future<void> _pickQuestion() async {
    _nextTimer?.cancel();
    final picked = await QuestionPickerDialog.show(context, current: _current);
    if (!mounted) return;
    if (picked != null) {
      _applyQuestion(picked);
    } else if (_locked) {
      // 取消选择时若本题已判定完毕，恢复自动抽题节奏，避免流程卡住。
      _scheduleNext();
    }
  }

  LightState get _previewState {
    switch (_result) {
      case _Result.wrong:
        return LightState.from(_current.steps[_step]); // 展示当前步骤的正确灯光
      case _Result.correct:
      case _Result.tip:
      case _Result.idle:
        return _selected == null ? LightState.off : LightState.from(_selected!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rate = _trained == 0 ? 0 : (_right * 100 / _trained).round();

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
            child: Column(
              children: [
                _header(rate),
                const SizedBox(height: 8),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(flex: 2, child: _questionCard()),
                      const SizedBox(width: 10),
                      Expanded(flex: 3, child: Dashboard(state: _previewState)),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                _bottomBar(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------- 顶部：返回 / 统计 / 选择题库 ----------
  Widget _header(int rate) {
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
            '单项训练',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Color(0xFFF2F5F9),
            ),
          ),
          const SizedBox(width: 12),
          StatChip(label: '已练 $_trained'),
          const SizedBox(width: 8),
          StatChip(label: '正确率 $rate%', color: const Color(0xFF3DDC84)),
          const Spacer(),
          PillButton(
            icon: Icons.format_list_bulleted,
            label: '选择题目',
            onPressed: _pickQuestion,
          ),
        ],
      ),
    );
  }

  // ---------- 题目区域 ----------
  Widget _questionCard() {
    final accent = switch (_result) {
      _Result.correct => const Color(0xFF3DDC84),
      _Result.wrong => const Color(0xFFFF5252),
      _Result.tip => const Color(0xFFFFC24B),
      _Result.idle => null,
    };
    return QuestionCard(
      question: _current,
      step: _step,
      accent: accent,
      failed: _result == _Result.wrong,
      replayColor: const Color(0xFFFFC24B),
      onReplay: _broadcast,
      footer: _footer(),
    );
  }

  /// 卡片底部：步骤记录提示 + 判定结果横幅。
  Widget _footer() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: _stepFlash == null
              ? const SizedBox.shrink()
              : Container(
                  key: ValueKey(_stepFlash),
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: const Color(0x223DDC84),
                    border: Border.all(color: const Color(0x663DDC84)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.check_circle,
                        size: 13,
                        color: Color(0xFF3DDC84),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        _stepFlash!,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF7CF0AC),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
        _resultBanner(),
      ],
    );
  }

  Widget _resultBanner() {
    switch (_result) {
      case _Result.idle:
        return Row(
          children: [
            Icon(
              _multi ? Icons.bolt : Icons.touch_app,
              size: 15,
              color: const Color(0x66FFFFFF),
            ),
            const SizedBox(width: 6),
            Text(
              _multi ? '组合操作：选择正确灯光即自动记录下一步，无需提交' : '选择灯光操作后点击提交，自动进入下一题',
              style: const TextStyle(fontSize: 12, color: Color(0x66FFFFFF)),
            ),
          ],
        );
      case _Result.tip:
        return const Row(
          children: [
            Icon(Icons.info_outline, size: 16, color: Color(0xFFFFC24B)),
            SizedBox(width: 6),
            Text(
              '请先选择一个灯光操作',
              style: TextStyle(fontSize: 13, color: Color(0xFFFFC24B)),
            ),
          ],
        );
      case _Result.correct:
      case _Result.wrong:
        final ok = _result == _Result.correct;
        final color = ok ? const Color(0xFF3DDC84) : const Color(0xFFFF5252);
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: color.withValues(alpha: 0.14),
            border: Border.all(color: color.withValues(alpha: 0.45)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                ok ? Icons.check_circle : Icons.cancel,
                size: 17,
                color: color,
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ok ? '回答正确' : '回答错误',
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
  }

  // ---------- 底部：选项 + 提交 / 提示 ----------
  Widget _bottomBar() {
    return SizedBox(
      height: 78,
      child: Row(
        children: [
          Expanded(
            child: OptionSelector(selected: _selected, onSelected: _onSelected),
          ),
          const SizedBox(width: 10),
          if (_multi)
            _sideHint(Icons.bolt, '实时记录\n无需提交')
          else
            PillButton(
              icon: Icons.check,
              label: '提交',
              tone: PillTone.green,
              onPressed: _result == _Result.idle || _result == _Result.tip
                  ? _submit
                  : null,
            ),
        ],
      ),
    );
  }

  Widget _sideHint(IconData icon, String text) {
    return SizedBox(
      width: 150,
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: const Color(0x0AFFFFFF),
          border: Border.all(color: const Color(0x1FFFFFFF)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: const Color(0x99FFFFFF)),
            const SizedBox(width: 8),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                height: 1.3,
                color: Color(0x99FFFFFF),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _Result { idle, tip, correct, wrong }
