part of '../main.dart';

class _ForgeBanner extends StatelessWidget {
  const _ForgeBanner();
  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, bounds) {
        final narrow = bounds.maxWidth < 600 ||
            MediaQuery.textScalerOf(context).scale(1) > 1.3;
        final title =
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('THE REFINER’S LEDGER',
              style: TextStyle(
                  color: Color(0xFFD7B678),
                  fontSize: 10,
                  letterSpacing: 2.5,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 18),
          FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                  MediaQuery.textScalerOf(context).scale(1) > 1.3
                      ? 'Albion\nRefiner'
                      : 'Albion Refiner',
                  style: TextStyle(
                      fontFamily: 'ForgeSerif',
                      fontSize: narrow ? 36 : 49,
                      height: 1.08,
                      color: const Color(0xFFFFF1D3),
                      fontWeight: FontWeight.w700,
                      shadows: const [
                        Shadow(
                            color: Colors.black54,
                            offset: Offset(0, 3),
                            blurRadius: 4)
                      ]))),
          const SizedBox(height: 22),
          Container(width: 54, height: 2, color: const Color(0xFFBD8E45)),
          const SizedBox(height: 16),
          Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text('Forged by Sonusace',
                    style: TextStyle(
                        fontFamily: 'ForgeSerif',
                        color: Color(0xFFEBCB8A),
                        fontSize: 17,
                        fontStyle: FontStyle.italic)),
                Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                        color: const Color(0xFF663027),
                        border: Border.all(color: const Color(0xFF9D7946))),
                    child: const Text('ASIA SERVER',
                        style: TextStyle(
                            color: Color(0xFFF2DBA7),
                            fontSize: 9,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w700))),
              ]),
        ]);
        return Container(
          margin: const EdgeInsets.only(bottom: 24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF35251E),
                  Color(0xFF211B18),
                  Color(0xFF4A241F)
                ]),
            border: Border.all(color: const Color(0xFFA47E45)),
            boxShadow: const [
              BoxShadow(
                  color: Colors.black38, blurRadius: 20, offset: Offset(0, 8))
            ],
          ),
          child: Stack(children: [
            Positioned.fill(
                child: IgnorePointer(
                    child: CustomPaint(painter: _ForgeBackdrop()))),
            Padding(
                padding: EdgeInsets.all(narrow ? 24 : 36),
                child: narrow
                    ? title
                    : Row(children: [
                        Expanded(child: title),
                        const SizedBox(width: 28),
                        const _SmithSeal(size: 172)
                      ])),
            Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                    height: 4,
                    decoration: const BoxDecoration(
                        gradient: LinearGradient(colors: [
                      Color(0xFF762B23),
                      Color(0xFFB34B34),
                      Color(0xFF762B23)
                    ])))),
          ]),
        );
      });
}

class _SmithSeal extends StatelessWidget {
  final double size;
  const _SmithSeal({required this.size});
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
      child: SizedBox(
          width: size,
          height: size,
          child: CustomPaint(painter: _SmithSealPainter())));
}

class _SmithSealPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 180, size.height / 180);
    final gold = Paint()
      ..color = const Color(0xFFC39B5F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawCircle(const Offset(90, 90), 82, gold);
    canvas.drawCircle(
        const Offset(90, 90), 74, gold..color = const Color(0xFF725735));
    final shield = Path()
      ..moveTo(48, 48)
      ..lineTo(90, 35)
      ..lineTo(132, 48)
      ..lineTo(128, 102)
      ..quadraticBezierTo(122, 126, 90, 146)
      ..quadraticBezierTo(58, 126, 52, 102)
      ..close();
    canvas.drawPath(shield, Paint()..color = const Color(0xFF612D24));
    canvas.drawPath(
        shield,
        gold
          ..color = const Color(0xFFC39B5F)
          ..strokeWidth = 2);
    final iron = Paint()
      ..color = const Color(0xFFE1C28A)
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.square;
    canvas.drawLine(const Offset(68, 114), const Offset(114, 67), iron);
    canvas.drawLine(const Offset(68, 68), const Offset(114, 115), iron);
    canvas.save();
    canvas.translate(112, 69);
    canvas.rotate(-0.78);
    canvas.drawRect(const Rect.fromLTWH(-18, -7, 36, 14),
        Paint()..color = const Color(0xFFE1C28A));
    canvas.restore();
    final blade = Path()
      ..moveTo(60, 55)
      ..lineTo(73, 62)
      ..lineTo(81, 76)
      ..lineTo(73, 83)
      ..lineTo(59, 69)
      ..close();
    canvas.drawPath(blade, Paint()..color = const Color(0xFFE1C28A));
    canvas.drawLine(
        const Offset(64, 86), const Offset(82, 68), gold..strokeWidth = 3);
    for (final point in [
      const Offset(90, 8),
      const Offset(172, 90),
      const Offset(90, 172),
      const Offset(8, 90)
    ]) {
      canvas.save();
      canvas.translate(point.dx, point.dy);
      canvas.rotate(0.785);
      canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: 5, height: 5),
          Paint()..color = const Color(0xFFC39B5F));
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SmithSealPainter oldDelegate) => false;
}

class _ForgeBackdrop extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0x0BBF9B64)
      ..strokeWidth = 1;
    for (var x = -size.height; x < size.width; x += 48) {
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), p);
    }
    final corners = Paint()
      ..color = const Color(0xFFB58A4C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final offset in [
      const Offset(9, 9),
      Offset(size.width - 9, 9),
      Offset(9, size.height - 9),
      Offset(size.width - 9, size.height - 9)
    ]) {
      final dx = offset.dx > size.width / 2 ? -1.0 : 1.0;
      final dy = offset.dy > size.height / 2 ? -1.0 : 1.0;
      canvas.drawPath(
          Path()
            ..moveTo(offset.dx, offset.dy + dy * 18)
            ..lineTo(offset.dx, offset.dy)
            ..lineTo(offset.dx + dx * 18, offset.dy),
          corners);
    }
  }

  @override
  bool shouldRepaint(covariant _ForgeBackdrop oldDelegate) => false;
}

class _LedgerFooter extends StatelessWidget {
  const _LedgerFooter();
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 24),
        decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: Color(0xFF79603E)))),
        child: Column(children: [
          const Text('ALBION REFINER',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontFamily: 'ForgeSerif',
                  fontSize: 16,
                  letterSpacing: 2,
                  color: Color(0xFFD7B678),
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          const Text('Plan. Refine. Keep a record.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: Color(0xFFCCBDA4), fontSize: 12, height: 1.5)),
          const SizedBox(height: 14),
          const Text('An independent fan tool for Albion Online.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: Color(0xFFAD9C82), fontSize: 11, height: 1.5)),
        ]),
      );
}
