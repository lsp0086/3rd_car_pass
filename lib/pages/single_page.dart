import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../data/question_bank.dart';
import '../models/light_state.dart';
import '../services/audio_service.dart';
import '../widgets/dashboard.dart';
import '../widgets/option_selector.dart';
import '../widgets/stat_chip.dart';

/// 单项训练：随机播报一题（与上一题不一致），选项选择，提交校验后自动抽取下一题。
/// 布局：题目区（左） / 灯光演示区（右）左右分栏，底部一排紧凑选项。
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
  _Result _result = _Result.idle;

  int _trained = 0;
  int _right = 0;
  Timer? _nextTimer; // 提交后自动进入下一题的定时器

  @override
  void initState() {
    super.initState();
    _current = _pickRandom();
    WidgetsBinding.instance.addPostFrameCallback((_) => _broadcast());
  }

  @override
  void dispose() {
    _nextTimer?.cancel();
    _audio.stop();
    super.dispose();
  }

  Question _pickRandom({Question? excluding}) {
    final pool = QuestionBank.bank.where((q) => q != excluding).toList();
    return pool[_random.nextInt(pool.length)];
  }

  void _broadcast() => _audio.play(_current.voice);

  void _onSelected(LightOption option) {
    if (_result == _Result.correct || _result == _Result.wrong) return;
    setState(() {
      _selected = option;
      _result = _Result.idle;
    });
  }

  /// 抽取下一题（与上一题不一致）并播报。手动「随机抽题」与提交后自动抽题共用。
  void _randomQuestion() {
    setState(() {
      _current = _pickRandom(excluding: _current);
      _selected = null;
      _result = _Result.idle;
    });
    _broadcast();
  }

  void _submit() {
    if (_result == _Result.correct || _result == _Result.wrong) return;
    if (_selected == null) {
      setState(() => _result = _Result.tip);
      return;
    }
    final ok = LightState.from(_selected!) == LightState.from(_current.answer);
    setState(() {
      _trained++;
      _result = ok ? _Result.correct : _Result.wrong;
      if (ok) _right++;
    });
    // 展示正误反馈后自动抽取下一题并播报，保持连续抽题不重复。
    _nextTimer?.cancel();
    _nextTimer = Timer(Duration(milliseconds: ok ? 1100 : 1900), () {
      if (mounted) _randomQuestion();
    });
  }

  LightState get _previewState {
    switch (_result) {
      case _Result.wrong:
        return LightState.from(_current.answer); // 展示正确灯光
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
      body: SafeArea(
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
    );
  }

  // ---------- 顶部：标题 / 统计 / 随机抽题 ----------
  Widget _header(int rate) {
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
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFFC24B),
              foregroundColor: const Color(0xFF241A00),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () {
              _nextTimer?.cancel();
              _randomQuestion();
            },
            icon: const Icon(Icons.casino, size: 18),
            label: const Text(
              '随机抽题',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- 题目区域 ----------
  Widget _questionCard() {
    final border = switch (_result) {
      _Result.correct => const Color(0xFF3DDC84),
      _Result.wrong => const Color(0xFFFF5252),
      _Result.tip => const Color(0xFFFFC24B),
      _Result.idle => const Color(0x1FFFFFFF),
    };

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
              // 重新播报
              GestureDetector(
                onTap: _broadcast,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0x33FFC24B),
                    border: Border.all(color: const Color(0x66FFC24B)),
                  ),
                  child: const Icon(
                    Icons.campaign,
                    color: Color(0xFFFFC24B),
                    size: 22,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              // 播报文字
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
          Align(alignment: Alignment.bottomLeft, child: _resultBanner()),
        ],
      ),
    );
  }

  Widget _resultBanner() {
    if (_result == _Result.idle) {
      return const Row(
        children: [
          Icon(Icons.lightbulb_outline, size: 15, color: Color(0x66FFFFFF)),
          SizedBox(width: 6),
          Text(
            '选择灯光操作提交，自动进入下一题',
            style: TextStyle(fontSize: 12, color: Color(0x66FFFFFF)),
          ),
        ],
      );
    }
    if (_result == _Result.tip) {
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
    }
    final ok = _result == _Result.correct;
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
                ok ? '回答正确' : '回答错误',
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

  // ---------- 底部：选项 + 提交 ----------
  Widget _bottomBar() {
    return SizedBox(
      height: 78,
      child: Row(
        children: [
          Expanded(
            child: OptionSelector(selected: _selected, onSelected: _onSelected),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 96,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: _result == _Result.idle
                    ? const Color(0xFF2F6B3A)
                    : const Color(0xFF22303C),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: _submit,
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check, size: 22),
                  SizedBox(height: 2),
                  Text(
                    '提交',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum _Result { idle, tip, correct, wrong }
