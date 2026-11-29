import 'package:flutter/material.dart';
import '../core/theme.dart';

class AppInfo {
  static const String name        = 'ANK Gestion';
  static const String version     = '1.0.0';
  static const String description = 'Application de gestion commerciale';
  // ✅ Devise changée en Ariary
  static const String currency    = 'Ar';
  static const String locale      = 'fr_FR';
}

class DbConstants {
  static const String dbName    = 'ank.db';
  static const int    dbVersion = 1;
  static const String tCategories  = 'categories';
  static const String tUnites      = 'unites';
  static const String tArticles    = 'articles';
  static const String tClients     = 'clients';
  static const String tVentes      = 'ventes';
  static const String tLignesVente = 'lignes_vente';
  static const String tMouvements  = 'mouvements_stock';
  static const String tNotes       = 'notes';
}

class ModePaiement {
  static const String especes = 'especes';
  static const String credit  = 'credit';
  static const String mobile  = 'mobile';
  static const String cheque  = 'cheque';

  static const List<Map<String, dynamic>> all = [
    {'value': especes, 'label': '💵 Espèces',      'color': ArgonColors.success},
    {'value': credit,  'label': '💳 Crédit',       'color': ArgonColors.danger},
    {'value': mobile,  'label': '📱 Mobile Money', 'color': ArgonColors.info},
    {'value': cheque,  'label': '🏦 Chèque',       'color': ArgonColors.secondary},
  ];

  static String label(String mode) {
    switch (mode) {
      case especes: return '💵 Espèces';
      case credit:  return '💳 Crédit';
      case mobile:  return '📱 Mobile Money';
      case cheque:  return '🏦 Chèque';
      default:      return mode;
    }
  }

  static Color color(String mode) {
    switch (mode) {
      case especes: return ArgonColors.success;
      case credit:  return ArgonColors.danger;
      case mobile:  return ArgonColors.info;
      case cheque:  return ArgonColors.secondary;
      default:      return ArgonColors.primary;
    }
  }
}

class StatutVente {
  static const String payee   = 'payee';
  static const String credit  = 'credit';
  static const String annulee = 'annulee';

  static String label(String statut) {
    switch (statut) {
      case payee:   return 'Payée';
      case credit:  return 'Crédit';
      case annulee: return 'Annulée';
      default:      return statut;
    }
  }

  static Color color(String statut) {
    switch (statut) {
      case payee:   return ArgonColors.success;
      case credit:  return ArgonColors.danger;
      case annulee: return ArgonColors.secondary;
      default:      return ArgonColors.primary;
    }
  }
}

class TypeMouvement {
  static const String entree     = 'entree';
  static const String sortie     = 'sortie';
  static const String ajustement = 'ajustement';
  static const String transfert  = 'transfert';
  static const String perte      = 'perte';

  static const List<Map<String, dynamic>> all = [
    {'value': entree,     'label': '📥 Entrée',     'color': ArgonColors.success},
    {'value': sortie,     'label': '📤 Sortie',     'color': ArgonColors.danger},
    {'value': ajustement, 'label': '⚖️ Ajustement', 'color': ArgonColors.warning},
    {'value': transfert,  'label': '🔄 Transfert',  'color': ArgonColors.info},
    {'value': perte,      'label': '❌ Perte',       'color': ArgonColors.secondary},
  ];

  static String label(String type) {
    switch (type) {
      case entree:     return 'Entrée';
      case sortie:     return 'Sortie';
      case ajustement: return 'Ajustement';
      case transfert:  return 'Transfert';
      case perte:      return 'Perte';
      default:         return type;
    }
  }

  static Color color(String type) {
    switch (type) {
      case entree:     return ArgonColors.success;
      case sortie:     return ArgonColors.danger;
      case ajustement: return ArgonColors.warning;
      case transfert:  return ArgonColors.info;
      case perte:      return ArgonColors.secondary;
      default:         return ArgonColors.primary;
    }
  }

  static IconData icon(String type) {
    switch (type) {
      case entree:     return Icons.arrow_downward_rounded;
      case sortie:     return Icons.arrow_upward_rounded;
      case ajustement: return Icons.balance_rounded;
      case transfert:  return Icons.swap_horiz_rounded;
      case perte:      return Icons.remove_circle_rounded;
      default:         return Icons.swap_vert_rounded;
    }
  }
}

class StatutClient {
  static const String actif   = 'actif';
  static const String inactif = 'inactif';

  static String label(String statut) {
    switch (statut) {
      case actif:   return 'Actif';
      case inactif: return 'Inactif';
      default:      return statut;
    }
  }

  static Color color(String statut) {
    switch (statut) {
      case actif:   return ArgonColors.success;
      case inactif: return ArgonColors.secondary;
      default:      return ArgonColors.primary;
    }
  }
}

class Defaults {
  static const int    seuilAlerteStock  = 5;
  static const double prixDefaut        = 0;
  static const int    delaiLivraisonJ   = 3;
  static const int    joursReapproStock = 14;
  static const int    joursRetardCredit = 7;
  static const int    maxTopClients     = 10;
  static const int    maxTopProduits    = 5;
  static const int    joursHistoriqueIA = 30;
  static const int    limitePrevisions  = 20;
  static const int    imageQuality      = 70;
}

