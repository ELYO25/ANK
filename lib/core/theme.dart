import 'package:flutter/material.dart';

class ArgonColors {
  static const Color primary    = Color(0xFF5E72E4);
  static const Color secondary  = Color(0xFF8898AA);
  static const Color success    = Color(0xFF2DCE89);
  static const Color danger     = Color(0xFFF5365C);
  static const Color warning    = Color(0xFFFB6340);
  static const Color info       = Color(0xFF11CDEF);
  static const Color dark       = Color(0xFF212529);
  static const Color light      = Color(0xFFADB5BD);
  static const Color background = Color(0xFFF4F5F7);
  static const Color cardWhite  = Color(0xFFFFFFFF);
  static const Color headerBg   = Color(0xFF172B4D);

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF5E72E4), Color(0xFF825EE4)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const LinearGradient successGradient = LinearGradient(
    colors: [Color(0xFF2DCE89), Color(0xFF2DCECC)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const LinearGradient dangerGradient = LinearGradient(
    colors: [Color(0xFFF5365C), Color(0xFFF56036)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const LinearGradient warningGradient = LinearGradient(
    colors: [Color(0xFFFB6340), Color(0xFFFBB140)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const LinearGradient infoGradient = LinearGradient(
    colors: [Color(0xFF11CDEF), Color(0xFF1171EF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

class ArgonTheme {
  static ThemeData get lightTheme => ThemeData(
    useMaterial3: true,
    fontFamily: 'Roboto',
    scaffoldBackgroundColor: ArgonColors.background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: ArgonColors.primary,
      primary:   ArgonColors.primary,
      secondary: ArgonColors.secondary,
      surface:   ArgonColors.cardWhite,
      error:     ArgonColors.danger,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: ArgonColors.headerBg,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontSize: 18,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
      ),
    ),
    // ✅ CardTheme → CardThemeData
    cardTheme: CardThemeData(
      color: ArgonColors.cardWhite,
      elevation: 4,
      shadowColor: Colors.black.withOpacity(0.1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: ArgonColors.primary,
        foregroundColor: Colors.white,
        elevation: 2,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: ArgonColors.light, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: ArgonColors.light.withOpacity(0.5), width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: ArgonColors.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: ArgonColors.danger, width: 1),
      ),
      labelStyle: const TextStyle(color: ArgonColors.secondary, fontSize: 14),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: ArgonColors.primary,
      foregroundColor: Colors.white,
      elevation: 4,
    ),
    drawerTheme: const DrawerThemeData(
      backgroundColor: ArgonColors.headerBg,
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: Colors.white,
      selectedItemColor: ArgonColors.primary,
      unselectedItemColor: ArgonColors.secondary,
      elevation: 8,
      type: BottomNavigationBarType.fixed,
      selectedLabelStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
      unselectedLabelStyle: TextStyle(fontSize: 11),
    ),
    dividerTheme: DividerThemeData(
      color: ArgonColors.light.withOpacity(0.3),
      thickness: 1,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: ArgonColors.primary.withOpacity(0.1),
      labelStyle: const TextStyle(color: ArgonColors.primary, fontSize: 12),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
  );
}

class ArgonTextStyles {
  static const TextStyle heading1 = TextStyle(
    fontSize: 24, fontWeight: FontWeight.w700, color: ArgonColors.dark,
  );
  static const TextStyle heading2 = TextStyle(
    fontSize: 20, fontWeight: FontWeight.w600, color: ArgonColors.dark,
  );
  static const TextStyle heading3 = TextStyle(
    fontSize: 16, fontWeight: FontWeight.w600, color: ArgonColors.dark,
  );
  static const TextStyle body = TextStyle(
    fontSize: 14, fontWeight: FontWeight.w400, color: ArgonColors.secondary,
  );
  static const TextStyle caption = TextStyle(
    fontSize: 12, fontWeight: FontWeight.w400, color: ArgonColors.light,
  );
  static const TextStyle label = TextStyle(
    fontSize: 12, fontWeight: FontWeight.w600,
    color: ArgonColors.secondary, letterSpacing: 0.5,
  );
}