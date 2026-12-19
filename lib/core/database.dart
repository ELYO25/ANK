import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;
  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('ank.db');
    return _database!;
  }

  Future<void> fermer() async {
    await _database?.close();
    _database = null;
  }

  Future<Database> _initDB(String fileName) async {
    final dbPath = await getDatabasesPath();
    final path   = join(dbPath, fileName);
    return await openDatabase(
      path,
      version:   13,
      onCreate:  _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      try { await db.execute('ALTER TABLE articles ADD COLUMN photo TEXT'); } catch (_) {}
      try { await db.execute('ALTER TABLE clients ADD COLUMN solde_credit REAL DEFAULT 0'); } catch (_) {}
      try { await db.execute('ALTER TABLE ventes ADD COLUMN remise REAL DEFAULT 0'); } catch (_) {}
    }
    if (oldVersion < 3) {
      try {
        await db.execute(
            "ALTER TABLE mouvements_stock ADD COLUMN date_mouv TEXT DEFAULT (datetime('now'))");
      } catch (_) {}
    }
    if (oldVersion < 4) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS conditionnements (
          id           INTEGER PRIMARY KEY AUTOINCREMENT,
          article_id   INTEGER NOT NULL,
          nom          TEXT NOT NULL,
          facteur      REAL NOT NULL DEFAULT 1,
          prix_vente   REAL DEFAULT 0,
          est_defaut   INTEGER DEFAULT 0,
          created_at   TEXT DEFAULT (datetime('now')),
          FOREIGN KEY (article_id) REFERENCES articles(id) ON DELETE CASCADE
        )
      ''');
      try { await db.execute('ALTER TABLE lignes_vente ADD COLUMN facteur REAL DEFAULT 1'); } catch (_) {}
      try { await db.execute("ALTER TABLE lignes_vente ADD COLUMN conditionnement_nom TEXT DEFAULT 'unité'"); } catch (_) {}
      try { await db.execute('ALTER TABLE lignes_vente ADD COLUMN quantite_base REAL DEFAULT 0'); } catch (_) {}
    }
    if (oldVersion < 5) {
      try {
        await db.execute(
            "ALTER TABLE mouvements_stock ADD COLUMN date_mouv TEXT DEFAULT (datetime('now'))");
      } catch (_) {}
    }
    if (oldVersion < 6) {
      try {
        await db.execute(
            "ALTER TABLE mouvements_stock ADD COLUMN date_mouv TEXT DEFAULT (datetime('now'))");
      } catch (_) {}
    }
    if (oldVersion < 7) {
      try {
        await db.execute('''
          CREATE TABLE IF NOT EXISTS mouvements_stock_new (
            id         INTEGER PRIMARY KEY AUTOINCREMENT,
            article_id INTEGER NOT NULL,
            type       TEXT NOT NULL,
            quantite   REAL NOT NULL,
            motif      TEXT,
            date_mouv  TEXT DEFAULT (datetime('now')),
            FOREIGN KEY (article_id) REFERENCES articles(id)
          )
        ''');
        await db.execute('''
          INSERT INTO mouvements_stock_new
            (id, article_id, type, quantite, motif, date_mouv)
          SELECT id, article_id, type, quantite, motif, datetime('now')
          FROM mouvements_stock
        ''');
        await db.execute('DROP TABLE mouvements_stock');
        await db.execute('ALTER TABLE mouvements_stock_new RENAME TO mouvements_stock');
      } catch (_) {}
    }
    if (oldVersion < 8) await _createSalaireTables(db);
    if (oldVersion < 9) {
      try { await db.execute('ALTER TABLE paies ADD COLUMN motif TEXT'); } catch (_) {}
      try { await db.execute('ALTER TABLE compte_employe ADD COLUMN signature BLOB'); } catch (_) {}
    }
    if (oldVersion < 10) {
      try { await db.execute('ALTER TABLE ventes ADD COLUMN avec_nifstat INTEGER DEFAULT 0'); } catch (_) {}
    }
    if (oldVersion < 11) {
      await db.execute('ALTER TABLE ventes ADD COLUMN suite_de_id INTEGER REFERENCES ventes(id)');
      await db.execute('ALTER TABLE ventes ADD COLUMN montant_precedent REAL NOT NULL DEFAULT 0');
      await db.execute('CREATE UNIQUE INDEX ventes_suite_de_unique ON ventes(suite_de_id)');
    }
    if (oldVersion < 12) {
      await db.execute('ALTER TABLE ventes ADD COLUMN commande_par TEXT');
    }
    if (oldVersion < 13) {
      await db.execute('ALTER TABLE lignes_vente ADD COLUMN controle INTEGER NOT NULL DEFAULT 0');
    }
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''CREATE TABLE IF NOT EXISTS categories (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      nom TEXT NOT NULL, description TEXT,
      created_at TEXT DEFAULT (datetime('now')))''');

    await db.execute('''CREATE TABLE IF NOT EXISTS unites (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      nom TEXT NOT NULL, categorie_id INTEGER, prix REAL DEFAULT 0,
      FOREIGN KEY (categorie_id) REFERENCES categories(id))''');

    await db.execute('''CREATE TABLE IF NOT EXISTS articles (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      nom TEXT NOT NULL, reference TEXT,
      categorie_id INTEGER, unite_id INTEGER,
      quantite REAL DEFAULT 0, seuil_alerte INTEGER DEFAULT 5,
      prix_achat REAL DEFAULT 0, prix_vente REAL DEFAULT 0,
      photo TEXT,
      created_at TEXT DEFAULT (datetime('now')),
      FOREIGN KEY (categorie_id) REFERENCES categories(id),
      FOREIGN KEY (unite_id) REFERENCES unites(id))''');

    await db.execute('''CREATE TABLE IF NOT EXISTS clients (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      nom TEXT NOT NULL, telephone TEXT, email TEXT, adresse TEXT,
      solde_credit REAL DEFAULT 0, statut TEXT DEFAULT 'actif',
      created_at TEXT DEFAULT (datetime('now')))''');

    await db.execute('''CREATE TABLE IF NOT EXISTS ventes (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      client_id INTEGER, total REAL NOT NULL, remise REAL DEFAULT 0,
      montant_paye REAL DEFAULT 0, mode_paiement TEXT DEFAULT 'especes',
      statut TEXT DEFAULT 'payee',
      date_vente TEXT DEFAULT (datetime('now')),
      avec_nifstat INTEGER DEFAULT 0,
      suite_de_id INTEGER, montant_precedent REAL NOT NULL DEFAULT 0,
      commande_par TEXT,
      FOREIGN KEY (client_id) REFERENCES clients(id),
      FOREIGN KEY (suite_de_id) REFERENCES ventes(id))''');
    await db.execute('CREATE UNIQUE INDEX ventes_suite_de_unique ON ventes(suite_de_id)');

    await db.execute('''CREATE TABLE IF NOT EXISTS lignes_vente (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      vente_id INTEGER NOT NULL, article_id INTEGER NOT NULL,
      quantite REAL NOT NULL, prix_unitaire REAL NOT NULL,
      remise REAL DEFAULT 0,
      facteur REAL DEFAULT 1,
      conditionnement_nom TEXT DEFAULT 'unité',
      quantite_base REAL DEFAULT 0,
      controle INTEGER NOT NULL DEFAULT 0,
      FOREIGN KEY (vente_id) REFERENCES ventes(id),
      FOREIGN KEY (article_id) REFERENCES articles(id))''');

    // ✅ Table conservée pour compatibilité DB existante — plus utilisée en UI
    await db.execute('''CREATE TABLE IF NOT EXISTS mouvements_stock (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      article_id INTEGER NOT NULL, type TEXT NOT NULL,
      quantite REAL NOT NULL, motif TEXT,
      date_mouv TEXT DEFAULT (datetime('now')),
      FOREIGN KEY (article_id) REFERENCES articles(id))''');

    await db.execute('''CREATE TABLE IF NOT EXISTS notes (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      titre TEXT NOT NULL, contenu TEXT, rappel_date TEXT,
      actif INTEGER DEFAULT 1,
      created_at TEXT DEFAULT (datetime('now')))''');

    await db.execute('''CREATE TABLE IF NOT EXISTS conditionnements (
      id           INTEGER PRIMARY KEY AUTOINCREMENT,
      article_id   INTEGER NOT NULL,
      nom          TEXT NOT NULL,
      facteur      REAL NOT NULL DEFAULT 1,
      prix_vente   REAL DEFAULT 0,
      est_defaut   INTEGER DEFAULT 0,
      created_at   TEXT DEFAULT (datetime('now')),
      FOREIGN KEY (article_id) REFERENCES articles(id) ON DELETE CASCADE
    )''');

    await _createSalaireTables(db);
  }

  Future<void> _createSalaireTables(Database db) async {
    await db.execute('''CREATE TABLE IF NOT EXISTS employes (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      nom TEXT NOT NULL, date_embauche TEXT NOT NULL,
      salaire REAL NOT NULL DEFAULT 0, actif INTEGER DEFAULT 1,
      created_at TEXT DEFAULT (datetime('now')))''');

    await db.execute('''CREATE TABLE IF NOT EXISTS employes_salaire_hist (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      employe_id INTEGER NOT NULL,
      ancien_salaire REAL NOT NULL, nouveau_salaire REAL NOT NULL,
      date_modif TEXT DEFAULT (datetime('now')),
      FOREIGN KEY (employe_id) REFERENCES employes(id))''');

    await db.execute('''CREATE TABLE IF NOT EXISTS paies (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      employe_id INTEGER NOT NULL, mois TEXT NOT NULL,
      salaire REAL NOT NULL, montant_remis REAL NOT NULL DEFAULT 0,
      signature BLOB, motif TEXT, statut TEXT DEFAULT 'signe',
      date_signature TEXT DEFAULT (datetime('now')),
      date_validation TEXT,
      UNIQUE (employe_id, mois),
      FOREIGN KEY (employe_id) REFERENCES employes(id))''');

    // montant > 0 : l'entreprise doit à l'employé ; < 0 : l'employé doit
    await db.execute('''CREATE TABLE IF NOT EXISTS compte_employe (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      employe_id INTEGER NOT NULL, mois TEXT,
      type TEXT NOT NULL, montant REAL NOT NULL, note TEXT, signature BLOB,
      date_op TEXT DEFAULT (datetime('now')),
      FOREIGN KEY (employe_id) REFERENCES employes(id))''');
  }

  // ════════ ARTICLES ════════
  Future<List<Map<String, dynamic>>> getArticles({String? search}) async {
    final db = await database;
    if (search != null && search.isNotEmpty) {
      return db.rawQuery('''
        SELECT a.*, c.nom as categorie_nom, u.nom as unite_nom
        FROM articles a
        LEFT JOIN categories c ON a.categorie_id = c.id
        LEFT JOIN unites     u ON a.unite_id     = u.id
        WHERE a.nom LIKE ? OR a.reference LIKE ?
        ORDER BY a.nom
      ''', ['%$search%', '%$search%']);
    }
    return db.rawQuery('''
      SELECT a.*, c.nom as categorie_nom, u.nom as unite_nom
      FROM articles a
      LEFT JOIN categories c ON a.categorie_id = c.id
      LEFT JOIN unites     u ON a.unite_id     = u.id
      ORDER BY a.nom
    ''');
  }

  Future<int>  insertArticle(Map<String, dynamic> d) async =>
      (await database).insert('articles', d);
  Future<void> updateArticle(int id, Map<String, dynamic> d) async =>
      (await database).update('articles', d, where: 'id=?', whereArgs: [id]);
  Future<void> deleteArticle(int id) async =>
      (await database).delete('articles', where: 'id=?', whereArgs: [id]);

  Future<Map<String, int>> importArticlesBatch(
      List<Map<String, dynamic>> articles) async {
    final db = await database;
    int ajoutes = 0, modifies = 0;
    await db.transaction((txn) async {
      for (final art in articles) {
        final ex = await txn.query('articles',
            where: 'LOWER(nom)=LOWER(?)', whereArgs: [art['nom']], limit: 1);
        if (ex.isEmpty) {
          await txn.insert('articles', {
            'prix_achat': 0,
            'prix_vente': 0,
            'quantite': 0,
            'seuil_alerte': 5,
            ...art,
          });
          ajoutes++;
        } else {
          // Seuls les champs présents dans le fichier sont modifiés
          final maj = Map<String, dynamic>.from(art)..remove('nom');
          if (maj.isNotEmpty) {
            await txn.update('articles', maj,
                where: 'id=?', whereArgs: [ex.first['id']]);
          }
          modifies++;
        }
      }
    });
    return {'ajoutes': ajoutes, 'modifies': modifies};
  }

  // ════════ CONDITIONNEMENTS ════════
  Future<List<Map<String, dynamic>>> getConditionnements(int articleId) async =>
      (await database).query(
        'conditionnements',
        where:     'article_id = ?',
        whereArgs: [articleId],
        orderBy:   'facteur DESC',
      );

  Future<Map<String, dynamic>?> getConditionnementDefaut(int articleId) async {
    final db  = await database;
    final res = await db.query(
      'conditionnements',
      where:     'article_id = ? AND est_defaut = 1',
      whereArgs: [articleId],
      limit:     1,
    );
    return res.isEmpty ? null : res.first;
  }

  Future<int> insertConditionnement(Map<String, dynamic> d) async {
    final db = await database;
    if ((d['est_defaut'] ?? 0) == 1) {
      await db.update('conditionnements', {'est_defaut': 0},
          where: 'article_id = ?', whereArgs: [d['article_id']]);
    }
    return db.insert('conditionnements', d);
  }

  Future<void> updateConditionnement(int id, Map<String, dynamic> d) async {
    final db = await database;
    if ((d['est_defaut'] ?? 0) == 1) {
      await db.update('conditionnements', {'est_defaut': 0},
          where: 'article_id = ?', whereArgs: [d['article_id']]);
    }
    await db.update('conditionnements', d, where: 'id=?', whereArgs: [id]);
  }

  Future<void> deleteConditionnement(int id) async =>
      (await database).delete('conditionnements', where: 'id=?', whereArgs: [id]);

  // ════════ CATÉGORIES ════════
  Future<List<Map<String, dynamic>>> getCategories() async =>
      (await database).query('categories', orderBy: 'nom');
  Future<int>  insertCategorie(Map<String, dynamic> d) async =>
      (await database).insert('categories', d);
  Future<void> updateCategorie(int id, Map<String, dynamic> d) async =>
      (await database).update('categories', d, where: 'id=?', whereArgs: [id]);
  Future<void> deleteCategorie(int id) async =>
      (await database).delete('categories', where: 'id=?', whereArgs: [id]);

  // ════════ UNITÉS ════════
  Future<List<Map<String, dynamic>>> getUnites({int? categorieId}) async {
    final db = await database;
    if (categorieId != null) {
      return db.query('unites',
          where: 'categorie_id=?', whereArgs: [categorieId], orderBy: 'nom');
    }
    return db.query('unites', orderBy: 'nom');
  }
  Future<List<Map<String, dynamic>>> getUnitesByCategorie(int id) =>
      getUnites(categorieId: id);
  Future<int>  insertUnite(Map<String, dynamic> d) async =>
      (await database).insert('unites', d);
  Future<void> updateUnite(int id, Map<String, dynamic> d) async =>
      (await database).update('unites', d, where: 'id=?', whereArgs: [id]);
  Future<void> deleteUnite(int id) async =>
      (await database).delete('unites', where: 'id=?', whereArgs: [id]);

  // ════════ CLIENTS ════════
  Future<List<Map<String, dynamic>>> getClients({String? search}) async {
    final db = await database;
    if (search != null && search.isNotEmpty) {
      return db.query('clients',
          where:     'nom LIKE ? OR telephone LIKE ?',
          whereArgs: ['%$search%', '%$search%'],
          orderBy:   'nom');
    }
    return db.query('clients', orderBy: 'nom');
  }
  Future<int>  insertClient(Map<String, dynamic> d) async =>
      (await database).insert('clients', d);
  Future<void> updateClient(int id, Map<String, dynamic> d) async =>
      (await database).update('clients', d, where: 'id=?', whereArgs: [id]);
  Future<void> deleteClient(int id) async =>
      (await database).delete('clients', where: 'id=?', whereArgs: [id]);

  Future<void> payerCredit(int clientId, double montant) async {
    final db = await database;
    final c  = await db.query('clients',
        where: 'id=?', whereArgs: [clientId], limit: 1);
    if (c.isEmpty) return;
    final actuel = (c.first['solde_credit'] as num?)?.toDouble() ?? 0;
    await db.update('clients',
        {'solde_credit': (actuel - montant).clamp(0.0, double.infinity)},
        where: 'id=?', whereArgs: [clientId]);
  }

  Future<void> ajouterCredit(int clientId, double montant) async {
    final db = await database;
    final c  = await db.query('clients',
        where: 'id=?', whereArgs: [clientId], limit: 1);
    if (c.isEmpty) return;
    final actuel = (c.first['solde_credit'] as num?)?.toDouble() ?? 0;
    await db.update('clients', {'solde_credit': actuel + montant},
        where: 'id=?', whereArgs: [clientId]);
  }

  Future<List<Map<String, dynamic>>> getClientsCredit() async =>
      (await database).rawQuery('''
        SELECT c.*, MAX(v.date_vente) as derniere_vente
        FROM clients c
        LEFT JOIN ventes v ON v.client_id = c.id AND v.statut = 'credit'
        WHERE c.solde_credit > 0
        GROUP BY c.id ORDER BY c.solde_credit DESC
      ''');

  Future<List<Map<String, dynamic>>> getTopClients({int limit = 10}) async =>
      (await database).rawQuery('''
        SELECT c.nom, COUNT(v.id) as nb_achats, SUM(v.total) as total_achats
        FROM clients c JOIN ventes v ON v.client_id = c.id
        GROUP BY c.id ORDER BY total_achats DESC LIMIT ?
      ''', [limit]);

  // ════════ VENTES ════════
  Future<List<Map<String, dynamic>>> getVentes({
    String? dateDebut, String? dateFin,
  }) async {
    final db     = await database;
    String where = '';
    final args   = <dynamic>[];
    if (dateDebut != null) { where += ' AND v.date_vente >= ?'; args.add(dateDebut); }
    if (dateFin   != null) { where += ' AND v.date_vente <= ?'; args.add('$dateFin 23:59:59'); }
    return db.rawQuery('''
      SELECT v.*, c.nom as client_nom FROM ventes v
      LEFT JOIN clients c ON v.client_id = c.id
      WHERE 1=1 $where ORDER BY v.date_vente DESC
    ''', args);
  }

  Future<int> insertVente(
      Map<String, dynamic> vente,
      List<Map<String, dynamic>> lignes,
      ) async {
    final db = await database;
    return db.transaction((txn) async {
      final parentId = vente['suite_de_id'] as int?;
      if (parentId != null) {
        final parents = await txn.query('ventes', where: 'id = ?', whereArgs: [parentId]);
        if (parents.isEmpty) throw StateError('Facture précédente introuvable');
        final parent = parents.single;
        final previous = (parent['total'] as num).toDouble() +
            (parent['montant_precedent'] as num).toDouble();
        if (parent['client_id'] != vente['client_id'] ||
            previous != (vente['montant_precedent'] as num).toDouble()) {
          throw StateError('La facture précédente a changé. Sélectionnez-la à nouveau.');
        }
        final suites = await txn.query('ventes', columns: ['id'],
            where: 'suite_de_id = ?', whereArgs: [parentId], limit: 1);
        if (suites.isNotEmpty) {
          throw StateError('Cette facture a déjà une suite. Sélectionnez la dernière facture.');
        }
      }

      final venteId = await txn.insert('ventes', vente);
      for (final ligne in lignes) {
        final l = Map<String, dynamic>.from(ligne);
        final facteur = (l['facteur'] as num?)?.toDouble() ?? 1.0;
        final qteVendue = (l['quantite'] as num).toDouble();
        l['vente_id'] = venteId;
        l['facteur'] = facteur;
        l['conditionnement_nom'] = l['conditionnement_nom'] ?? 'unité';
        l['quantite_base'] = qteVendue * facteur;
        await txn.insert('lignes_vente', l);
      }

      if (vente['statut'] == 'credit' && vente['client_id'] != null) {
        final reste = (vente['total'] as num).toDouble() -
            (vente['montant_paye'] as num).toDouble();
        if (reste > 0) {
          final count = await txn.rawUpdate(
              'UPDATE clients SET solde_credit = COALESCE(solde_credit, 0) + ? WHERE id = ?',
              [reste, vente['client_id']]);
          if (count != 1) throw StateError('Client introuvable');
        }
      }
      return venteId;
    });
  }

  Future<List<Map<String, dynamic>>> getLignesVente(int venteId) async =>
      (await database).rawQuery('''
        SELECT lv.*, a.nom as article_nom, u.nom as unite_nom
        FROM lignes_vente lv
        LEFT JOIN articles a ON lv.article_id = a.id
        LEFT JOIN unites   u ON a.unite_id    = u.id
        WHERE lv.vente_id = ?
      ''', [venteId]);

  Future<List<Map<String, dynamic>>> getHistoriqueVentesArticle(
      int articleId, {int jours = 30}) async =>
      (await database).rawQuery('''
      SELECT date(v.date_vente) as jour, SUM(lv.quantite) as qte
      FROM lignes_vente lv JOIN ventes v ON lv.vente_id = v.id
      WHERE lv.article_id = ?
        AND v.date_vente >= date('now', '-$jours days')
      GROUP BY date(v.date_vente) ORDER BY jour
    ''', [articleId]);

  // ════════ SALAIRES ════════
  Future<List<Map<String, dynamic>>> getEmployes() async =>
      (await database).rawQuery('''
        SELECT e.*, COALESCE((SELECT SUM(montant) FROM compte_employe
                              WHERE employe_id = e.id), 0) AS solde
        FROM employes e WHERE e.actif = 1 ORDER BY e.nom
      ''');

  Future<int> insertEmploye(Map<String, dynamic> d) async =>
      (await database).insert('employes', d);

  Future<void> updateEmploye(int id, Map<String, dynamic> d) async =>
      (await database).update('employes', d, where: 'id=?', whereArgs: [id]);

  Future<void> supprimerEmploye(int id) async {
    final db = await database;
    await db.transaction((t) async {
      for (final table in ['compte_employe', 'paies', 'employes_salaire_hist']) {
        await t.delete(table, where: 'employe_id=?', whereArgs: [id]);
      }
      await t.delete('employes', where: 'id=?', whereArgs: [id]);
    });
  }

  Future<void> augmenterSalaire(int id, double ancien, double nouveau) async {
    final db = await database;
    await db.transaction((t) async {
      await t.update('employes', {'salaire': nouveau},
          where: 'id=?', whereArgs: [id]);
      await t.insert('employes_salaire_hist', {
        'employe_id': id, 'ancien_salaire': ancien, 'nouveau_salaire': nouveau,
      });
    });
  }

  Future<List<Map<String, dynamic>>> getHistoriqueSalaire(int id) async =>
      (await database).query('employes_salaire_hist',
          where: 'employe_id=?', whereArgs: [id], orderBy: 'id DESC');

  Future<void> ajouterAvance(int employeId, double montant, String mois,
      String? note, List<int> signature) async =>
      (await database).insert('compte_employe', {
        'employe_id': employeId, 'mois': mois, 'type': 'avance',
        'montant': -montant, 'note': note, 'signature': signature,
      });

  Future<List<Map<String, dynamic>>> getCompteEmploye(int id) async =>
      (await database).query('compte_employe',
          where: 'employe_id=?', whereArgs: [id], orderBy: 'id DESC');

  Future<double> getSoldeEmploye(int id) async {
    final r = await (await database).rawQuery(
        'SELECT COALESCE(SUM(montant),0) AS s FROM compte_employe '
        'WHERE employe_id=?', [id]);
    return (r.first['s'] as num).toDouble();
  }

  Future<List<Map<String, dynamic>>> getPaiesMois(String mois) async =>
      (await database).query('paies', where: 'mois=?', whereArgs: [mois]);

  Future<void> signerPaie(int employeId, String mois, double salaire,
      double montantRemis, List<int> signature, String? motif) async =>
      (await database).insert('paies', {
        'employe_id': employeId, 'mois': mois, 'salaire': salaire,
        'montant_remis': montantRemis, 'signature': signature, 'motif': motif,
        'statut': 'signe',
      }, conflictAlgorithm: ConflictAlgorithm.replace);

  // Valide toutes les paies signées du mois : écritures dans le compte
  Future<void> validerPaiesMois(String mois) async {
    final db = await database;
    await db.transaction((t) async {
      final paies = await t.query('paies',
          where: "mois=? AND statut='signe'", whereArgs: [mois]);
      for (final p in paies) {
        final id = p['employe_id'];
        await t.insert('compte_employe', {
          'employe_id': id, 'mois': mois, 'type': 'salaire',
          'montant': p['salaire'], 'note': 'Salaire $mois',
        });
        if ((p['montant_remis'] as num) > 0) {
          await t.insert('compte_employe', {
            'employe_id': id, 'mois': mois, 'type': 'paiement',
            'montant': -(p['montant_remis'] as num).toDouble(),
            'note': (p['motif'] as String?)?.isNotEmpty == true
                ? 'Salaire remis $mois — ${p['motif']}'
                : 'Salaire remis $mois',
            'signature': p['signature'],
          });
        }
        await t.update('paies', {
          'statut': 'valide',
          'date_validation': DateTime.now().toIso8601String(),
        }, where: 'id=?', whereArgs: [p['id']]);
      }
    });
  }

  // Ventes journalières de tous les articles, sur tout l'historique
  Future<List<Map<String, dynamic>>> getVentesJournalieres() async =>
      (await database).rawQuery('''
        SELECT lv.article_id AS article_id, date(v.date_vente) AS jour,
               SUM(lv.quantite) AS qte
        FROM lignes_vente lv JOIN ventes v ON lv.vente_id = v.id
        GROUP BY lv.article_id, date(v.date_vente)
      ''');

  // ════════ NOTES ════════
  Future<List<Map<String, dynamic>>> getNotes() async =>
      (await database).query('notes', orderBy: 'created_at DESC');
  Future<int>  insertNote(Map<String, dynamic> d) async =>
      (await database).insert('notes', d);
  Future<void> updateNote(int id, Map<String, dynamic> d) async =>
      (await database).update('notes', d, where: 'id=?', whereArgs: [id]);
  Future<void> deleteNote(int id) async =>
      (await database).delete('notes', where: 'id=?', whereArgs: [id]);

  // ════════ DASHBOARD ════════
  Future<Map<String, dynamic>> getDashboardStats() async {
    final db        = await database;
    final caJour    = await db.rawQuery(
        "SELECT COALESCE(SUM(total),0) as ca FROM ventes WHERE date(date_vente)=date('now')");
    final caSemaine = await db.rawQuery(
        "SELECT COALESCE(SUM(total),0) as ca FROM ventes WHERE date_vente>=date('now','-7 days')");
    final caMois    = await db.rawQuery(
        "SELECT COALESCE(SUM(total),0) as ca FROM ventes WHERE strftime('%Y-%m',date_vente)=strftime('%Y-%m','now')");
    final nbFact    = await db.rawQuery(
        "SELECT COUNT(*) as nb FROM ventes WHERE date(date_vente)=date('now')");
    final nbArt     = await db.rawQuery('SELECT COUNT(*) as nb FROM articles');
    final nbCli     = await db.rawQuery('SELECT COUNT(*) as nb FROM clients');
    final ventesJ   = await db.rawQuery("""
      SELECT date(date_vente) as jour, COALESCE(SUM(total),0) as total
      FROM ventes WHERE date_vente>=date('now','-7 days')
      GROUP BY date(date_vente) ORDER BY jour
    """);
    final topProd   = await db.rawQuery("""
      SELECT a.nom,
             SUM(lv.quantite) as qte_vendue,
             SUM(lv.quantite * lv.prix_unitaire) as ca
      FROM lignes_vente lv
      JOIN articles a ON lv.article_id = a.id
      JOIN ventes   v ON lv.vente_id   = v.id
      WHERE strftime('%Y-%m', v.date_vente) = strftime('%Y-%m','now')
      GROUP BY a.id ORDER BY qte_vendue DESC LIMIT 5
    """);
    return {
      'ca_jour':         caJour.first['ca'],
      'ca_semaine':      caSemaine.first['ca'],
      'ca_mois':         caMois.first['ca'],
      'nb_factures':     nbFact.first['nb'],
      'nb_articles':     nbArt.first['nb'],
      'nb_clients':      nbCli.first['nb'],
      'ventes_par_jour': ventesJ,
      'top_produits':    topProd,
    };
  }
}