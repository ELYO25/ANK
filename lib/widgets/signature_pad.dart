import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../core/theme.dart';

/// Zone de signature manuscrite. Retourne un PNG via [SignaturePadController].
class SignaturePadController {
  final List<List<Offset>> _traits = [];
  Size _taille = Size.zero;

  bool get estVide => _traits.isEmpty;

  void effacer() => _traits.clear();

  Future<List<int>?> toPng() async {
    if (estVide || _taille.isEmpty) return null;
    final recorder = ui.PictureRecorder();
    final canvas   = Canvas(recorder);
    canvas.drawRect(Offset.zero & _taille, Paint()..color = Colors.white);
    _SignaturePainter(_traits).paint(canvas, _taille);
    final img = await recorder
        .endRecording()
        .toImage(_taille.width.ceil(), _taille.height.ceil());
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    return data?.buffer.asUint8List();
  }
}

class SignaturePad extends StatefulWidget {
  final SignaturePadController controller;
  final double height;
  const SignaturePad({super.key, required this.controller, this.height = 180});

  @override
  State<SignaturePad> createState() => _SignaturePadState();
}

class _SignaturePadState extends State<SignaturePad> {
  @override
  Widget build(BuildContext context) {
    final traits = widget.controller._traits;
    return Container(
      height: widget.height,
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(12),
        border:       Border.all(color: ArgonColors.light),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: LayoutBuilder(builder: (_, c) {
          widget.controller._taille = Size(c.maxWidth, c.maxHeight);
          return GestureDetector(
            onPanStart: (d) => setState(() => traits.add([d.localPosition])),
            onPanUpdate: (d) =>
                setState(() => traits.last.add(d.localPosition)),
            child: CustomPaint(
              size:    Size.infinite,
              painter: _SignaturePainter(traits),
              child:   traits.isEmpty
                  ? const Center(
                      child: Text('Signez ici',
                          style: TextStyle(color: ArgonColors.light)))
                  : null,
            ),
          );
        }),
      ),
    );
  }
}

class _SignaturePainter extends CustomPainter {
  final List<List<Offset>> traits;
  _SignaturePainter(this.traits);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color       = Colors.black
      ..strokeWidth = 2.5
      ..strokeCap   = StrokeCap.round
      ..style       = PaintingStyle.stroke;
    for (final t in traits) {
      if (t.length == 1) {
        canvas.drawPoints(ui.PointMode.points, t, paint);
        continue;
      }
      final path = Path()..moveTo(t.first.dx, t.first.dy);
      for (final p in t.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SignaturePainter old) => true;
}