class Messages {
  static const String articleAjoute       = 'Article ajouté avec succès';
  static const String articleModifie      = 'Article modifié avec succès';
  static const String articleSupprime     = 'Article supprimé';
  static const String categorieAjoutee   = 'Catégorie ajoutée avec succès';
  static const String categorieModifiee  = 'Catégorie modifiée avec succès';
  static const String categorieSupprimee = 'Catégorie supprimée';
  static const String clientAjoute       = 'Client ajouté avec succès';
  static const String clientModifie      = 'Client modifié avec succès';
  static const String clientSupprime     = 'Client supprimé';
  static const String venteValidee       = 'Vente validée avec succès !';
  static const String mouvementEnregistre = 'Mouvement enregistré';
  static const String noteAjoutee        = 'Note ajoutée avec succès';
  static const String noteModifiee       = 'Note modifiée avec succès';
  static const String noteSupprimee      = 'Note supprimée';
  static const String inventaireGenere   = 'Inventaire généré avec succès';
  static const String panierVide         = 'Le panier est vide';
  static const String stockInsuffisant   = 'Stock insuffisant';
  static const String champRequis        = 'Ce champ est requis';
  static const String quantiteInvalide   = 'Quantité invalide';
  static const String clientRequis       = 'Sélectionnez un client pour la vente à crédit';
  static const String articleRequis      = 'Sélectionnez un article';
  static const String erreurGenerique    = 'Une erreur est survenue';
  static const String donneesInsuffisantes =
      'Pas assez de données.\nFaites quelques ventes d\'abord.';
  static const String actionIrreversible = 'Cette action est irréversible.';
  static const String confirmSuppression = 'Voulez-vous vraiment supprimer cet élément ?';
  static const String confirmInventaire  =
      'Générer un rapport d\'inventaire automatique de tous les articles ?';
}

class NavIndex {
  static const int home       = 0;
  static const int articles   = 1;
  static const int categories = 2;
  static const int clients    = 3;
  static const int ventes     = 4;
  static const int historique = 5;
  static const int stocks     = 6;
  static const int notes      = 7;
  static const int ia         = 8;
}

class BottomNavIndex {
  static const int dashboard = 0;
  static const int articles  = 1;
  static const int ventes    = 2;
  static const int clients   = 3;
  static const int stocks    = 4;
}

class Formats {
  static const String dateTime    = 'dd/MM/yyyy HH:mm';
  static const String date        = 'dd/MM/yyyy';
  static const String dateDb      = 'yyyy-MM-dd';
  static const String mois        = 'MMMM yyyy';
  static const String moisCourt   = 'MM/yyyy';
  static const String jourSemaine = 'EEEE d MMMM yyyy';
}

class Assets {
  static const String dataDir   = 'assets/data/';
  static const String imagesDir = 'assets/images/';
  static const String distTxt   = 'assets/data/dist.txt';
  static const String logo      = 'assets/images/logo.png';
}

class Breakpoints {
  static const double small  = 360;
  static const double medium = 400;
  static const double large  = 600;

  static bool isSmall(BuildContext context) =>
      MediaQuery.of(context).size.width < small;

  static bool isMedium(BuildContext context) =>
      MediaQuery.of(context).size.width < medium;

  static bool isLarge(BuildContext context) =>
      MediaQuery.of(context).size.width >= large;

  static int gridColumns(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    if (w < small) return 2;
    if (w < large) return 3;
    return 4;
  }

  // ✅ Ratio augmenté pour éviter overflow
  static double cardAspectRatio(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    return w < small ? 1.1 : 1.25;
  }
}

class IaConstants {
  static const double seuilHausse   = 1.2;
  static const double seuilBaisse   = 0.8;
  static const double seuilAnomalie = 0.5;
  static const int    joursAnalyse  = 30;
  static const int    maxArticlesIA = 20;
  static const int    delaiLivraisonJ = 3;
  static const int    joursReappro  = 14;

  static const List<String> tendances = ['hausse', 'stable', 'baisse'];

  static String tendanceLabel(String t) {
    switch (t) {
      case 'hausse': return '📈 En hausse';
      case 'baisse': return '📉 En baisse';
      default:       return '➡️ Stable';
    }
  }

  static Color tendanceColor(String t) {
    switch (t) {
      case 'hausse': return ArgonColors.success;
      case 'baisse': return ArgonColors.danger;
      default:       return ArgonColors.secondary;
    }
  }

  static String urgenceLabel(String u) {
    switch (u) {
      case 'Urgent':  return '🔴 Urgent';
      case 'Bientôt': return '🟡 Bientôt';
      default:        return '🟢 OK';
    }
  }

  static Color urgenceColor(String u) {
    switch (u) {
      case 'Urgent':  return ArgonColors.danger;
      case 'Bientôt': return ArgonColors.warning;
      default:        return ArgonColors.success;
    }
  }
}