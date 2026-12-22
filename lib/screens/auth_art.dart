import 'package:flutter/material.dart';

/// Vector illustrations drawn in code (no image assets needed).

/// Person standing in front of a phone grid (phone-number screen).
class PhoneGridArt extends StatelessWidget {
  final double height;
  const PhoneGridArt({super.key, this.height = 160});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(height * 0.52, height), painter: _PhoneGridPainter());
}

class _PhoneGridPainter extends CustomPainter {
  static const _frame = Color(0xFF6F7482);
  static const _orange = Color(0xFFF5A623);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 104, size.height / 200);
    final fill = Paint()..style = PaintingStyle.fill;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..color = _frame
      ..strokeWidth = 5;

    // ground
    canvas.drawLine(const Offset(-6, 196), const Offset(110, 196), Paint()..color = const Color(0xFFE3E3E3)..strokeWidth = 1);

    // phone body
    final body = RRect.fromRectAndRadius(const Rect.fromLTWH(4, 2, 92, 188), const Radius.circular(14));
    canvas.drawRRect(body, fill..color = Colors.white);
    canvas.drawRRect(body, line);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(32, 0, 36, 9), const Radius.circular(5)), fill..color = _frame);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(95, 40, 4, 22), const Radius.circular(2)), fill..color = _frame);

    // grid
    const lightGrey = Color(0xFFE6E6E6);
    for (var r = 0; r < 5; r++) {
      for (var c = 0; c < 4; c++) {
        final on = (r == 0 && c == 0) || (r == 1 && (c == 2 || c == 3));
        final rect = Rect.fromLTWH(15.0 + c * 19, 26.0 + r * 19, 14, 14);
        canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(2)), fill..color = on ? _orange : lightGrey);
      }
    }
    // dock
    final dock = RRect.fromRectAndRadius(const Rect.fromLTWH(13, 160, 76, 24), const Radius.circular(6));
    canvas.drawRRect(dock, Paint()..style = PaintingStyle.stroke..color = const Color(0xFFD5D5D5)..strokeWidth = 1.5);

    const skin = Color(0xFFF2B48C);
    // legs
    canvas.drawPath(
        Path()
          ..moveTo(42, 116)
          ..lineTo(66, 116)
          ..lineTo(65, 192)
          ..lineTo(56, 192)
          ..lineTo(54, 138)
          ..lineTo(51, 192)
          ..lineTo(42, 192)
          ..close(),
        fill..color = const Color(0xFF34343F));
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(40, 191, 12, 5), const Radius.circular(2)), fill..color = const Color(0xFF1E1E24));
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(55, 191, 12, 5), const Radius.circular(2)), fill..color = const Color(0xFF1E1E24));

    // torso
    final shirt = fill..color = _orange;
    canvas.drawPath(
        Path()
          ..moveTo(42, 74)
          ..quadraticBezierTo(54, 68, 66, 74)
          ..lineTo(69, 118)
          ..lineTo(40, 118)
          ..close(),
        shirt);
    // arms (thick strokes with round joints)
    final arm = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 8
      ..color = _orange;
    canvas.drawPath(
        Path()
          ..moveTo(64, 80)
          ..lineTo(72, 96)
          ..lineTo(86, 82),
        arm);
    canvas.drawPath(
        Path()
          ..moveTo(44, 80)
          ..lineTo(41, 108),
        arm);
    canvas.drawCircle(const Offset(89, 79), 3.2, fill..color = skin);
    canvas.drawCircle(const Offset(41, 112), 3.2, fill..color = skin);

    // neck + head + hair
    canvas.drawRect(const Rect.fromLTWH(50, 64, 7, 10), fill..color = skin);
    canvas.drawCircle(const Offset(53, 58), 8.5, fill..color = skin);
    canvas.drawPath(
        Path()
          ..moveTo(44, 58)
          ..quadraticBezierTo(42, 46, 54, 48)
          ..quadraticBezierTo(63, 50, 62, 60)
          ..quadraticBezierTo(57, 53, 44, 58)
          ..close(),
        fill..color = const Color(0xFF26262E));
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// Person with a lock + login form on a phone (login / register screens).
class LockFormArt extends StatelessWidget {
  final double size;
  const LockFormArt({super.key, this.size = 112});

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(size, size), painter: _LockFormPainter());
}

