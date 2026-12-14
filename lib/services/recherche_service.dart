class RechercheService {
  static bool correspond(Iterable<String?> valeurs, String recherche) {
    final terme = recherche.trim().toLowerCase();
    if (terme.isEmpty) return true;
    return valeurs.any(
      (valeur) => valeur?.toLowerCase().contains(terme) ?? false,
    );
  }
}
