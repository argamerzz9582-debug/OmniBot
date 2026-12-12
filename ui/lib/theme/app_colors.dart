import 'package:flutter/material.dart';

/// Legacy color aliases kept source compatible for existing widgets.
///
/// Values are aligned with the brand tokens sampled from the approved O
/// reference. New UI should resolve theme-aware colors through
/// `context.omniPalette` instead of these constants.
class AppColors {
  // Brand family.
  static const Color primaryBlue = Color(0xFF57479F);
  static const Color onBrandPrimary = Color(0xFFFFFFFF);
  static const Color primaryBlue03 = Color(0x1457479F);
  static const Color gradientAux = Color(0xFF8C7AE0);
  static const Color iconPrimary = Color(0xFF171223);
  static const Color buttonPrimary = Color(0xFF57479F);
  static const Color buttonSmall = Color(0xFFF1EDF8);

  // Accent hues.
  static const Color ipBluePurple = Color(0xFF8C7AE0);
  static const Color ipBlueGreen = Color(0xFFD75465);

  // Semantic alerts.
  static const Color alertRed = Color(0xFFB02F44);
  static const Color linkBlue = Color(0xFF57479F);

  // Text scale.
  static const Color text90 = Color(0xE5000000);
  static const Color text10 = Color(0x1A000000);
  static const Color text05 = Color(0x0C000000);
  static const Color text03 = Color(0x08000000);

  static const Color text = Color(0xFF171223);
  static const Color text70 = Color(0xB2171223);
  static const Color text50 = Color(0x80171223);
  static const Color text20 = Color(0x33171223);

  // Borders.
  static const Color borderStandard = Color(0x1A171223);

  // Text on brand surfaces.
  static const Color buttonText100 = Color(0xFFFFFFFF);
  static const Color buttonText90 = Color(0xE5FFFFFF);
  static const Color buttonText50 = Color(0x80FFFFFF);

  static const Color fillStandardSecondary = Color(0x1A171223);

  // Solid fills.
  static const Color solid20Black = Color(0xFFCFC5E3);

  // Backgrounds.
  static const Color white = Colors.white;
  static const Color background = Color(0xFFF7F5FB);

  // Brand gradient (violet into lavender, from the reference mark).
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primaryBlue, gradientAux],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static LinearGradient buttonGradient = LinearGradient(
    begin: Alignment(0.47, 0.41),
    end: Alignment(1.08, 1.42),
    colors: [primaryBlue, gradientAux.withValues(alpha: 0.7)],
  );

  static BoxShadow boxShadow = BoxShadow(
    color: Colors.black.withValues(alpha: 0.01),
    blurRadius: 4,
    spreadRadius: 2,
  );
}
