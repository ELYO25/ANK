class Vente {
  final int?    id;
  final int?    clientId;
  final String? clientNom;
  final double  total;
  final double  remise;
  final double  montantPaye;
  final String  modePaiement;
  final String  statut;
  final String? dateVente;
  final bool    avecNifstat;
  final int?    suiteDeId;
  final double  montantPrecedent;
  final String? commandePar;

  const Vente({
    this.id,
    this.clientId,
    this.clientNom,
    required this.total,
    this.remise       = 0,
    this.montantPaye  = 0,
    this.modePaiement = 'especes',
    this.statut       = 'payee',
    this.dateVente,
    this.avecNifstat  = false,
    this.suiteDeId,
    this.montantPrecedent = 0,
    this.commandePar,
  });

  factory Vente.fromMap(Map<String, dynamic> map) {
    return Vente(
      id:           map['id']           as int?,
      clientId:     map['client_id']    as int?,
      clientNom:    map['client_nom']   as String?,
      total:        (map['total']        as num?)?.toDouble() ?? 0,
      remise:       (map['remise']       as num?)?.toDouble() ?? 0,
      montantPaye:  (map['montant_paye'] as num?)?.toDouble() ?? 0,
      modePaiement: map['mode_paiement'] as String? ?? 'especes',
      statut:       map['statut']        as String? ?? 'payee',
      dateVente:    map['date_vente']    as String?,
      avecNifstat:  (map['avec_nifstat'] as int? ?? 0) == 1,
      suiteDeId:    map['suite_de_id'] as int?,
      montantPrecedent: (map['montant_precedent'] as num?)?.toDouble() ?? 0,
      commandePar: map['commande_par'] as String?,
    );
  }

  bool   get estCredit   => statut == 'credit';
  double get resteAPayer => (total - montantPaye).clamp(0, double.infinity);
  double get totalCumule => montantPrecedent + total;
}

class LigneVente {
  final int?    id;
  final int     venteId;
  final int     articleId;
  final String? articleNom;
  final String? unite;
  final double  quantite;
  final double  prixUnitaire;
  final double  remise;
  final bool    controle;

  const LigneVente({
    this.id,
    required this.venteId,
    required this.articleId,
    this.articleNom,
    this.unite,
    required this.quantite,
    required this.prixUnitaire,
    this.remise = 0,
    this.controle = false,
  });

  factory LigneVente.fromMap(Map<String, dynamic> map) {
    return LigneVente(
      id:           map['id']            as int?,
      venteId:      map['vente_id']      as int? ?? 0,
      articleId:    map['article_id']    as int? ?? 0,
      articleNom:   map['article_nom']   as String?,
      unite:        (map['unite_nom'] ?? map['conditionnement_nom']) as String?,
      quantite:     (map['quantite']     as num?)?.toDouble() ?? 0,
      prixUnitaire: (map['prix_unitaire'] as num?)?.toDouble() ?? 0,
      remise:       (map['remise']        as num?)?.toDouble() ?? 0,
      controle:     (map['controle'] as int? ?? 0) == 1,
    );
  }

  double get sousTotal => quantite * prixUnitaire * (1 - remise / 100);
}