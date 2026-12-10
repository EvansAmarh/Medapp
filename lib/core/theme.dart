import 'package:flutter/material.dart';

import '../models/verification.dart';

/// Colours for verification outcomes, tuned separately for light and dark.
@immutable
class StatusColors extends ThemeExtension<StatusColors> {
  const StatusColors({
    required this.success,
    required this.warning,
    required this.danger,
    required this.suspicious,
    required this.neutral,
  });

  final Color success;
  final Color warning;
  final Color danger;
  final Color suspicious;
  final Color neutral;

  static const light = StatusColors(
    success: Color(0xFF2E7D32),
    warning: Color(0xFFB45F06),
    danger: Color(0xFFC62828),
    // Darker than Material deep orange 800 so white text on it passes
    // WCAG AA (about 5.6:1; #D84315 was about 4.45:1).
    suspicious: Color(0xFFBF360C),
    neutral: Color(0xFF5F6368),
  );

  static const dark = StatusColors(
    success: Color(0xFF81C784),
    warning: Color(0xFFFFB74D),
    danger: Color(0xFFEF9A9A),
    suspicious: Color(0xFFFFAB91),
    neutral: Color(0xFFBDC1C6),
  );

  static StatusColors of(BuildContext context) =>
      Theme.of(context).extension<StatusColors>() ?? light;

  Color forStatus(VerificationStatus status) {
    switch (status) {
      case VerificationStatus.genuine:
        return success;
      case VerificationStatus.expired:
        return warning;
      case VerificationStatus.suspicious:
        return suspicious;
      case VerificationStatus.notFound:
      case VerificationStatus.recalled:
        return danger;
      case VerificationStatus.invalid:
        return neutral;
    }
  }

  @override
  StatusColors copyWith({
    Color? success,
    Color? warning,
    Color? danger,
    Color? suspicious,
    Color? neutral,
  }) {
    return StatusColors(
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      suspicious: suspicious ?? this.suspicious,
      neutral: neutral ?? this.neutral,
    );
  }

  @override
  StatusColors lerp(ThemeExtension<StatusColors>? other, double t) {
    if (other is! StatusColors) return this;
    return StatusColors(
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      suspicious: Color.lerp(suspicious, other.suspicious, t)!,
      neutral: Color.lerp(neutral, other.neutral, t)!,
    );
  }
}

/// Spacing and radius scale. Use these rather than arbitrary numbers.
class Insets {
  Insets._();
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double radius = 16;
}

class AppTheme {
  AppTheme._();

  /// The original app's dark green, kept as the brand colour.
  static const Color brand = Color(0xFF1B5E20);

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: brand,
      brightness: brightness,
    );
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Insets.radius),
    );
    const buttonText = TextStyle(fontSize: 16, fontWeight: FontWeight.w600);

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      extensions: [
        brightness == Brightness.light ? StatusColors.light : StatusColors.dark,
      ],
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }
}

/// Standard text field decoration, so every form looks the same.
InputDecoration fieldDecoration(
  BuildContext context, {
  required String label,
  IconData? icon,
  String? hint,
  String? helper,
  Widget? suffix,
}) {
  final scheme = Theme.of(context).colorScheme;
  final radius = BorderRadius.circular(Insets.radius);
  return InputDecoration(
    labelText: label,
    hintText: hint,
    helperText: helper,
    helperMaxLines: 3,
    prefixIcon: icon == null ? null : Icon(icon),
    suffixIcon: suffix,
    filled: true,
    fillColor: scheme.surfaceContainerHighest,
    border: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide.none),
    enabledBorder:
        OutlineInputBorder(borderRadius: radius, borderSide: BorderSide.none),
    focusedBorder: OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: scheme.primary, width: 2),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: scheme.error),
    ),
  );
}
