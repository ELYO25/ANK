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
  final double? height; // null : occupe toute la place disponible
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

/// Page plein écran de signature. Renvoie le PNG, ou null si on revient en arrière.
class SignaturePage extends StatefulWidget {
  final String titre;
  final String resume;
  const SignaturePage({super.key, required this.titre, required this.resume});

  static Future<List<int>?> ouvrir(BuildContext context,
          {required String titre, required String resume}) =>
      Navigator.push<List<int>>(
        context,
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => SignaturePage(titre: titre, resume: resume),
        ),
      );

  @override
  State<SignaturePage> createState() => _SignaturePageState();
}

class _SignaturePageState extends State<SignaturePage> {
  final _pad = SignaturePadController();
  bool _enCours = false;

  Future<void> _valider() async {
    if (_enCours) return;
    if (_pad.estVide) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('La signature est obligatoire'),
        backgroundColor: ArgonColors.danger,
      ));
      return;
    }
    setState(() => _enCours = true);
    final png = await _pad.toPng();
    if (!mounted) return;
    if (png == null) {
      setState(() => _enCours = false);
      return;
    }
    Navigator.pop(context, png);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ArgonColors.background,
      appBar: AppBar(title: Text(widget.titre)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.resume,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              Expanded(child: SignaturePad(controller: _pad, height: null)),
              const SizedBox(height: 12),
              Row(children: [
                OutlinedButton.icon(
                  onPressed: () => setState(_pad.effacer),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Effacer'),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _enCours ? null : _valider,
                    icon: const Icon(Icons.check_rounded),
                    label: const Text('Valider'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ArgonColors.success,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}
