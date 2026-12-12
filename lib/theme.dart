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
}

const String appName = 'RDV NATURE ET BEAUTÉ';
const int subscriptionPrice = 2500; // F CFA par mois
const int trialDays = 14;
const String webAppUrl = 'https://rdv-nature-et-beaute.netlify.app';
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
String salonLink(String code) => '$webAppUrl/?salon=$code';

/// Prix d'un abonnement de [months] mois.
int priceFor(int months) => months == 12 ? annualPrice : subscriptionPrice * months;

ThemeData buildTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: C.primary, primary: C.primary, secondary: C.accent),
    scaffoldBackgroundColor: C.bg,
    appBarTheme: const AppBarTheme(
      backgroundColor: C.primary,
      foregroundColor: Colors.white,
      centerTitle: false,
      titleTextStyle: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: Colors.white),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: C.pink,
      labelTextStyle: WidgetStateProperty.all(const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
