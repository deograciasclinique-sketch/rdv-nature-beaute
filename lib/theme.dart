import 'package:flutter/material.dart';

class C {
  static const primary = Color(0xFF7A1E5A);
  static const primaryDark = Color(0xFF5A1342);
  static const accent = Color(0xFFE8A33D);
  static const pink = Color(0xFFF7E1EE);
  static const bg = Color(0xFFFBF6F9);
  static const text = Color(0xFF2B1B26);
  static const muted = Color(0xFF7D6B77);
  static const border = Color(0xFFEADCE4);
  static const success = Color(0xFF2E8B57);
  static const danger = Color(0xFFC0392B);
  static const warning = Color(0xFFD68910);
  static const info = Color(0xFF2E86C1);
  static const rose = Color(0xFFC2185B);
  static const gold = Color(0xFFF2B544);

  /// Dégradé de la marque (prune → framboise), pour les en-têtes.
  static const brand = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF4A0F38), Color(0xFF7A1E5A), Color(0xFFB0306E)],
  );

  /// Dégradé doré, pour les boutons « accent ».
  static const goldGrad = LinearGradient(colors: [Color(0xFFF2B544), Color(0xFFE08A2E)]);

  static const shadow = [BoxShadow(color: Color(0x1A4A0F38), blurRadius: 18, offset: Offset(0, 6))];
}

const String appName = 'Belle & Fière';
const int subscriptionPrice = 2500; // F CFA par mois
const int trialDays = 14;
const String webAppUrl = 'https://deograciasclinique-sketch.github.io/rdv-nature-beaute';
const String phoneDomain = '@rdvnaturebeaute.app';

/// Abonnement à l'année : 12 mois pour le prix de 10.
const int annualPrice = 25000;

/// Offre de lancement : un salon inscrit avant cette date est gratuit jusqu'à elle.
final DateTime launchOfferUntil = DateTime(2026, 12, 31, 23, 59);

/// Fin de la période gratuite d'un salon qui s'inscrit maintenant :
/// la plus tardive entre « 14 jours » et la fin de l'offre de lancement.
DateTime trialEndFrom(DateTime now) {
  final t = now.add(const Duration(days: trialDays));
  return launchOfferUntil.isAfter(t) ? launchOfferUntil : t;
}

/// Texte de l'essai gratuit, pour l'inscription d'un salon.
String trialLabel() {
  final end = trialEndFrom(DateTime.now());
  final now = DateTime.now();
  if (end.difference(now).inDays > trialDays) return 'Gratuit jusqu\'au ${end.day}/${end.month}';
  return '$trialDays jours gratuits';
}

/// Lien direct du salon : la cliente arrive sur son catalogue, sans compte.
String salonLink(String code) => '$webAppUrl/?code=$code';

/// Prix d'un abonnement de [months] mois.
int priceFor(int months) => months == 12 ? annualPrice : subscriptionPrice * months;

ThemeData buildTheme() {
  final base = ColorScheme.fromSeed(seedColor: C.primary, primary: C.primary, secondary: C.accent, surface: Colors.white);
  return ThemeData(
    useMaterial3: true,
    colorScheme: base,
    scaffoldBackgroundColor: C.bg,
    appBarTheme: const AppBarTheme(
      backgroundColor: C.bg,
      surfaceTintColor: Colors.transparent,
      foregroundColor: C.primaryDark,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      centerTitle: false,
      titleTextStyle: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: C.primaryDark, letterSpacing: -0.3),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      shadowColor: const Color(0x334A0F38),
      height: 68,
      indicatorColor: C.primary,
      indicatorShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
            color: s.contains(WidgetState.selected) ? Colors.white : C.muted,
            size: 24,
          )),
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
            fontSize: 11.5,
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w600,
            color: s.contains(WidgetState.selected) ? C.primary : C.muted,
          )),
    ),
    dividerTheme: const DividerThemeData(color: C.border, thickness: 1),
    bottomSheetTheme: const BottomSheetThemeData(surfaceTintColor: Colors.transparent),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: C.primaryDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: C.primary)),
  );
}
