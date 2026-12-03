import 'package:flutter/material.dart';

/// 底部选项区的可选灯光操作。
///
/// 每个选项对应一种真实的灯光组合，选中后仪表盘即时预览该操作产生的灯光状态。
enum LightOption {
  turnOnLow('开启前照灯', Icons.wb_twilight),
  lowBeam('近光灯', Icons.tonality),
  highBeam('远光灯', Icons.highlight),
  flashAlternate('远近光交替', Icons.flash_on),
  positionHazard('示廓灯+危险报警闪光灯', Icons.report_problem_outlined),
  fogHazard('雾灯+危险报警闪光灯', Icons.blur_on);

  final String label;
  final IconData icon;
  const LightOption(this.label, this.icon);
}

/// 灯光状态（仪表盘显示状态），由 [LightOption] 推导而来。
class LightState {
  final bool position; // 示廓灯（小灯）
  final bool low; // 近光灯
  final bool high; // 远光灯
  final bool fog; // 雾灯
  final bool hazard; // 危险报警闪光灯（双闪）
  final bool flashing; // 远近光交替动作进行中

  const LightState({
    this.position = false,
    this.low = false,
    this.high = false,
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
      other.fog == fog &&
      other.hazard == hazard &&
      other.flashing == flashing;

  @override
  int get hashCode => Object.hash(position, low, high, fog, hazard, flashing);
}

/// 单项训练 / 模拟考试共用的「5选1 + 2选1」抽题说明文案。
const String kExamRuleText = '''
模拟考试共 8 题：
· 第 1 题固定「请开启前照灯」
· 从 5 道「远近光交替」题中随机抽 3 道
· 从 2 道「近光灯」题中随机抽 2 道
· 后 2 题固定「远光灯」「路边临时停车」
· 每题限时 5 秒，答完全部题目后评定成绩''';
