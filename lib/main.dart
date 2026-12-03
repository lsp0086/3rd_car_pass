import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'pages/home_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // 本应用为横屏训练应用（内容区域更大、仪表盘展示更舒展）。
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    ),
  );
  runApp(const Car3App());
}

class Car3App extends StatelessWidget {
  const Car3App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '科目三灯光模拟训练',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0B1016),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFFFC24B),
          onPrimary: Color(0xFF241A00),
          secondary: Color(0xFF64B5F6),
          surface: Color(0xFF161D26),
          onSurface: Color(0xFFE6EBF1),
          error: Color(0xFFFF6B6B),
        ),
        dialogTheme: const DialogThemeData(
          backgroundColor: Color(0xFF141B24),
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(20)),
          ),
        ),
        splashFactory: InkSparkle.splashFactory,
      ),
      home: const HomePage(),
    );
  }
}
