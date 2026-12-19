import 'package:pdf/widgets.dart' as pw;

pw.Widget articleAvecCasePdf(
  String nom,
  pw.TextStyle style, {
  double taille = 9,
  bool controle = false,
}) {
  return pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.center,
    children: [
      pw.Container(
        width: taille,
        height: taille,
        decoration: pw.BoxDecoration(border: pw.Border.all(width: 0.7)),
        child: controle
            ? pw.Center(
                child: pw.Text('X', style: pw.TextStyle(fontSize: taille * 0.8)),
              )
            : null,
      ),
      pw.SizedBox(width: 4),
      pw.Expanded(child: pw.Text(nom, style: style)),
    ],
  );
}
