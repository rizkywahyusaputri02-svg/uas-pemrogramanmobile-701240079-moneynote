import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class MoneyNoteLogo extends StatelessWidget {
  final double size;

  const MoneyNoteLogo({
    super.key,
    this.size = 170,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * 545 / 680, // rasio area gambar 680 x 545
      child: CustomPaint(
        painter: _MoneyNoteWalletPainter(),
      ),
    );
  }
}

class _MoneyNoteWalletPainter extends CustomPainter {
  static const double _deg = math.pi / 180;

  Paint _fill(Color color, [double alpha = 1]) =>
      Paint()..color = color.withValues(alpha: alpha);

  Paint _line(Color color, double width, [double alpha = 1]) => Paint()
    ..color = color.withValues(alpha: alpha)
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round;

  // Menjalankan [draw] dengan kanvas diputar [degree] derajat di titik (cx, cy).
  void _rotated(
    Canvas canvas,
    double cx,
    double cy,
    double degree,
    VoidCallback draw,
  ) {
    canvas.save();
    canvas.translate(cx, cy);
    canvas.rotate(degree * _deg);
    canvas.translate(-cx, -cy);
    draw();
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();

    // Samakan dengan area gambar rancangan (680 x 545).
    canvas.scale(size.width / 680, size.height / 545);
    canvas.translate(-174, -99);
    canvas.scale(0.95);

    _drawBackground(canvas);
    _drawWalletInside(canvas);
    _drawBanknotes(canvas);
    _drawWalletFront(canvas);
    _drawDecorations(canvas);

    canvas.restore();
  }

  // Dua lingkaran biru muda di belakang.
  void _drawBackground(Canvas canvas) {
    canvas.drawCircle(
      const Offset(531, 389),
      269,
      _fill(const Color(0xFFE4EEFF)),
    );
    canvas.drawCircle(
      const Offset(531, 389),
      214,
      _fill(const Color(0xFFDAE8FF)),
    );
  }

  // Bayangan di lantai dan bagian dalam dompet (mulut dompet).
  void _drawWalletInside(Canvas canvas) {
    _rotated(canvas, 540, 400, 8, () {
      canvas.drawOval(
        Rect.fromCenter(
          center: const Offset(540, 540),
          width: 352,
          height: 32,
        ),
        _fill(const Color(0xFFB7CFF5), 0.8),
      );

      canvas.drawRRect(
        RRect.fromLTRBR(386, 262, 698, 332, const Radius.circular(30)),
        _fill(const Color(0xFF163F9E)),
      );

      canvas.drawRRect(
        RRect.fromLTRBR(396, 268, 688, 298, const Radius.circular(15)),
        _fill(const Color(0xFF1B4FC4)),
      );
    });
  }

  // Dua lembar uang kertas yang menyembul dari dompet.
  void _drawBanknotes(Canvas canvas) {
    // Lembar belakang (lebih pucat).
    canvas.save();
    canvas.translate(540, 240);
    canvas.rotate(-13 * _deg);
    _drawBanknoteBase(
      canvas,
      const Color(0xFFBFE9C9),
      const Color(0xFF3E9E68),
    );
    canvas.restore();

    // Lembar depan.
    canvas.save();
    canvas.translate(588, 250);
    canvas.rotate(3 * _deg);
    _drawBanknoteBase(
      canvas,
      const Color(0xFF82D6A4),
      const Color(0xFF2E9B65),
    );
    _drawBanknoteDetails(canvas);
    canvas.restore();
  }

  void _drawBanknoteBase(Canvas canvas, Color fill, Color border) {
    final outer =
        RRect.fromLTRBR(-100, -56, 100, 56, const Radius.circular(10));

    canvas.drawRRect(outer, _fill(fill));
    canvas.drawRRect(outer, _line(border, 4));

    canvas.drawRRect(
      RRect.fromLTRBR(-90, -46, 90, 46, const Radius.circular(6)),
      _line(border, 2, 0.6),
    );
  }

