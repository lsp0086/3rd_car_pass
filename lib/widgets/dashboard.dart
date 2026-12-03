import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/light_state.dart';

/// 仪表盘 / 灯光演示区域：以「车头正视」的方式展示当前灯光组合
/// （前照灯远近光、雾灯、示廓灯、双闪），左下角配速度表盘。
class Dashboard extends StatefulWidget {
  final LightState state;

  const Dashboard({super.key, required this.state});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard>
    with SingleTickerProviderStateMixin {
  static const _cycleMs = 1200; // 一轮远近交替：3 次闪远光 + 回落近光
  static const _flashRounds = 3; // 一次「远近光交替」操作共演 3 轮，播完即停

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: _cycleMs * _flashRounds),
  );

  LightState get state => widget.state;

  @override
  void initState() {
    super.initState();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant Dashboard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state != widget.state) _syncAnimation();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// 闪烁类灯光启动动画；静态灯光下停止 controller，避免无意义逐帧重绘。
  /// 远近光交替只播 [._flashRounds] 轮（单次前向播放，播完自动停在近光），
  /// 双闪 / 转向灯则持续闪烁（对应真实车灯直至复位）。
  void _syncAnimation() {
    final state = widget.state;
    if (_controller.isAnimating) _controller.stop();
    if (_controller.value != 0) _controller.value = 0;
    if (state.flashing) {
      // 一次操作 = 3 轮，播完动画停在近光状态。
      _controller.forward(from: 0);
    } else if (state.hazard || state.leftTurn || state.rightTurn) {
      _controller.repeat();
    }
  }

  bool _hazardOn(int elapsedMs) =>
      (elapsedMs ~/ 500) % 2 == 0; // 双闪 0.5s 亮 / 0.5s 灭

  // 转向灯与双闪同步频：0.5s 亮 / 0.5s 灭。
  bool _turnOn(int elapsedMs) => (elapsedMs ~/ 500) % 2 == 0;

  bool _flashHighOn(int elapsedMs) {
    // 一轮 = 3 次闪远光（250ms 亮 / 100ms 灭），末段回落近光停留 250ms。
    final k = elapsedMs % _cycleMs;
    return k < 950 && (k % 350) < 250;
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final elapsedMs =
              _controller.lastElapsedDuration?.inMilliseconds ?? 0;
          final highOn =
              state.high || (state.flashing && _flashHighOn(elapsedMs));
          final hazardOn = state.hazard && _hazardOn(elapsedMs);
          final leftOn = state.leftTurn && _turnOn(elapsedMs);
          final rightOn = state.rightTurn && _turnOn(elapsedMs);

          return ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: CustomPaint(
              painter: const _PanelPainter(),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _CarPainter(
                        positionOn: state.position,
                        lowOn: state.low,
                        highOn: highOn,
                        leftTurnOn: leftOn,
                        rightTurnOn: rightOn,
                        fogOn: state.fog,
                        hazardOn: hazardOn,
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.bottomLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 14, bottom: 10),
                      child: SizedBox(
                        width: 96,
                        height: 96,
                        child: CustomPaint(painter: const _DialPainter()),
                      ),
                    ),
                  ),
                  const Align(
                    alignment: Alignment.topRight,
                    child: Padding(
                      padding: EdgeInsets.only(right: 14, top: 8),
                      child: Text(
                        '灯光演示',
                        style: TextStyle(
                          color: Color(0x44FFFFFF),
                          fontSize: 11,
                          letterSpacing: 2,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// 仪表盘底框。
class _PanelPainter extends CustomPainter {
  const _PanelPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(18),
    );
    canvas.drawRRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF18202A), Color(0xFF0F151C)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawRRect(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0x1FFFFFFF),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 车头正视灯光可视化：车身 + 前照灯 + 雾灯 + 示廓灯 + 双闪灯带 + 光束。
class _CarPainter extends CustomPainter {
  final bool positionOn;
  final bool lowOn;
  final bool highOn;
  final bool leftTurnOn;
  final bool rightTurnOn;
  final bool fogOn;
  final bool hazardOn;

  const _CarPainter({
    required this.positionOn,
    required this.lowOn,
    required this.highOn,
    required this.leftTurnOn,
    required this.rightTurnOn,
    required this.fogOn,
    required this.hazardOn,
  });

  static const _bodyTop = Color(0xFF2C3742);
  static const _bodyBottom = Color(0xFF151C24);
  static const _bodyLine = Color(0xFF3A4652);
  static const _lampOff = Color(0xFF28313B);
  static const _warm = Color(0xFFFFF6D8);
  static const _cold = Color(0xE8F4FFFF);
  static const _hazardColor = Color(0xFFFF5252);
  static const _fogColor = Color(0xFFFFD54F);
  static const _positionColor = Color(0xFFFF8A3D);
  static const _turnColor = Color(0xFFFFB300); // 转向灯（琥珀色）
  static const _turnCluster = Color(0xFF3DDC84); // 仪表盘绿色转向指示灯

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h * 0.56;
    final carW = math.min(w * 0.40, 210.0);
    final carH = math.min(h * 0.72, 250.0);
    final left = cx - carW / 2;
    final top = cy - carH / 2;
    final lampDX = carW * 0.40;
    final lampY = cy - carH * 0.26;

    // 地面阴影
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, cy + carH / 2 + 6),
        width: carW * 0.95,
        height: 16,
      ),
      Paint()..color = const Color(0x33000000),
    );

    // ---- 光束（向上射出）----
    if (fogOn) {
      _beam(
        canvas,
        cx - lampDX - carW * 0.10,
        cy - carH * 0.40,
        carW * 0.12,
        h * 0.10,
        _fogColor,
        0.55,
      );
      _beam(
        canvas,
        cx + lampDX + carW * 0.10,
        cy - carH * 0.40,
        carW * 0.12,
        h * 0.10,
        _fogColor,
        0.55,
      );
    }
    if (lowOn) {
      _beam(canvas, cx - lampDX, lampY, carW * 0.17, h * 0.17, _warm, 0.60);
      _beam(canvas, cx + lampDX, lampY, carW * 0.17, h * 0.17, _warm, 0.60);
    }
    if (highOn) {
      _beam(canvas, cx - lampDX, lampY, carW * 0.10, h * 0.42, _cold, 0.42);
      _beam(canvas, cx + lampDX, lampY, carW * 0.10, h * 0.42, _cold, 0.42);
    }

    // ---- 车身 ----
    final body = RRect.fromRectAndRadius(
      Rect.fromLTRB(left, top, left + carW, top + carH),
      const Radius.circular(22),
    );
    canvas.drawRRect(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_bodyTop, _bodyBottom],
        ).createShader(body.outerRect),
    );
    canvas.drawRRect(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = _bodyLine,
    );

    // 车顶
    final roof = RRect.fromRectAndRadius(
      Rect.fromLTRB(cx - carW * 0.31, top, cx + carW * 0.31, top + carH * 0.50),
      const Radius.circular(16),
    );
    canvas.drawRRect(roof, Paint()..color = const Color(0xFF1F262F));
    canvas.drawRRect(
      roof,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = _bodyLine,
    );

    // 挡风玻璃
    final glass = Path()
      ..moveTo(cx - carW * 0.26, top + carH * 0.045)
      ..lineTo(cx + carW * 0.26, top + carH * 0.045)
      ..lineTo(cx + carW * 0.30, top + carH * 0.44)
      ..lineTo(cx - carW * 0.30, top + carH * 0.44)
      ..close();
    canvas.drawPath(
      glass,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0D141B), Color(0xFF1A242F)],
        ).createShader(glass.getBounds()),
    );
    canvas.drawPath(
      glass,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = _bodyLine,
    );

    // 车顶危险报警灯带（双闪）
    if (hazardOn) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(cx, top + carH * 0.028),
            width: carW * 0.34,
            height: carH * 0.042,
          ),
          const Radius.circular(4),
        ),
        Paint()..color = _hazardColor,
      );
    }

    // 进气格栅 + 车牌
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, cy - carH * 0.13),
          width: carW * 0.42,
          height: carH * 0.075,
        ),
        const Radius.circular(5),
      ),
      Paint()..color = const Color(0xFF0E1419),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, cy - carH * 0.255),
          width: carW * 0.18,
          height: carH * 0.05,
        ),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFFE8EDF2),
    );

    // ---- 前照灯 ----
    final lampRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset.zero,
        width: carW * 0.19,
        height: carH * 0.10,
      ),
      const Radius.circular(6),
    );
    void drawLamp(double dx) {
      final rect = lampRect.shift(Offset(cx + dx, lampY));
      if (lowOn || highOn) {
        canvas.drawRRect(
          rect,
          Paint()
            ..color = const Color(0x66FFFFFF)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
        );
        canvas.drawRRect(
          rect,
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0xFFFFFDE7), Color(0xFFFFE082)],
            ).createShader(rect.outerRect),
        );
        if (highOn) {
          canvas.drawCircle(
            Offset(cx + dx, lampY),
            carH * 0.045,
            Paint()
              ..color = const Color(0xCCFFFFFF)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
          );
        }
      } else {
        canvas.drawRRect(rect, Paint()..color = _lampOff);
        canvas.drawRRect(
          rect,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = _bodyLine,
        );
      }
    }

    drawLamp(-lampDX);
    drawLamp(lampDX);

    // ---- 雾灯 ----
    void drawFog(double dx) {
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx + dx, cy - carH * 0.385),
          width: carW * 0.07,
          height: carH * 0.05,
        ),
        const Radius.circular(4),
      );
      canvas.drawRRect(rect, Paint()..color = fogOn ? _fogColor : _lampOff);
      if (fogOn) {
        canvas.drawCircle(
          Offset(cx + dx, cy - carH * 0.385),
          carW * 0.045,
          Paint()
            ..color = const Color(0x66FFD54F)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
        );
      }
    }

    drawFog(-carW * 0.30);
    drawFog(carW * 0.30);

    // ---- 示廓灯（车身两侧细灯带）----
    if (positionOn) {
      for (final dx in [-carW / 2 - 1.5, carW / 2 - 1.5]) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(cx + dx - 3, cy - carH * 0.30, 6, carH * 0.62),
            const Radius.circular(3),
          ),
          Paint()..color = _positionColor,
        );
      }
    }

    // ---- 转向灯（车头前角琥珀色闪灯 + 风挡上的绿色仪表箭头）----
    if (leftTurnOn) {
      _drawTurnSignal(
        canvas,
        sideX: cx - carW / 2 + carW * 0.05,
        lampY: lampY,
        clusterCenter: Offset(cx - carW * 0.16, top + carH * 0.235),
        arrowW: carW * 0.075,
        carW: carW,
        carH: carH,
        left: true,
      );
    }
    if (rightTurnOn) {
      _drawTurnSignal(
        canvas,
        sideX: cx + carW / 2 - carW * 0.05,
        lampY: lampY,
        clusterCenter: Offset(cx + carW * 0.16, top + carH * 0.235),
        arrowW: carW * 0.075,
        carW: carW,
        carH: carH,
        left: false,
      );
    }
  }

  /// 单侧转向灯：前角琥珀色灯珠（带辉光）+ 风挡上的绿色箭头指示灯。
  void _drawTurnSignal(
    Canvas canvas, {
    required double sideX,
    required double lampY,
    required Offset clusterCenter,
    required double arrowW,
    required double carW,
    required double carH,
    required bool left,
  }) {
    // 前角琥珀色灯珠
    final lampRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(sideX, lampY - carH * 0.015),
        width: carW * 0.10,
        height: carH * 0.055,
      ),
      const Radius.circular(5),
    );
    canvas.drawRRect(
      lampRect,
      Paint()
        ..color = const Color(0x66FFB300)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawRRect(lampRect, Paint()..color = _turnColor);

    // 风挡上的绿色箭头（三角形 + 尾部横杆），对应仪表盘转向指示灯
    final arrowColor = _turnCluster;
    final dir = left ? -1.0 : 1.0;
    final tip = clusterCenter + Offset(dir * arrowW / 2, 0);
    final tail = clusterCenter - Offset(dir * arrowW / 2, 0);
    final arrow = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(tail.dx, tail.dy - arrowW * 0.45)
      ..lineTo(tail.dx, tail.dy + arrowW * 0.45)
      ..close();
    canvas.drawPath(
      arrow,
      Paint()
        ..color = const Color(0x553DDC84)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    canvas.drawPath(arrow, Paint()..color = arrowColor);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: clusterCenter - Offset(dir * arrowW * 0.62, 0),
          width: arrowW * 0.30,
          height: arrowW * 0.55,
        ),
        Radius.circular(arrowW * 0.06),
      ),
      Paint()..color = arrowColor,
    );
  }

  // 从 (x, top) 向上射出的梯形光束
  void _beam(
    Canvas canvas,
    double x,
    double top,
    double wBottom,
    double height,
    Color color,
    double alpha,
  ) {
    final path = Path()
      ..moveTo(x - wBottom / 2, top)
      ..lineTo(x + wBottom / 2, top)
      ..lineTo(x + wBottom * 1.5, top - height)
      ..lineTo(x - wBottom * 1.5, top - height)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader =
            LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [
                color.withValues(alpha: alpha),
                color.withValues(alpha: 0.02),
              ],
            ).createShader(
              Rect.fromLTRB(
                x - wBottom * 1.6,
                top - height,
                x + wBottom * 1.6,
                top,
              ),
            ),
    );
  }

  @override
  bool shouldRepaint(covariant _CarPainter old) =>
      old.positionOn != positionOn ||
      old.lowOn != lowOn ||
      old.highOn != highOn ||
      old.leftTurnOn != leftTurnOn ||
      old.rightTurnOn != rightTurnOn ||
      old.fogOn != fogOn ||
      old.hazardOn != hazardOn;
}

