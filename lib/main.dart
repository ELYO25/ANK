import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'core/theme.dart';
import 'core/database.dart';
import 'services/notification_service.dart';
import 'screens/home_screen.dart';
import 'widgets/confirmation_sortie.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr_FR', null);
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  // ✅ Init DB sans supprimer les données
  await DatabaseHelper.instance.database;
  // ✅ Init notifications
  await NotificationService.instance.init();

  runApp(const AnkApp());
}

class AnkApp extends StatelessWidget {
  const AnkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title:                      'ANK Gestion',
      debugShowCheckedModeBanner: false,
      theme:                      ArgonTheme.lightTheme,
      home:                       const ConfirmationSortie(child: HomeScreen()),
    );
  }
}