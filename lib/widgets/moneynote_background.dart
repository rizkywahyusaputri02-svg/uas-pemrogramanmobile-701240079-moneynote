import 'package:material_ui/material_ui.dart';

class MoneyNoteBackground extends StatelessWidget {
  final Widget child;

  const MoneyNoteBackground({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(
          color: Color(0xFFF3F7FF),
        ),
        CustomPaint(
          painter: _MoneyNoteBackgroundPainter(),
        ),
        child,
      ],
    );
  }
}

class _MoneyNoteBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final blue = Paint()
      ..color = const Color(0xFF75B4FF).withValues(alpha: 0.48);

    final lightBlue = Paint()
      ..color = const Color(0xFFB9D9FF).withValues(alpha: 0.40);

    final paleBlue = Paint()
      ..color = const Color(0xFFD7E9FF).withValues(alpha: 0.55);

    // Lengkungan dekoratif kiri atas.
    final topLeft = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.34, 0)
      ..cubicTo(w * 0.27, h * 0.10, w * 0.20, h * 0.15, 0, h * 0.25)
      ..close();

    canvas.drawPath(topLeft, blue);

    final topLeftInner = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.27, 0)
      ..cubicTo(w * 0.21, h * 0.08, w * 0.15, h * 0.12, 0, h * 0.19)
      ..close();

    canvas.drawPath(topLeftInner, lightBlue);

    // Lengkungan kanan bawah.
    final bottomRight = Path()
      ..moveTo(w, h)
      ..lineTo(w * 0.70, h)
      ..cubicTo(w * 0.80, h * 0.92, w * 0.88, h * 0.92, w, h * 0.79)
      ..close();

    canvas.drawPath(bottomRight, blue);

    final bottomRightInner = Path()
      ..moveTo(w, h)
      ..lineTo(w * 0.78, h)
      ..cubicTo(w * 0.87, h * 0.96, w * 0.94, h * 0.91, w, h * 0.87)
      ..close();

    canvas.drawPath(bottomRightInner, lightBlue);

    // Lingkaran dekoratif.
    canvas.drawCircle(
      Offset(w * 0.17, h * 0.28),
      w * 0.025,
      paleBlue,
    );

    canvas.drawCircle(
      Offset(w * 0.88, h * 0.62),
      w * 0.018,
      paleBlue,
    );

    canvas.drawCircle(
      Offset(w * 0.73, h * 0.22),
      w * 0.013,
      lightBlue,
    );

    // Ilustrasi grafik keuangan kanan atas.
    final chartPaint = Paint()
      ..color = const Color(0xFF6BA9F4).withValues(alpha: 0.30)
      ..style = PaintingStyle.fill;

    final chartX = w * 0.84;
    final chartY = h * 0.13;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(chartX - 42, chartY + 38, 24, 38),
        const Radius.circular(7),
      ),
      chartPaint,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(chartX - 10, chartY + 20, 24, 56),
        const Radius.circular(7),
      ),
      chartPaint,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(chartX + 22, chartY, 24, 76),
        const Radius.circular(7),
      ),
      chartPaint,
    );

    final arrowPaint = Paint()
      ..color = const Color(0xFF5798EA).withValues(alpha: 0.40)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final arrow = Path()
      ..moveTo(chartX - 45, chartY + 15)
      ..quadraticBezierTo(
        chartX - 5,
        chartY + 4,
        chartX + 38,
        chartY - 28,
      )
      ..lineTo(chartX + 27, chartY - 27)
      ..moveTo(chartX + 38, chartY - 28)
      ..lineTo(chartX + 35, chartY - 14);

    canvas.drawPath(arrow, arrowPaint);

    // Ilustrasi struk di kiri bawah.
    final receiptX = w * 0.09;
    final receiptY = h * 0.68;

    canvas.save();
    canvas.translate(receiptX, receiptY);
    canvas.rotate(-0.17);

    final receiptPaint = Paint()
      ..color = const Color(0xFF6DAAF0).withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;

    final receipt = Path()
      ..moveTo(0, 0)
      ..lineTo(75, -8)
      ..lineTo(90, 105)
      ..lineTo(78, 112)
      ..lineTo(66, 105)
      ..lineTo(54, 113)
      ..lineTo(42, 106)
      ..lineTo(30, 114)
      ..lineTo(18, 107)
      ..lineTo(6, 114)
      ..close();

    canvas.drawPath(receipt, receiptPaint);

    final linePaint = Paint()
      ..color = const Color(0xFF6DAAF0).withValues(alpha: 0.28)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < 4; i++) {
      final y = 25.0 + i * 18;
      canvas.drawLine(
        Offset(17, y),
        Offset(60, y - 4),
        linePaint,
      );
    }

    canvas.restore();

    // Koin Rupiah diperkecil agar menjadi ornamen.
    final coinCenter = Offset(w * 0.20, h * 0.82);
    final coinRadius = w * 0.022;

    canvas.drawCircle(
      coinCenter,
      coinRadius,
      Paint()..color = const Color(0xFFFFD77D).withValues(alpha: 0.75),
    );

    canvas.drawCircle(
      coinCenter,
      coinRadius * 0.82,
      Paint()
        ..color = const Color(0xFFEBAE46).withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    final textPainter = TextPainter(
      text: TextSpan(
        text: 'Rp',
        style: TextStyle(
          color: const Color(0xFFAE7B31).withValues(alpha: 0.65),
          fontSize: w * 0.014,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    textPainter.paint(
      canvas,
      Offset(
        coinCenter.dx - textPainter.width / 2,
        coinCenter.dy - textPainter.height / 2,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
