import '../models/light_state.dart';

/// 一道灯光考题：语音播报文字 + 对应考场语音文件 + 正确操作序列。
///
/// 多数题只需一步操作（[steps] 长度为 1）；「超越前方车辆」按考场规则表
/// 为组合操作：左转灯 → 远近光灯交替 → 右转灯 → 回近光灯，需按顺序逐步完成。
///
/// 限时按每步操作的复杂度分配（[LightOption.seconds]）：考场口径为
/// 「语音播报结束后 5 秒内完成操作」，远近光交替需拨杆两次、双闪组合需两步，
/// 因此这两类操作的限时相应放宽；组合操作逐步计时。
class Question {
  final String broadcast; // 语音播报文字
  final String voice; // assets/audio 下的文件名
  final List<LightOption> steps; // 正确操作序列（普通题 1 步，超车题 4 步）

  const Question(this.broadcast, this.voice, this.steps);

  /// 第 [index] 步操作的限时（秒）。
  int limitAt(int index) => steps[index].seconds;

  /// 正确答案文本（组合操作用箭头连接，用于错题回顾 / 答案展示）。
  String get answerText => steps.map((e) => e.label).join(' → ');
}

/// 额外使用的全局语音（开场 / 收场）。
const String kVoiceIntro = '下面将进行模拟夜间灯光的考试.mp3';
const String kVoiceClose = '请关闭所有灯.mp3';

class QuestionBank {
  const QuestionBank._();

  /// 固定第 1 题。
  static Question get fixedFirst =>
      const Question('请开启前照灯', '请开启前照灯.mp3', [LightOption.turnOnLow]);

  /// 「五选一」组（远近光交替）——通过急弯 / 坡路 / 拱桥 / 人行横道 /
  /// 没有交通信号灯控制的路口，模拟考试随机抽 1 道。
  static const List<Question> pool5 = [
    Question('夜间通过急弯', '夜间通过急弯.mp3', [LightOption.flashAlternate]),
    Question('夜间通过坡道', '夜间通过坡道.mp3', [LightOption.flashAlternate]),
    Question('夜间通过拱桥', '夜间通过拱桥.mp3', [LightOption.flashAlternate]),
    Question('夜间通过人行横道', '夜间通过人行横道.mp3', [LightOption.flashAlternate]),
    Question('夜间通过没有交通信号灯控制的路口', '夜间通过没有交通信号灯控制的路口.mp3', [
      LightOption.flashAlternate,
    ]),
  ];

  /// 近光灯组——跟车 / 会车，中段随机入卷。
  static const List<Question> pool2 = [
    Question('同方向近距离跟车行驶', '同方向近距离跟车行驶.mp3', [LightOption.lowBeam]),
    Question('夜间与机动车会车', '夜间与机动车会车.mp3', [LightOption.lowBeam]),
  ];

  /// 通过有交通信号灯控制的路口——近光灯（区别于无信号灯路口的远近光交替）。
  static Question get signalLight => const Question(
    '夜间通过有交通信号灯控制的路口',
    '夜间通过有交通信号灯控制的路口.mp3',
    [LightOption.lowBeam],
  );

  /// 超越前方车辆——组合操作：左转灯 → 远近光灯交替 → 右转灯 → 回近光灯。
  static Question get overtake => const Question('夜间超越前方车辆', '夜间超越前方车辆.mp3', [
    LightOption.leftTurn,
    LightOption.flashAlternate,
    LightOption.rightTurn,
    LightOption.lowBeam,
  ]);

  /// 远光灯题（无照明 / 照明不良，考场二选一）。
  static Question get fixedHigh => const Question(
    '夜间在没有路灯照明条件不良情况下行驶',
    '夜间在没有路灯照明条件不良情况下行驶.mp3',
    [LightOption.highBeam],
  );

  /// 固定最后 1 题（临时停车）。
  static Question get fixedStop =>
      const Question('路边临时停车', '路边临时停车.mp3', [LightOption.positionHazard]);

  /// 单项训练题库。
  static final List<Question> bank = [
    fixedFirst,
    ...pool2,
    signalLight,
    ...pool5,
    overtake,
    fixedHigh,
    fixedStop,
    const Question('夜间在窄路与非机动车会车', '夜间在窄路与非机动车会车.mp3', [LightOption.lowBeam]),
    const Question('夜间在有路灯的道路上行驶', '夜间在有路灯的道路上行驶.mp3', [LightOption.lowBeam]),
  ];

  /// 模拟考试抽题（对齐考场规则表：首尾固定，中段顺序随机，五选一抽 1）：
  /// 第 1 题固定前照灯；中段为 跟车 / 会车 / 有信号灯路口（近光）、
  /// 五选一交替 ×1、超越前方车辆（组合操作）、远光灯，共 6 道随机打乱；
  /// 最后 1 题固定临时停车，共 8 题。
  static List<Question> composeExam() {
    final a = List<Question>.of(pool5)..shuffle();
    final middle = <Question>[
      ...pool2,
      signalLight,
      a.first,
      overtake,
      fixedHigh,
    ]..shuffle();
    return <Question>[fixedFirst, ...middle, fixedStop];
  }
}