class _LockFormPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 120, size.height / 120);
    final p = Paint()..style = PaintingStyle.fill;

    // soft backdrop blob + faint gears
    canvas.drawOval(const Rect.fromLTWH(14, 12, 100, 100), p..color = const Color(0xFFF1F2F6));
    final gear = Paint()..style = PaintingStyle.stroke..strokeWidth = 4..color = const Color(0xFFDADCE6);
    canvas.drawCircle(const Offset(58, 12), 9, gear);
    canvas.drawCircle(const Offset(80, 10), 7, gear);

    // purple + pink leaf shapes behind the phone
    canvas.drawPath(
        Path()
          ..moveTo(96, 24)
          ..quadraticBezierTo(116, 20, 112, 56)
          ..quadraticBezierTo(108, 78, 92, 70)
          ..close(),
        p..color = const Color(0xFFA66CEB));
    canvas.drawPath(
        Path()
          ..moveTo(92, 48)
          ..quadraticBezierTo(116, 44, 112, 82)
          ..quadraticBezierTo(108, 112, 88, 96)
          ..close(),
        p..color = const Color(0xFFF2709C));

    // phone
    final phone = RRect.fromRectAndRadius(const Rect.fromLTWH(46, 14, 52, 88), const Radius.circular(7));
    canvas.drawRRect(phone, p..color = const Color(0xFF3F4396));
    canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(49, 17, 46, 82), const Radius.circular(5)), p..color = const Color(0xFFF9A93B));
    // form card
    canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(52, 24, 38, 54), const Radius.circular(3)), p..color = const Color(0xFFFFB24D));
    canvas.drawCircle(const Offset(71, 35), 6, p..color = Colors.white);
    canvas.drawCircle(const Offset(71, 34), 2.2, p..color = const Color(0xFFF5A623));
    canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(58, 46, 26, 5), const Radius.circular(1.5)), p..color = Colors.white);
    canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(58, 55, 26, 5), const Radius.circular(1.5)), p..color = Colors.white);
    canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(61, 66, 20, 6), const Radius.circular(1.5)), p..color = const Color(0xFFF08A5D));

    // pink lock bubble
    canvas.drawCircle(const Offset(28, 28), 13, p..color = const Color(0xFFF68DA8));
    canvas.drawCircle(const Offset(28, 28), 13, Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = const Color(0xFFFBC1D1));
    canvas.drawArc(const Rect.fromLTWH(23, 17, 10, 12), 3.14159, 3.14159, false,
        Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = Colors.white);
    canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(22, 26, 12, 9), const Radius.circular(2)), p..color = Colors.white);
    canvas.drawCircle(const Offset(28, 30), 1.4, p..color = const Color(0xFFF68DA8));

    // person
    // legs
    canvas.drawPath(
        Path()
          ..moveTo(26, 72)
          ..lineTo(44, 72)
          ..lineTo(41, 112)
          ..lineTo(35, 112)
          ..lineTo(33, 84)
          ..lineTo(31, 112)
          ..lineTo(25, 112)
          ..close(),
        p..color = const Color(0xFF5B2A55));
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(23, 110, 9, 4), const Radius.circular(2)), p..color = const Color(0xFF2A1A2D));
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(34, 110, 9, 4), const Radius.circular(2)), p..color = const Color(0xFF2A1A2D));
    // shirt
    final shirt = p..color = const Color(0xFF8B6CF0);
    canvas.drawPath(
        Path()
          ..moveTo(24, 46)
          ..quadraticBezierTo(34, 40, 44, 46)
          ..lineTo(46, 74)
          ..lineTo(24, 74)
          ..close(),
        shirt);
    // reaching arm
    canvas.drawPath(
        Path()
          ..moveTo(42, 46)
          ..lineTo(48, 50)
          ..lineTo(56, 40)
          ..lineTo(51, 36)
          ..close(),
        shirt);
    canvas.drawCircle(const Offset(54, 37), 2.6, p..color = const Color(0xFFF2B48C));
    // hanging arm
    canvas.drawPath(
        Path()
          ..moveTo(24, 48)
          ..lineTo(20, 70)
          ..lineTo(25, 71)
          ..lineTo(29, 52)
          ..close(),
        shirt);
    // head
    canvas.drawRect(const Rect.fromLTWH(32, 38, 5, 7), p..color = const Color(0xFFF2B48C));
    canvas.drawCircle(const Offset(34, 33), 7, p..color = const Color(0xFFF2B48C));
    canvas.drawPath(
        Path()
          ..moveTo(27, 33)
          ..quadraticBezierTo(26, 23, 35, 25)
          ..quadraticBezierTo(42, 27, 41, 35)
          ..quadraticBezierTo(37, 29, 27, 33)
          ..close(),
        p..color = const Color(0xFF2B1F33));
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
