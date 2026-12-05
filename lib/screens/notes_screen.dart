import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/theme.dart';
import '../core/database.dart';
import '../services/notification_service.dart';
import '../widgets/argon_card.dart';
import '../widgets/argon_drawer.dart';
import '../widgets/argon_bottom_nav.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});
  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  final _db       = DatabaseHelper.instance;
  final _notifSvc = NotificationService.instance;
  List<Map<String, dynamic>> _notes   = [];
  bool                       _loading = true;

  // ✅ _dateCourt supprimé (inutilisé)
  final _dateFmt = DateFormat('dd/MM/yyyy HH:mm', 'fr_FR');

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final notes = await _db.getNotes();
    if (mounted) setState(() { _notes = notes; _loading = false; });
  }

  Color _couleurRappel(Map<String, dynamic> note) {
    final rappel = note['rappel_date'] as String?;
    if (rappel == null) return ArgonColors.primary;
    final date = DateTime.tryParse(rappel);
    if (date == null) return ArgonColors.primary;
    if (date.isBefore(DateTime.now())) return ArgonColors.danger;
    if (date.difference(DateTime.now()).inHours < 24) return ArgonColors.warning;
    return ArgonColors.success;
  }

  void _ouvrir([Map<String, dynamic>? note]) {
    showModalBottomSheet(
      context:            context,
      isScrollControlled: true,
      backgroundColor:    Colors.transparent,
      builder: (_) => _NoteForm(
        note:    note,
        onSaved: _load,
        dateFmt: _dateFmt,
      ),
    );
  }

  Future<void> _supprimer(Map<String, dynamic> note) async {
    final ok = await showArgonConfirm(
      context,
      title:   'Supprimer la note',
      message: '"${note['titre']}" sera supprimée définitivement.',
    );
    if (ok != true) return;
    if (note['rappel_date'] != null) {
      await _notifSvc.annulerRappel(note['id'] as int);
    }
    await _db.deleteNote(note['id'] as int);
    if (mounted) _load();
  }

  Future<void> _toggleActif(Map<String, dynamic> note) async {
    final actif = (note['actif'] as int? ?? 1) == 1;
    await _db.updateNote(note['id'] as int, {'actif': actif ? 0 : 1});
    _load();
  }

  void _voirRappels() async {
    final pending = await _notifSvc.getRappelsEnAttente();
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Icon(Icons.alarm_rounded, color: ArgonColors.primary),
              const SizedBox(width: 10),
              Text('Rappels planifiés (${pending.length})',
                  style: ArgonTextStyles.heading2),
            ]),
            const SizedBox(height: 12),
            if (pending.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('Aucun rappel en attente',
                      style: TextStyle(color: ArgonColors.secondary)),
                ),
              )
            else
              ...pending.map((p) => ListTile(
                dense:    true,
                leading:  const Icon(Icons.notifications_rounded,
                    color: ArgonColors.warning),
                title:    Text(p.title ?? '',
                    style: const TextStyle(fontSize: 13)),
                subtitle: Text(p.body ?? '',
                    style: const TextStyle(fontSize: 11)),
              )),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.of(context).size.width;
    final isWide  = screenW > 600;

    return Scaffold(
      backgroundColor:    ArgonColors.background,
      drawer:             const ArgonDrawer(currentIndex: 6),
      bottomNavigationBar: const ArgonBottomNav(currentIndex: 0),
      appBar: AppBar(
        title: const Text('Notes & Rappels'),
        actions: [
          IconButton(
            icon:      const Icon(Icons.alarm_rounded, color: Colors.white),
            tooltip:   'Rappels planifiés',
            onPressed: _voirRappels,
          ),
          IconButton(
            icon:      const Icon(Icons.add_rounded, color: Colors.white),
            onPressed: () => _ouvrir(),
          ),
        ],
      ),
      body: _loading
          ? const ArgonLoading()
          : _notes.isEmpty
          ? ArgonEmptyState(
        icon:        Icons.sticky_note_2_outlined,
        message:     'Aucune note\nAppuyez sur + pour en créer une',
        actionLabel: '+ Nouvelle note',
        onAction:    () => _ouvrir(),
      )
          : ListView.builder(
        padding: EdgeInsets.only(
          left:   isWide ? 24 : 0,
          right:  isWide ? 24 : 0,
          bottom: 80,
        ),
        itemCount:   _notes.length,
        itemBuilder: (_, i) => _buildNoteTile(_notes[i], isWide),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed:       () => _ouvrir(),
        icon:            const Icon(Icons.add_rounded),
        label:           const Text('Nouvelle note'),
        backgroundColor: ArgonColors.primary,
        foregroundColor: Colors.white,
      ),
    );
  }

  Widget _buildNoteTile(Map<String, dynamic> note, bool isWide) {
    final actif   = (note['actif'] as int? ?? 1) == 1;
    final rappel  = note['rappel_date'] as String?;
    final couleur = _couleurRappel(note);
    DateTime? dateR;
    if (rappel != null) dateR = DateTime.tryParse(rappel);
    final estPasse = dateR != null && dateR.isBefore(DateTime.now());
    final bientot  = dateR != null && !estPasse &&
        dateR.difference(DateTime.now()).inHours < 24;

    return ArgonCard(
      onTap:   () => _ouvrir(note),
      padding: EdgeInsets.all(isWide ? 16 : 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Barre couleur
          Container(
            width: 4,
            height: isWide ? 60 : 50,
            decoration: BoxDecoration(
              color:        couleur,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  note['titre'] ?? '',
                  style: TextStyle(
                    fontSize:   isWide ? 15 : 14,
                    fontWeight: FontWeight.w600,
                    color:      actif ? ArgonColors.dark : ArgonColors.secondary,
                    decoration: actif
                        ? TextDecoration.none
                        : TextDecoration.lineThrough,
                  ),
                ),
                if ((note['contenu'] as String? ?? '').isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    note['contenu'],
                    style: TextStyle(
                        fontSize: isWide ? 13 : 12,
                        color:    ArgonColors.secondary),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                if (dateR != null) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color:        couleur.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: couleur.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          estPasse
                              ? Icons.alarm_off_rounded
                              : bientot
                              ? Icons.alarm_rounded
                              : Icons.notifications_rounded,
                          color: couleur,
                          size:  12,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          estPasse
                              ? '⚠️ Passé: ${_dateFmt.format(dateR)}'
                              : bientot
                              ? '🔔 Bientôt: ${_dateFmt.format(dateR)}'
                              : '📅 ${_dateFmt.format(dateR)}',
                          style: TextStyle(
                            color:      couleur,
                            fontSize:   isWide ? 11 : 10,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          // Actions
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Switch(
                value:           actif,
                activeThumbColor: ArgonColors.success,
                activeTrackColor: ArgonColors.success.withValues(alpha: 0.3),
                onChanged: (_) => _toggleActif(note),
              ),
              GestureDetector(
                onTap: () => _supprimer(note),
                child: const Icon(Icons.delete_rounded,
                    color: ArgonColors.danger, size: 20),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════���
// FORMULAIRE NOTE
// ════════════════════════════════════════════════════════════════
class _NoteForm extends StatefulWidget {
  final Map<String, dynamic>? note;
  final VoidCallback          onSaved;
  final DateFormat            dateFmt;

  const _NoteForm({
    this.note,
    required this.onSaved,
    required this.dateFmt,
  });

  @override
  State<_NoteForm> createState() => _NoteFormState();
}

class _NoteFormState extends State<_NoteForm> {
  final _db       = DatabaseHelper.instance;
  final _notifSvc = NotificationService.instance;
  final _formKey  = GlobalKey<FormState>();
  final _titreCtrl   = TextEditingController();
  final _contenuCtrl = TextEditingController();

  DateTime? _dateRappel;
  bool      _saving    = false;
  bool      _testEnvoi = false;

  // ✅ _dateCourt supprimé (inutilisé)

  @override
  void initState() {
    super.initState();
    if (widget.note != null) {
      _titreCtrl.text   = widget.note!['titre']   ?? '';
      _contenuCtrl.text = widget.note!['contenu'] ?? '';
      final r = widget.note!['rappel_date'] as String?;
      if (r != null) _dateRappel = DateTime.tryParse(r);
    }
  }

  @override
  void dispose() {
    _titreCtrl.dispose();
    _contenuCtrl.dispose();
    super.dispose();
  }

  Future<void> _choisirDateRappel() async {
    final now  = DateTime.now();
    final date = await showDatePicker(
      context:     context,
      initialDate: _dateRappel ?? now.add(const Duration(hours: 1)),
      firstDate:   now,
      lastDate:    DateTime(now.year + 5),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(
            primary:   ArgonColors.primary,
            onPrimary: Colors.white,
          ),
        ),
        child: child!,
      ),
    );
    if (date == null || !mounted) return;

    final heure = await showTimePicker(
      context:     context,
      initialTime: TimeOfDay(
        hour:   _dateRappel?.hour   ?? now.hour,
        minute: _dateRappel?.minute ?? 0,
      ),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(
            primary:   ArgonColors.primary,
            onPrimary: Colors.white,
          ),
        ),
        child: child!,
      ),
    );
    if (heure == null) return;

    setState(() {
      _dateRappel = DateTime(
        date.year, date.month, date.day,
        heure.hour, heure.minute,
      );
    });
  }

  Future<void> _testerNotification() async {
    if (_titreCtrl.text.trim().isEmpty) {
      showArgonSnackbar(context,
          'Entrez d\'abord un titre', isError: true);
      return;
    }
    setState(() => _testEnvoi = true);
    await _notifSvc.notifierMaintenant(
      id:    widget.note?['id'] as int? ?? 9999,
      titre: '🔔 Test: ${_titreCtrl.text.trim()}',
      corps: _contenuCtrl.text.trim().isEmpty
          ? 'Test de notification ANK Gestion'
          : _contenuCtrl.text.trim(),
    );
    if (mounted) {
      setState(() => _testEnvoi = false);
      showArgonSnackbar(
        context,
        '✅ Notification envoyée ! Vérifiez la barre de notifications.',
        isSuccess: true,
      );
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final titre   = _titreCtrl.text.trim();
    final contenu = _contenuCtrl.text.trim();
    final data = {
      'titre':       titre,
      'contenu':     contenu,
      'rappel_date': _dateRappel?.toIso8601String(),
      'actif':       1,
    };

    int noteId;
    if (widget.note == null) {
      noteId = await _db.insertNote(data);
    } else {
      noteId = widget.note!['id'] as int;
      await _notifSvc.annulerRappel(noteId);
      await _db.updateNote(noteId, data);
    }

    if (_dateRappel != null && _dateRappel!.isAfter(DateTime.now())) {
      final ok = await _notifSvc.planifierRappel(
        id:         noteId,
        titre:      '🔔 Rappel: $titre',
        corps:      contenu.isNotEmpty ? contenu : 'ANK Gestion',
        dateRappel: _dateRappel!,
      );
      if (mounted) {
        showArgonSnackbar(
          context,
          ok
              ? '✅ Note sauvegardée — Rappel le ${widget.dateFmt.format(_dateRappel!)}'
              : '⚠️ Note sauvegardée — Vérifiez les permissions de notification',
          isSuccess: ok,
          isError:   !ok,
        );
      }
    } else {
      if (mounted) {
        showArgonSnackbar(context, '✅ Note sauvegardée', isSuccess: true);
      }
    }

    if (mounted) {
      Navigator.pop(context);
      widget.onSaved();
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenW  = MediaQuery.of(context).size.width;
    final isWide   = screenW > 600;
    final padH     = isWide ? 32.0 : 20.0;
    final fontSize = isWide ? 14.0 : 13.0;
    final isEdit   = widget.note != null;
    final rappelPasse = _dateRappel != null &&
        _dateRappel!.isBefore(DateTime.now());

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      maxChildSize:     0.95,
      minChildSize:     0.5,
      builder: (_, ctrl) => Container(
        decoration: const BoxDecoration(
          color:        Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            // Handle
            Container(
              margin: const EdgeInsets.only(top: 12, bottom: 4),
              width: 40, height: 4,
              decoration: BoxDecoration(
                color:        ArgonColors.light,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Header
            Padding(
              padding: EdgeInsets.symmetric(
                  horizontal: padH, vertical: 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color:        ArgonColors.primary
                          .withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      isEdit
                          ? Icons.edit_note_rounded
                          : Icons.sticky_note_2_rounded,
                      color: ArgonColors.primary,
                      size:  isWide ? 24 : 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      isEdit ? 'Modifier la note' : 'Nouvelle note',
                      style: ArgonTextStyles.heading2
                          .copyWith(fontSize: isWide ? 18 : 16),
                    ),
                  ),
                  // Bouton tester
                  TextButton.icon(
                    onPressed: _testEnvoi ? null : _testerNotification,
                    icon: _testEnvoi
                        ? const SizedBox(
                        width: 14, height: 14,
                        child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: ArgonColors.primary))
                        : const Icon(Icons.notifications_active_rounded,
                        size: 16, color: ArgonColors.primary),
                    label: const Text('Tester',
                        style: TextStyle(
                            color: ArgonColors.primary, fontSize: 12)),
                  ),
                  IconButton(
                    icon:      const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  controller: ctrl,
                  padding: EdgeInsets.symmetric(
                      horizontal: padH, vertical: 16),
                  children: [
                    // Titre
                    TextFormField(
                      controller: _titreCtrl,
                      style: TextStyle(
                          fontSize:   fontSize + 1,
                          fontWeight: FontWeight.w500),
                      validator: (v) => (v == null || v.isEmpty)
                          ? 'Le titre est requis'
                          : null,
                      decoration: const InputDecoration(
                        labelText:  'Titre *',
                        hintText:   'Ex: Appeler fournisseur...',
                        isDense:    true,
                        prefixIcon: Icon(Icons.title_rounded,
                            color: ArgonColors.primary, size: 20),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Contenu
                    TextFormField(
                      controller: _contenuCtrl,
                      maxLines:   isWide ? 6 : 4,
                      style:      TextStyle(fontSize: fontSize),
                      decoration: const InputDecoration(
                        labelText:          'Contenu (optionnel)',
                        hintText:           'Détails de la note...',
                        alignLabelWithHint: true,
                        isDense:            true,
                        prefixIcon: Icon(Icons.notes_rounded,
                            color: ArgonColors.secondary, size: 20),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Section rappel
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color:        ArgonColors.primary
                            .withValues(alpha: 0.03),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: ArgonColors.primary
                                .withValues(alpha: 0.15)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            const Icon(Icons.alarm_rounded,
                                color: ArgonColors.primary, size: 18),
                            const SizedBox(width: 8),
                            Text('Rappel / Notification',
                                style: TextStyle(
                                  color:      ArgonColors.primary,
                                  fontWeight: FontWeight.w600,
                                  fontSize:   fontSize,
                                )),
                          ]),
                          const SizedBox(height: 12),

                          if (_dateRappel != null) ...[
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: rappelPasse
                                    ? ArgonColors.danger
                                    .withValues(alpha: 0.08)
                                    : ArgonColors.success
                                    .withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: rappelPasse
                                      ? ArgonColors.danger
                                      .withValues(alpha: 0.3)
                                      : ArgonColors.success
                                      .withValues(alpha: 0.3),
                                ),
                              ),
                              child: Row(children: [
                                Icon(
                                  rappelPasse
                                      ? Icons.alarm_off_rounded
                                      : Icons.alarm_on_rounded,
                                  color: rappelPasse
                                      ? ArgonColors.danger
                                      : ArgonColors.success,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        rappelPasse
                                            ? '⚠️ Date passée'
                                            : '✅ Rappel planifié',
                                        style: TextStyle(
                                          color: rappelPasse
                                              ? ArgonColors.danger
                                              : ArgonColors.success,
                                          fontWeight: FontWeight.w600,
                                          fontSize:   12,
                                        ),
                                      ),
                                      Text(
                                        widget.dateFmt
                                            .format(_dateRappel!),
                                        style: TextStyle(
                                          color: rappelPasse
                                              ? ArgonColors.danger
                                              : ArgonColors.success,
                                          fontSize:   13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () =>
                                      setState(() => _dateRappel = null),
                                  child: const Icon(Icons.close_rounded,
                                      color: ArgonColors.secondary,
                                      size: 18),
                                ),
                              ]),
                            ),
                            const SizedBox(height: 10),
                          ],

                          // Bouton choisir date
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: _choisirDateRappel,
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(
                                    color: ArgonColors.primary),
                                shape: RoundedRectangleBorder(
                                    borderRadius:
                                    BorderRadius.circular(8)),
                                padding: EdgeInsets.symmetric(
                                    vertical: isWide ? 12 : 10),
                              ),
                              icon: const Icon(
                                  Icons.calendar_today_rounded,
                                  color: ArgonColors.primary,
                                  size: 16),
                              label: Text(
                                _dateRappel == null
                                    ? 'Choisir date & heure'
                                    : 'Modifier la date',
                                style: const TextStyle(
                                    color:    ArgonColors.primary,
                                    fontSize: 12),
                              ),
                            ),
                          ),

                          if (rappelPasse) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color:        ArgonColors.warning
                                    .withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Row(children: [
                                Icon(Icons.info_outline_rounded,
                                    color: ArgonColors.warning, size: 14),
                                SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'Date dans le passé — choisissez '
                                        'une date future pour recevoir '
                                        'la notification.',
                                    style: TextStyle(
                                        color:    ArgonColors.warning,
                                        fontSize: 11),
                                  ),
                                ),
                              ]),
                            ),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    SizedBox(
                      height: isWide ? 52 : 48,
                      child: ElevatedButton.icon(
                        onPressed: _saving ? null : _save,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: ArgonColors.primary,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                        icon: _saving
                            ? const SizedBox(
                            width: 18, height: 18,
                            child: CircularProgressIndicator(
                                color:       Colors.white,
                                strokeWidth: 2))
                            : const Icon(Icons.save_rounded,
                            color: Colors.white),
                        label: Text(
                          isEdit ? 'Modifier' : 'Enregistrer',
                          style: TextStyle(
                            color:      Colors.white,
                            fontSize:   isWide ? 15 : 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}