import 'package:pdf/widgets.dart' as pw;

pw.Widget articleAvecCasePdf(String nom, pw.TextStyle style, {double taille = 9}) {
  return pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.center,
    children: [
      pw.Container(
        width: taille,
        height: taille,
        decoration: pw.BoxDecoration(border: pw.Border.all(width: 0.7)),
      ),
      pw.SizedBox(width: 4),
      pw.Expanded(child: pw.Text(nom, style: style)),
    ],
  );
}
