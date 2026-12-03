import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:car3_pass/widgets/question_text.dart';

Widget _wrap(double width, String text) {
  return MaterialApp(
    home: Scaffold(
      body: Center(
        child: SizedBox(width: width, child: QuestionText(text: text)),
      ),
    ),
  );
}

double _fontSizeOf(WidgetTester tester) =>
    tester.widget<Text>(find.byType(Text)).style?.fontSize ?? 0;

void main() {
  testWidgets('窄宽度下长题自动缩小字号且不溢出', (tester) async {
    await tester.pumpWidget(
      _wrap(120, '夜间在没有路灯照明条件不良情况下行驶'),
    );
    expect(tester.takeException(), isNull);
    expect(_fontSizeOf(tester), lessThan(23));
  });

  testWidgets('宽度充裕时短题保持最大字号 23', (tester) async {
    await tester.pumpWidget(_wrap(400, '请开启前照灯'));
    expect(tester.takeException(), isNull);
    expect(_fontSizeOf(tester), 23);
  });
}