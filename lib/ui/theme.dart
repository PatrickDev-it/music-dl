import 'package:flutter/material.dart';

/// Token di colore, chiaro e scuro: nessun hex fuori da qui. Bianco o nero puro
/// come fondo, grigi neutri per campi e superfici, un solo rosso riservato a ciò
/// che è attivo o selezionato. Il colore lo portano le copertine.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.bg,
    required this.surface,
    required this.surfaceHigh,
    required this.floating,
    required this.hairline,
    required this.track,
    required this.text,
    required this.textMuted,
    required this.accent,
    required this.onAccent,
    required this.chip,
    required this.onChip,
    required this.chipAccent,
    required this.ink,
    required this.onInk,
    required this.danger,
    required this.shadow,
  });

  final Color bg;
  final Color surface; // campi, righe in rilievo, segnaposto
  final Color surfaceHigh; // sheet, dialoghi, menu
  final Color floating; // pillole galleggianti (con trasparenza: sotto c'è il blur)
  final Color hairline; // filetti: separano, non comunicano
  final Color track; // parte vuota di barre e puntini: un segnale, quindi ≥3:1 su bg
  final Color text;
  final Color textMuted;
  final Color accent; // testo e icone attivi su bg
  final Color onAccent;
  final Color chip; // capsula della tab attiva, disco play/pausa
  final Color onChip; // glifo scuro su chip
  final Color chipAccent; // rosso leggibile su chip
  final Color ink; // pulsanti pieni: nero in chiaro, bianco in scuro
  final Color onInk;
  final Color danger;
  final Color shadow; // ombra delle pillole; trasparente in scuro, dove vale il filetto

  /// Contrasti (WCAG): text su bg 19.7:1, textMuted su bg 5.3:1 e su surface 4.8:1,
  /// accent su bg 5.6:1, chipAccent su chip 4.9:1, track su bg 3.5:1 e su surface 3.2:1.
  static const light = AppPalette(
    bg: Color(0xFFFFFFFF),
    surface: Color(0xFFF3F3F5),
    surfaceHigh: Color(0xFFFFFFFF),
    floating: Color(0xE6FFFFFF),
    hairline: Color(0xFFE4E4E8),
    track: Color(0xFF888890),
    text: Color(0xFF0B0B0D),
    textMuted: Color(0xFF6B6B73),
    accent: Color(0xFFC9231F),
    onAccent: Color(0xFFFFFFFF),
    chip: Color(0xFFF0F0F3),
    onChip: Color(0xFF0B0B0D),
    chipAccent: Color(0xFFC9231F),
    ink: Color(0xFF0B0B0D),
    onInk: Color(0xFFFFFFFF),
    danger: Color(0xFFC62828),
    shadow: Color(0x1F000000),
  );

  /// text su bg 20.1:1, textMuted su bg 9.6:1 e su surfaceHigh 7.0:1, accent su bg 6.9:1 e su surface 5.8:1,
  /// chipAccent su chip (bianco) 5.6:1, track su bg 3.9:1, su surface 3.3:1 e sulla pillola 3.2:1.
  static const dark = AppPalette(
    bg: Color(0xFF000000),
    surface: Color(0xFF181818),
    surfaceHigh: Color(0xFF252525),
    floating: Color(0xE61C1C1C),
    hairline: Color(0xFF2E2E2E),
    track: Color(0xFF6A6A6A),
    text: Color(0xFFFAFAFA),
    textMuted: Color(0xFFAFAFAF),
    accent: Color(0xFFFF5C54),
    onAccent: Color(0xFF000000),
    chip: Color(0xFFFFFFFF),
    onChip: Color(0xFF000000),
    chipAccent: Color(0xFFC9231F),
    ink: Color(0xFFFAFAFA),
    onInk: Color(0xFF000000),
    danger: Color(0xFFF87171),
    shadow: Color(0x00000000),
  );

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(AppPalette? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      bg: mix(bg, other.bg),
      surface: mix(surface, other.surface),
      surfaceHigh: mix(surfaceHigh, other.surfaceHigh),
      floating: mix(floating, other.floating),
      hairline: mix(hairline, other.hairline),
      track: mix(track, other.track),
      text: mix(text, other.text),
      textMuted: mix(textMuted, other.textMuted),
      accent: mix(accent, other.accent),
      onAccent: mix(onAccent, other.onAccent),
      chip: mix(chip, other.chip),
      onChip: mix(onChip, other.onChip),
      chipAccent: mix(chipAccent, other.chipAccent),
      ink: mix(ink, other.ink),
      onInk: mix(onInk, other.onInk),
      danger: mix(danger, other.danger),
      shadow: mix(shadow, other.shadow),
    );
  }
}

