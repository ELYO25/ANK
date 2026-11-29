class Note {
  final int? id;
  final String titre;
  final String? contenu;
  final String? rappelDate;
  final bool rappelActif;
  final String? createdAt;

  Note({
    this.id,
    required this.titre,
    this.contenu,
    this.rappelDate,
    this.rappelActif = false,
    this.createdAt,
  });

  factory Note.fromMap(Map<String, dynamic> map) => Note(
    id:          map['id'],
    titre:       map['titre']       ?? '',
    contenu:     map['contenu'],
    rappelDate:  map['rappel_date'],
    rappelActif: (map['rappel_actif'] ?? 0) == 1,
    createdAt:   map['created_at'],
  );

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'titre':        titre,
    'contenu':      contenu,
    'rappel_date':  rappelDate,
    'rappel_actif': rappelActif ? 1 : 0,
  };

  Note copyWith({
    int? id,
    String? titre,
    String? contenu,
    String? rappelDate,
    bool? rappelActif,
  }) =>
      Note(
        id:          id          ?? this.id,
        titre:       titre       ?? this.titre,
        contenu:     contenu     ?? this.contenu,
        rappelDate:  rappelDate  ?? this.rappelDate,
        rappelActif: rappelActif ?? this.rappelActif,
        createdAt:   createdAt,
      );

  // Helpers
  bool get aRappel => rappelDate != null && rappelDate!.isNotEmpty;

  bool get rappelDepasse {
    if (!aRappel || !rappelActif) return false;
    return DateTime.tryParse(rappelDate!)?.isBefore(DateTime.now()) ?? false;
  }

  String get resumeContenu {
    if (contenu == null || contenu!.isEmpty) return '';
    return contenu!.length > 80
        ? '${contenu!.substring(0, 80)}...'
        : contenu!;
  }

  @override
  String toString() => titre;
}