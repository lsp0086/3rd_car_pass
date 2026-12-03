import 'package:flutter/material.dart';

/// 底部选项区的可选灯光操作。
///
/// 每个选项对应一种真实的灯光组合，选中后仪表盘即时预览该操作产生的灯光状态。
///
/// [seconds] 为考场上这种操作的限时（秒）：官方口径为「语音播报结束后 5 秒内
/// 完成操作」，但复合操作动作链更长——远近光交替需拨杆两次（每次间隔约
/// 0.5-1 秒）、双闪组合需两步（示廓/雾灯旋钮 + 危险报警灯按键），因此限时放宽。
enum LightOption {
  turnOnLow('开启前照灯', Icons.wb_twilight, 5),
  lowBeam('近光灯', Icons.tonality, 5),
  leftTurn('左转灯', Icons.turn_left, 5),
  rightTurn('右转灯', Icons.turn_right, 5),
  highBeam('远光灯', Icons.highlight, 5),
  flashAlternate('远近光交替', Icons.flash_on, 8),
  positionHazard('示廓灯+危险报警闪光灯', Icons.report_problem_outlined, 6),
  fogHazard('雾灯+危险报警闪光灯', Icons.blur_on, 6);

  final String label;
  final IconData icon;

  /// 该操作的限时（秒）。
  final int seconds;
  const LightOption(this.label, this.icon, this.seconds);
}

/// 灯光状态（仪表盘显示状态），由 [LightOption] 推导而来。
class LightState {
  final bool position; // 示廓灯（小灯）
  final bool low; // 近光灯
  final bool high; // 远光灯
  final bool leftTurn; // 左转向灯
  final bool rightTurn; // 右转向灯
  final bool fog; // 雾灯
  final bool hazard; // 危险报警闪光灯（双闪）
  final bool flashing; // 远近光交替动作进行中

  const LightState({
    this.position = false,
    this.low = false,
    this.high = false,
    this.leftTurn = false,
    this.rightTurn = false,
    this.fog = false,
    this.hazard = false,
    this.flashing = false,
  });

  static const off = LightState();

  factory LightState.from(LightOption option) {
    switch (option) {
      case LightOption.turnOnLow:
      case LightOption.lowBeam:
        return const LightState(low: true);
      case LightOption.leftTurn:
        return const LightState(low: true, leftTurn: true);
      case LightOption.rightTurn:
        return const LightState(low: true, rightTurn: true);
      case LightOption.highBeam:
        return const LightState(low: true, high: true);
      case LightOption.flashAlternate:
        return const LightState(low: true, flashing: true);
      case LightOption.positionHazard:
        return const LightState(position: true, hazard: true);
      case LightOption.fogHazard:
        return const LightState(position: true, fog: true, hazard: true);
    }
  }

  @override
  bool operator ==(Object other) =>
      other is LightState &&
      other.position == position &&
      other.low == low &&
      other.high == high &&
      other.leftTurn == leftTurn &&
      other.rightTurn == rightTurn &&
      other.fog == fog &&
      other.hazard == hazard &&
      other.flashing == flashing;

  @override
  int get hashCode => Object.hash(
    position,
    low,
    high,
    leftTurn,
    rightTurn,
    fog,
    hazard,
    flashing,
  );
}

/// 单项训练 / 模拟考试共用的抽题说明文案（对齐考场规则表）。
const String kExamRuleText = '''
模拟考试共 8 题（首尾固定，中段顺序随机）：
· 第 1 题固定「请开启前照灯」，最后 1 题固定「路边临时停车」
· 近光题：跟车 / 会车 / 通过有交通信号灯控制的路口
· 「急弯 / 坡道 / 拱桥 / 人行横道 / 无信号灯路口」五选一（远近光交替）
· 「超越前方车辆」为组合操作：
  左转灯 → 远近光灯交替 → 右转灯 → 回近光灯，需按顺序逐步完成
· 远光灯题（无照明 / 照明不良）固定入卷
· 待语音播报结束后开始计时：单步操作 5 秒，
  远近光交替 8 秒，双闪组合 6 秒；组合操作逐步计时
· 答完全部题目后评定成绩，错一题即不通过''';
