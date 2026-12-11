import 'dart:math' as math;
import 'package:flutter/material.dart';

class CityView extends StatefulWidget {
  const CityView({super.key});
  @override
  State<CityView> createState() => _CityViewState();
}

class _CityViewState extends State<CityView> with SingleTickerProviderStateMixin {
  late final AnimationController controller;
  @override
  void initState() {
    super.initState();
    controller = AnimationController(vsync: this, duration: const Duration(seconds: 8))..repeat();
  }
  @override
  void dispose() { controller.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Container(
    height: 220,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(22),
      gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF1C2940), Color(0xFF101827), Color(0xFF101D27)]),
      border: Border.all(color: Colors.white.withValues(alpha: .07)),
    ),
    clipBehavior: Clip.antiAlias,
    child: Stack(children: [
      Positioned.fill(child: CustomPaint(painter: _GridPainter())),
      const Positioned(left: 16, top: 15, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('ЦИФРОВОЙ МЕГАПОЛИС', style: TextStyle(fontSize: 9, letterSpacing: 1.8, color: Color(0xFF72D6C1), fontWeight: FontWeight.bold)),
        SizedBox(height: 4),
        Text('Город работает', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
      ])),
      Positioned.fill(child: AnimatedBuilder(animation: controller, builder: (_, __) => CustomPaint(painter: _CityPainter(controller.value)))),
      const Positioned(right: 14, bottom: 12, child: Row(children: [
        Icon(Icons.circle, size: 7, color: Color(0xFF72D6C1)),
        SizedBox(width: 5),
        Text('СИСТЕМА ГОТОВА', style: TextStyle(fontSize: 8, letterSpacing: 1, color: Colors.white60)),
      ])),
    ]),
  );
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = Colors.white.withValues(alpha: .035)..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 24) { canvas.drawLine(Offset(x, 0), Offset(x, size.height), p); }
    for (double y = 0; y < size.height; y += 24) { canvas.drawLine(Offset(0, y), Offset(size.width, y), p); }
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CityPainter extends CustomPainter {
  final double t;
  _CityPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final baseY = size.height * .76;
    final buildings = [
      (size.width*.12, baseY-56, 32.0, 56.0, const Color(0xFF304B68)),
      (size.width*.29, baseY-83, 39.0, 83.0, const Color(0xFF263D59)),
      (size.width*.49, baseY-65, 36.0, 65.0, const Color(0xFF31536A)),
      (size.width*.68, baseY-96, 42.0, 96.0, const Color(0xFF2D4564)),
      (size.width*.84, baseY-48, 34.0, 48.0, const Color(0xFF35566A)),
    ];
    final ground = Paint()..color = const Color(0xFF1C3445);
    final path = Path()
      ..moveTo(size.width*.05, baseY+5)..lineTo(size.width*.5, baseY-12)
      ..lineTo(size.width*.95, baseY+5)..lineTo(size.width*.5, baseY+31)..close();
    canvas.drawPath(path, ground);
    for (final b in buildings) {
      final rect = Rect.fromLTWH(b.$1, b.$2, b.$3, b.$4);
      final paint = Paint()..color = b.$5;
      canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(3)), paint);
      final side = Path()..moveTo(rect.right, rect.top+5)..lineTo(rect.right+10, rect.top-2)..lineTo(rect.right+10, rect.bottom-4)..lineTo(rect.right, rect.bottom)..close();
      canvas.drawPath(side, Paint()..color = b.$5.withValues(alpha: .55));
      for (double y = rect.top+10; y < rect.bottom-5; y += 13) {
        for (double x = rect.left+7; x < rect.right-3; x += 11) {
          final glow = Paint()..color = const Color(0xFF72D6C1).withValues(alpha: .45 + .35*math.sin(t*math.pi*2+x+y).abs());
          canvas.drawRect(Rect.fromLTWH(x, y, 4, 5), glow);
        }
      }
    }
    final road = Paint()..color = const Color(0xFF243E50)..strokeWidth = 2;
    canvas.drawLine(Offset(size.width*.5, baseY+8), Offset(size.width*.5, baseY+28), road);
    for (int i=0; i<3; i++) {
      final x = size.width*(.18 + i*.3);
      final y = baseY-10 + math.sin(t*math.pi*2+i)*3;
      final robot = Paint()..color = i==1 ? const Color(0xFFFFC078) : const Color(0xFF72D6C1);
      canvas.drawCircle(Offset(x,y), 5, robot);
      canvas.drawCircle(Offset(x,y), 9, Paint()..color = robot.color.withValues(alpha: .12));
    }
  }
  @override
  bool shouldRepaint(covariant _CityPainter oldDelegate) => oldDelegate.t != t;
}
