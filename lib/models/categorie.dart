class Categorie {
  final int? id;
  final String nom;
  final String? description;
  final String? createdAt;
  final List<Unite> unites;

  Categorie({
    this.id,
    required this.nom,
    this.description,
    this.createdAt,
    this.unites = const [],
  });

  factory Categorie.fromMap(Map<String, dynamic> map) => Categorie(
    id:          map['id'],
    nom:         map['nom'] ?? '',
    description: map['description'],
    createdAt:   map['created_at'],
  );

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'nom':         nom,
    'description': description,
  };

  Categorie copyWith({
    int? id,
    String? nom,
    String? description,
    List<Unite>? unites,
  }) =>
      Categorie(
        id:          id          ?? this.id,
        nom:         nom         ?? this.nom,
        description: description ?? this.description,
        createdAt:   createdAt,
        unites:      unites      ?? this.unites,
      );

  @override
  String toString() => nom;
}

class Unite {
  final int? id;
  final int categorieId;
  final String nom;
  final double prixVente;

  Unite({
    this.id,
    required this.categorieId,
    required this.nom,
    this.prixVente = 0,
  });

  factory Unite.fromMap(Map<String, dynamic> map) => Unite(
    id:          map['id'],
    categorieId: map['categorie_id'],
    nom:         map['nom'] ?? '',
    prixVente:   (map['prix_vente'] ?? 0).toDouble(),
  );

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'categorie_id': categorieId,
    'nom':          nom,
    'prix_vente':   prixVente,
  };

  Unite copyWith({String? nom, double? prixVente}) => Unite(
    id:          id,
    categorieId: categorieId,
    nom:         nom       ?? this.nom,
    prixVente:   prixVente ?? this.prixVente,
  );

  @override
  String toString() => nom;
}