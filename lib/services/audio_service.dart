import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

/// 考场语音播报服务（播放 assets/audio 下的真实考试语音）。
class AudioService {
  AudioService._() {
    _player = AudioPlayer();
    // 每段播报结束即释放，快速连点抽题时不会新旧语音重叠、抖动。
    _player.setReleaseMode(ReleaseMode.stop);
  }
  static final AudioService instance = AudioService._();

  late final AudioPlayer _player;

  /// 播放完成回调流（用于模拟考试中在语音播报结束后推进流程）。
  Stream<void> get onComplete => _player.onPlayerComplete;

  Future<void> play(String fileName) async {
    try {
      // 先结束上一段：连点「随机抽题」时避免两段语音同时播放导致卡顿/混音。
      await _player.stop();
      await _player.play(AssetSource('audio/$fileName'));
    } catch (_) {
      // 资源缺失或解码失败时静默降级，不影响答题流程。
    }
  }

  Future<void> stop() async {
    try {
      await _player.stop();
    } catch (_) {}
  }

  void dispose() {
    _player.dispose();
  }
}
