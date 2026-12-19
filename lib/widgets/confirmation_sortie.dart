import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';
import 'argon_card.dart';

class ConfirmationSortie extends StatefulWidget {
  final Widget child;

  const ConfirmationSortie({super.key, required this.child});

  @override
  State<ConfirmationSortie> createState() => _ConfirmationSortieState();
}

class _ConfirmationSortieState extends State<ConfirmationSortie> {
  bool _dialogueOuvert = false;

  Future<void> _confirmerSortie() async {
    if (_dialogueOuvert) return;
    _dialogueOuvert = true;
    try {
      final confirmer = await showArgonConfirm(
        context,
        title: 'Quitter l’application ?',
        message: 'Les modifications non enregistrées pourraient être perdues.',
        confirmLabel: 'Quitter',
        confirmColor: ArgonColors.primary,
      );
      if (confirmer == true && mounted) await SystemNavigator.pop();
    } finally {
      _dialogueOuvert = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final route = ModalRoute.of(context);
    final estRacine = route?.isFirst ?? false;
    return PopScope<Object?>(
      canPop: !estRacine,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop || !estRacine) return;
        if (route?.willHandlePopInternally == true) {
          Navigator.of(context).pop();
        } else {
          _confirmerSortie();
        }
      },
      child: widget.child,
    );
  }
}
