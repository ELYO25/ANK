// ✅ Collez ces méthodes dans la classe DatabaseHelper de database.dart
// (dans lib/core/database.dart, après la méthode insertUnite)

// Méthodes manquantes pour categories_screen :

// Future<List<Map<String, dynamic>>> getUnitesByCategorie(int categorieId) =>
//     getUnites(categorieId: categorieId);  // déjà défini sous un autre nom

// Ajoutez dans database.dart :
//
// Future<List<Map<String, dynamic>>> getUnitesByCategorie(int id) async {
//   final db = await database;
//   return db.query('unites', where: 'categorie_id = ?', whereArgs: [id], orderBy: 'nom');
// }
//
// Future<void> deleteUnite(int id) async {
//   final db = await database;
//   await db.delete('unites', where: 'id = ?', whereArgs: [id]);
// }