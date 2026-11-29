class Article {
  final int?    id;
  final String  nom;
  final String? reference;
  final double  prixAchat;
  final double  prixVente;
  final String? photo;
  final int?    categorieId;
  final int?    uniteId;
  final String? categorieNom;
  final String? uniteNom;

  const Article({
    this.id,
    required this.nom,
    this.reference,
    this.categorieId,
    this.uniteId,
    this.prixAchat   = 0,
    this.prixVente   = 0,
    this.photo,
    this.categorieNom,
    this.uniteNom,
  });

  factory Article.fromMap(Map<String, dynamic> map) {
    return Article(
      id:           map['id']           as int?,
      nom:          map['nom']          as String? ?? '',
      reference:    map['reference']    as String?,
      categorieId:  map['categorie_id'] as int?,
      uniteId:      map['unite_id']     as int?,
      prixAchat:    (map['prix_achat']  as num?)?.toDouble() ?? 0,
      prixVente:    (map['prix_vente']  as num?)?.toDouble() ?? 0,
      photo:        map['photo']        as String?,
      categorieNom: map['categorie_nom'] as String?,
      uniteNom:     map['unite_nom']    as String?,
    );
  }

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'nom':          nom,
    'reference':    reference,
    'categorie_id': categorieId,
    'unite_id':     uniteId,
    'prix_achat':   prixAchat,
    'prix_vente':   prixVente,
    'photo':        photo,
  };
}