extension PaletteContext on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>()!;
}

/// Colori di ciò che sta sopra una foto o una copertina: non cambiano col tema,
/// perché lo sfondo è l'immagine (con una sfumatura scura sotto il testo).
abstract final class OnPhoto {
  static const text = Color(0xFFFFFFFF);
  static const textMuted = Color(0xCCFFFFFF);
  static const clear = Color(0x00000000);
  static const scrim = Color(0xDB000000);
  static const control = Color(0xFFFFFFFF);
  static const onControl = Color(0xFF0B0B0D);
  static const controlShadow = Color(0x40000000);
}

/// Spaziatura su ritmo da 8.
abstract final class Gap {
  static const s = 8.0;
  static const m = 16.0;
  static const l = 24.0;
  static const xl = 32.0;
}

/// Raggi: tutto è molto arrotondato, le pillole sono `pill`.
abstract final class Radii {
  static const cover = 14.0; // copertine nelle righe
  static const tile = 20.0; // copertine negli scaffali, card piccole
  static const card = 28.0; // card in evidenza, player, sheet
  static const pill = 999.0;
}

ThemeData buildTheme(Brightness brightness) {
  final p = brightness == Brightness.dark ? AppPalette.dark : AppPalette.light;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: p.accent,
    onPrimary: p.onAccent,
    secondary: p.ink,
    onSecondary: p.onInk,
    secondaryContainer: p.surface,
    onSecondaryContainer: p.text,
    error: p.danger,
    onError: p.bg,
    surface: p.bg,
    onSurface: p.text,
    onSurfaceVariant: p.textMuted,
    outline: p.hairline,
    outlineVariant: p.hairline,
    surfaceContainerHighest: p.surfaceHigh,
  );
  final base = ThemeData(brightness: brightness, fontFamily: 'Inter');
  const titleStyle = TextStyle(fontFamily: 'Inter', fontSize: 20, fontWeight: FontWeight.w700);
  return base.copyWith(
    colorScheme: scheme,
    scaffoldBackgroundColor: p.bg,
    splashFactory: InkSparkle.splashFactory,
    textTheme: base.textTheme.apply(bodyColor: p.text, displayColor: p.text),
    extensions: [p],
    iconTheme: IconThemeData(color: p.text),
    dividerTheme: DividerThemeData(color: p.hairline, space: 1, thickness: 1),
    sliderTheme: SliderThemeData(
      trackHeight: 4,
      activeTrackColor: p.ink,
      inactiveTrackColor: p.track,
      thumbColor: p.ink,
      overlayColor: p.ink.withValues(alpha: .12),
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
      overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: p.ink,
        foregroundColor: p.onInk,
        minimumSize: const Size(0, 52),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: p.text)),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: Gap.m, vertical: 16),
      hintStyle: TextStyle(color: p.textMuted),
      prefixIconColor: p.text,
      suffixIconColor: p.textMuted,
      border: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(Radii.pill)),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: const BorderRadius.all(Radius.circular(Radii.pill)),
        borderSide: BorderSide(color: p.ink, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: const BorderRadius.all(Radius.circular(Radii.pill)),
        borderSide: BorderSide(color: p.danger, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: const BorderRadius.all(Radius.circular(Radii.pill)),
        borderSide: BorderSide(color: p.danger, width: 1.5),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.surfaceHigh,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: p.hairline,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.card)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.surfaceHigh,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: titleStyle.copyWith(color: p.text),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.card)),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: p.surfaceHigh,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.tile)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: p.ink,
      contentTextStyle: TextStyle(color: p.onInk, fontFamily: 'Inter'),
      shape: const StadiumBorder(),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: p.ink,
      linearTrackColor: p.track,
      circularTrackColor: Colors.transparent,
    ),
  );
}
