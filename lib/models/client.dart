class Client {
  final int?    id;
  final String  nom;
  final String? telephone;
  final String? email;
  final String? adresse;
  final double  credit;
  final String  statut;

  const Client({
    this.id,
    required this.nom,
    this.telephone,
    this.email,
    this.adresse,
    this.credit = 0,
    this.statut = 'actif',
  });

  factory Client.fromMap(Map<String, dynamic> map) {
    return Client(
      id:        map['id']        as int?,
      nom:       map['nom']       as String? ?? '',
      telephone: map['telephone'] as String?,
      email:     map['email']     as String?,
      adresse:   map['adresse']   as String?,
      credit:    (map['solde_credit'] as num?)?.toDouble() ?? 0,
      statut:    map['statut']    as String? ?? 'actif',
    );
  }

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'nom':          nom,
    'telephone':    telephone,
    'email':        email,
    'adresse':      adresse,
    'solde_credit': credit,
    'statut':       statut,
  };

  bool   get aCredit  => credit > 0;
  String get initiales {
    final parts = nom.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return nom.isNotEmpty ? nom[0].toUpperCase() : '?';
  }
}