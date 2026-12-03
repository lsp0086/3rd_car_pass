import '../models/light_state.dart';

/// 一道灯光考题：语音播报文字 + 对应考场语音文件 + 正确操作。
class Question {
  final String broadcast; // 语音播报文字
  final String voice; // assets/audio 下的文件名
  final LightOption answer; // 正确灯光操作

  const Question(this.broadcast, this.voice, this.answer);
}

/// 额外使用的全局语音（开场 / 收场）。
const String kVoiceIntro = '下面将进行模拟夜间灯光的考试.mp3';
const String kVoiceClose = '请关闭所有灯.mp3';

class QuestionBank {
  const QuestionBank._();

  /// 固定第 1 题。
  static Question get fixedFirst =>
      const Question('请开启前照灯', '请开启前照灯.mp3', LightOption.turnOnLow);

  /// 「5 选 1」组（远近光交替）——模拟考试随机抽 3 道。
  static const List<Question> pool5 = [
    Question('夜间通过急弯', '夜间通过急弯.mp3', LightOption.flashAlternate),
    Question('夜间通过坡道', '夜间通过坡道.mp3', LightOption.flashAlternate),
    Question('夜间通过人行横道', '夜间通过人行横道.mp3', LightOption.flashAlternate),
    Question(
      '夜间通过没有交通信号灯控制的路口',
      '夜间通过没有交通信号灯控制的路口.mp3',
      LightOption.flashAlternate,
    ),
    Question('夜间超越前方车辆', '夜间超越前方车辆.mp3', LightOption.flashAlternate),
  ];

  /// 「2 选 1」组（近光灯）——模拟考试随机抽 2 道。
  static const List<Question> pool2 = [
    Question('同方向近距离跟车行驶', '同方向近距离跟车行驶.mp3', LightOption.lowBeam),
    Question('夜间与机动车会车', '夜间与机动车会车.mp3', LightOption.lowBeam),
  ];

  /// 固定倒数第 2 题（远光灯）。
  static Question get fixedHigh => const Question(
    '夜间在没有路灯照明条件不良情况下行驶',
    '夜间在没有路灯照明条件不良情况下行驶.mp3',
    LightOption.highBeam,
  );

  /// 固定最后 1 题（临时停车）。
  static Question get fixedStop =>
      const Question('路边临时停车', '路边临时停车.mp3', LightOption.positionHazard);

  /// 单项训练题库（规则表 10 题 + 真实考场扩展语音）。
  static final List<Question> bank = [
    fixedFirst,
    ...pool2,
    ...pool5,
    fixedHigh,
    fixedStop,
    const Question('夜间通过拱桥', '夜间通过拱桥.mp3', LightOption.flashAlternate),
    const Question(
      '夜间通过有交通信号灯控制的路口',
      '夜间通过有交通信号灯控制的路口.mp3',
      LightOption.lowBeam,
    ),
    const Question('夜间在窄路与非机动车会车', '夜间在窄路与非机动车会车.mp3', LightOption.lowBeam),
    const Question('夜间在有路灯的道路上行驶', '夜间在有路灯的道路上行驶.mp3', LightOption.lowBeam),
  ];

  /// 模拟考试合规抽题：
  /// 第 1 题固定；「5 选 1」组随机抽 3、「2 选 1」组随机抽 2（均不重复）；
  /// 中段 5 题随机打乱顺序；后 2 题固定（远光灯、临时停车），共 8 题。
  static List<Question> composeExam() {
    final a = List<Question>.of(pool5)..shuffle();
    final b = List<Question>.of(pool2)..shuffle();
    final middle = <Question>[...a.take(3), ...b.take(2)]..shuffle();
    return <Question>[fixedFirst, ...middle, fixedHigh, fixedStop];
  }
}