  void _drawBanknoteDetails(Canvas canvas) {
    const green = Color(0xFF2E9B65);

    // Lingkaran "Rp" berlapis dua.
    canvas.drawCircle(
      const Offset(-48, 0),
      33,
      _fill(const Color(0xFFA3E3BC)),
    );
    canvas.drawCircle(const Offset(-48, 0), 33, _line(green, 3));

    canvas.drawCircle(
      const Offset(-48, 0),
      25,
      _fill(const Color(0xFFC6F0D6), 0.9),
    );
    canvas.drawCircle(const Offset(-48, 0), 25, _line(green, 2));

    final rp = TextPainter(
      text: const TextSpan(
        text: 'Rp',
        style: TextStyle(
          color: Color(0xFF1F6B47),
          fontSize: 30,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final baseline = rp.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    rp.paint(canvas, Offset(-48 - rp.width / 2, 11 - baseline));

    // Garis bergelombang di atas.
    final wave = Path()
      ..moveTo(-4, -24)
      ..quadraticBezierTo(6, -34, 16, -24)
      ..quadraticBezierTo(26, -14, 36, -24)
      ..quadraticBezierTo(46, -34, 56, -24)
      ..quadraticBezierTo(66, -14, 76, -24);
    canvas.drawPath(wave, _line(green, 5, 0.55));

    // Dua garis hiasan dan lingkaran kecil.
    final lines = _line(green, 6, 0.5);
    canvas.drawLine(const Offset(-2, 0), const Offset(50, 0), lines);
    canvas.drawLine(const Offset(-2, 22), const Offset(76, 22), lines);
    canvas.drawCircle(const Offset(72, 0), 7, _line(green, 3, 0.55));
  }

  // Badan dompet, tab, kancing, dan kucing (semuanya ikut miring 8 derajat).
  void _drawWalletFront(Canvas canvas) {
    _rotated(canvas, 540, 400, 8, () {
      final panel =
          RRect.fromLTRBR(380, 285, 700, 523, const Radius.circular(42));

      // Badan utama.
      canvas.drawRRect(panel, _fill(const Color(0xFF3277EE)));

      // Bayangan dan kilau di dalam badan, dipotong mengikuti bentuk badan.
      canvas.save();
      canvas.clipRRect(panel);
      canvas.drawRect(
        const Rect.fromLTRB(380, 455, 700, 525),
        _fill(const Color(0xFF2A66DA)),
      );
      canvas.drawRect(
        const Rect.fromLTRB(380, 285, 408, 523),
        _fill(const Color(0xFF5C97F6), 0.7),
      );
      canvas.drawRect(
        const Rect.fromLTRB(668, 285, 700, 523),
        _fill(const Color(0xFF2A66DA), 0.6),
      );
      canvas.restore();

      // Kilau di bibir dompet.
      canvas.drawRRect(
        RRect.fromLTRBR(392, 290, 688, 304, const Radius.circular(7)),
        _fill(const Color(0xFF85B6FC)),
      );

      // Jahitan putus-putus.
      _drawDashedRRect(
        canvas,
        RRect.fromLTRBR(400, 318, 680, 506, const Radius.circular(32)),
        Paint()
          ..color = const Color(0xFFA9CBFF).withValues(alpha: 0.65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
        10,
        9,
      );

      // Tab kanan (bayangan, badan, kilau).
      canvas.drawRRect(
        RRect.fromLTRBR(545, 364, 722, 464, const Radius.circular(28)),
        _fill(const Color(0xFF12388F), 0.45),
      );
      canvas.drawRRect(
        RRect.fromLTRBR(545, 358, 722, 458, const Radius.circular(28)),
        _fill(const Color(0xFF1B4FC4)),
      );
      canvas.drawRRect(
        RRect.fromLTRBR(566, 364, 702, 373, const Radius.circular(4.5)),
        _fill(const Color(0xFF4577E6), 0.8),
      );

      // Kancing putih.
      canvas.drawCircle(
        const Offset(597, 414),
        24,
        _fill(const Color(0xFF12388F), 0.5),
      );
      canvas.drawCircle(
        const Offset(597, 408),
        24,
        _fill(const Color(0xFFF4F8FF)),
      );
      canvas.drawCircle(
        const Offset(597, 408),
        15,
        _line(const Color(0xFFD3E1FA), 3),
      );
      canvas.drawCircle(
        const Offset(589, 400),
        5,
        _fill(Colors.white),
      );

      // Emblem kucing (bayangan, bingkai emas, dasar krem).
      canvas.drawCircle(
        const Offset(468, 426),
        66,
        _fill(const Color(0xFF12388F), 0.3),
      );
      canvas.drawCircle(
        const Offset(468, 418),
        66,
        _fill(const Color(0xFFFFD98F)),
      );
      canvas.drawCircle(
        const Offset(468, 418),
        59,
        _fill(const Color(0xFFFFF6E3)),
      );

      canvas.save();
      canvas.translate(468, 430);
      canvas.scale(2.1);
      _drawCat(canvas);
      canvas.restore();
    });
  }

  // Wajah kucing, titik pusatnya (0, 0).
  void _drawCat(Canvas canvas) {
    final orange = _fill(const Color(0xFFFFA43A));
    final pink = _fill(const Color(0xFFFFB3B8));

    // Telinga.
    final leftEar = Path()
      ..moveTo(-20, -6)
      ..quadraticBezierTo(-21, -22, -17, -27)
      ..quadraticBezierTo(-15, -28, -12, -26)
      ..lineTo(-3, -17)
      ..close();

    final rightEar = Path()
      ..moveTo(20, -6)
      ..quadraticBezierTo(21, -22, 17, -27)
      ..quadraticBezierTo(15, -28, 12, -26)
      ..lineTo(3, -17)
      ..close();

    canvas.drawPath(leftEar, orange);
    canvas.drawPath(rightEar, orange);

    // Bagian dalam telinga.
    final leftInner = Path()
      ..moveTo(-16, -10)
      ..quadraticBezierTo(-16, -20, -15, -23)
      ..lineTo(-8, -17)
      ..close();

    final rightInner = Path()
      ..moveTo(16, -10)
      ..quadraticBezierTo(16, -20, 15, -23)
      ..lineTo(8, -17)
      ..close();

    canvas.drawPath(leftInner, pink);
    canvas.drawPath(rightInner, pink);

    // Kepala.
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 44, height: 38),
      orange,
    );

    // Garis belang di pipi.
    final cheekStripe = _line(const Color(0xFFE8821C), 1.8);
    canvas.drawLine(const Offset(-21, 3), const Offset(-16, 2.5), cheekStripe);
    canvas.drawLine(
        const Offset(-20.5, 7), const Offset(-16, 6), cheekStripe);
    canvas.drawLine(const Offset(21, 3), const Offset(16, 2.5), cheekStripe);
    canvas.drawLine(const Offset(20.5, 7), const Offset(16, 6), cheekStripe);

    // Garis belang di dahi.
    final stripe = _line(const Color(0xFFE8821C), 2);
    canvas.drawLine(const Offset(0, -18), const Offset(0, -12), stripe);
    canvas.drawLine(const Offset(-6, -17), const Offset(-4.5, -12), stripe);
    canvas.drawLine(const Offset(6, -17), const Offset(4.5, -12), stripe);

    // Moncong.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 7), width: 18, height: 13),
      _fill(const Color(0xFFFFF1DC)),
    );

    // Mata.
    final eye = _fill(const Color(0xFF3B2A22));
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(-8.5, -1), width: 7.2, height: 8.4),
      eye,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(8.5, -1), width: 7.2, height: 8.4),
      eye,
    );

    // Kilau mata.
    final shine = _fill(Colors.white);
    canvas.drawCircle(const Offset(-7.3, -2.6), 1.4, shine);
    canvas.drawCircle(const Offset(9.7, -2.6), 1.4, shine);
    canvas.drawCircle(const Offset(-9.6, 0.6), 0.7, shine);
    canvas.drawCircle(const Offset(7.4, 0.6), 0.7, shine);

    // Pipi merah muda.
    final blush = _fill(const Color(0xFFFF9AA2), 0.55);
    canvas.drawCircle(const Offset(-14, 6), 3.5, blush);
    canvas.drawCircle(const Offset(14, 6), 3.5, blush);

    // Hidung.
    final nose = Path()
      ..moveTo(-2.5, 3.5)
      ..lineTo(2.5, 3.5)
      ..lineTo(0, 6.5)
      ..close();
    canvas.drawPath(nose, _fill(const Color(0xFFE86A7A)));

    // Mulut.
    final mouth = Path()
      ..moveTo(0, 6.5)
      ..lineTo(0, 8.5)
      ..moveTo(0, 8.5)
      ..quadraticBezierTo(-3, 11.5, -6, 8.5)
      ..moveTo(0, 8.5)
      ..quadraticBezierTo(3, 11.5, 6, 8.5);
    canvas.drawPath(mouth, _line(const Color(0xFF5A3B2E), 1.3));

    // Kumis.
    final whisker = _line(const Color(0xFFB97A45), 0.9);
    canvas.drawLine(const Offset(-12, 5), const Offset(-23, 3), whisker);
    canvas.drawLine(const Offset(-12, 8), const Offset(-23, 10), whisker);
    canvas.drawLine(const Offset(12, 5), const Offset(23, 3), whisker);
    canvas.drawLine(const Offset(12, 8), const Offset(23, 10), whisker);
  }

  // Garis biru, bintang kuning, dan titik hiasan.
  void _drawDecorations(Canvas canvas) {
    final spark = _line(const Color(0xFF4F8EF0), 20);
    canvas.drawLine(const Offset(705, 137), const Offset(709, 176), spark);
    canvas.drawLine(const Offset(741, 203), const Offset(776, 170), spark);
    canvas.drawLine(const Offset(768, 244), const Offset(808, 240), spark);

    final gold = _fill(const Color(0xFFFFC857));
    canvas.drawPath(_star(655, 112, 20, 6), gold);
    canvas.drawPath(_star(330, 228, 14, 4), gold);

    final dot = _fill(const Color(0xFFA9C9FA));
    canvas.drawCircle(const Offset(300, 330), 8, dot);
    canvas.drawCircle(const Offset(762, 318), 7, dot);
  }

  // Bintang empat sudut dengan pusat (cx, cy).
  Path _star(double cx, double cy, double outer, double inner) {
    return Path()
      ..moveTo(cx, cy - outer)
      ..lineTo(cx + inner, cy - inner)
      ..lineTo(cx + outer, cy)
      ..lineTo(cx + inner, cy + inner)
      ..lineTo(cx, cy + outer)
      ..lineTo(cx - inner, cy + inner)
      ..lineTo(cx - outer, cy)
      ..lineTo(cx - inner, cy - inner)
      ..close();
  }

  // Flutter tidak punya garis putus-putus bawaan, jadi dipotong manual.
  void _drawDashedRRect(
    Canvas canvas,
    RRect rrect,
    Paint paint,
    double dash,
    double gap,
  ) {
    final path = Path()..addRRect(rrect);

    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final end = math.min(distance + dash, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MoneyNoteWalletPainter oldDelegate) {
    return false;
  }
}