/// 速度表盘（静态车辆，指针归零）。
class _DialPainter extends CustomPainter {
  const _DialPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2 + 5);
    final r = math.min(size.width, size.height) / 2 - 3;

    canvas.drawCircle(c, r, Paint()..color = const Color(0xFF0D1218));
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0x33FFFFFF),
    );

    // 240° 量程刻度
    const start = math.pi * 0.75;
    const sweep = math.pi * 1.5;
    for (int i = 0; i <= 8; i++) {
      final t = i / 8;
      final a = start + sweep * t;
      final major = i % 2 == 0;
      final dir = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(
        c + dir * (r - 2),
        c + dir * (r - (major ? 10 : 7)),
        Paint()
          ..strokeWidth = major ? 2 : 1
          ..color = major ? const Color(0xCCFFFFFF) : const Color(0x55FFFFFF),
      );
    }

    // 指针（0 位）
    final dir = Offset(math.cos(start), math.sin(start));
    canvas.drawLine(
      c,
      c + dir * (r - 13),
      Paint()
        ..strokeWidth = 2.5
        ..color = const Color(0xFFFF5252),
    );
    canvas.drawCircle(c, 4.5, Paint()..color = const Color(0xFFE8EDF2));

    centeredText(
      canvas,
      c + Offset(0, r * 0.45),
      '0',
      12,
      const Color(0xFFE8EDF2),
    );
    centeredText(
      canvas,
      c + Offset(0, r * 0.66),
      'km/h',
      7.5,
      const Color(0x88FFFFFF),
    );
    centeredText(
      canvas,
      c - Offset(0, r * 0.32),
      '灯光考试',
      7.5,
      const Color(0x55FFFFFF),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

void centeredText(
  Canvas canvas,
  Offset center,
  String text,
  double fontSize,
  Color color,
) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        color: color,
        fontSize: fontSize,
        fontWeight: FontWeight.w600,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
}
