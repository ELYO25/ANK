class MouvementStock {
  final int? id;
  final int articleId;
  final String type;       // 'entree' | 'sortie' | 'ajustement' | 'transfert'
  final double quantite;
  final String? motif;
  final String? reference;
  final String? dateMvt;

  // Champs joints
  final String? articleNom;

  MouvementStock({
    this.id,
    required this.articleId,
    required this.type,
    required this.quantite,
    this.motif,
    this.reference,
    this.dateMvt,
    this.articleNom,
  });

  factory MouvementStock.fromMap(Map<String, dynamic> map) => MouvementStock(
    id:          map['id'],
    articleId:   map['article_id'],
    type:        map['type']     ?? 'entree',
    quantite:    (map['quantite'] ?? 0).toDouble(),
    motif:       map['motif'],
    reference:   map['reference'],
    dateMvt:     map['date_mvt'],
    articleNom:  map['article_nom'],
  );

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'article_id': articleId,
    'type':       type,
    'quantite':   quantite,
    'motif':      motif,
    'reference':  reference,
  };

  // Helpers
  bool get estEntree     => type == 'entree';
  bool get estSortie     => type == 'sortie';
  bool get estAjustement => type == 'ajustement';

  String get typeLabel {
    switch (type) {
      case 'entree':     return 'Entrée';
      case 'sortie':     return 'Sortie';
      case 'ajustement': return 'Ajustement';
      case 'transfert':  return 'Transfert';
      default:           return type;
    }
  }

  @override
  String toString() => '$typeLabel - ${articleNom ?? articleId} (x$quantite)';
}