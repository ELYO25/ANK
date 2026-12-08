import 'package:pdf/widgets.dart' as pw;

List<pw.Widget> buildSuiteFacturePdf({
  required int? suiteDeId,
  required double montantPrecedent,
  required double montantNouveau,
  required pw.TextStyle style,
}) {
  if (suiteDeId == null) return [];
  return [
    pw.SizedBox(height: 4),
    pw.Text('Suite de la facture n° $suiteDeId', style: style),
    pw.Text('Montant précédent : ${montantPrecedent.toStringAsFixed(0)} Ar',
        style: style),
    pw.Text('Total cumulé : ${(montantPrecedent + montantNouveau).toStringAsFixed(0)} Ar',
        style: style),
    pw.Text('Total cumulé informatif, pas nécessairement le solde dû.', style: style),
  ];
}
