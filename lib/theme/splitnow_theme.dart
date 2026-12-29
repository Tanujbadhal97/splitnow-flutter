import 'package:flutter/material.dart';

class SplitNowColors {
  static const Color bg = Color(0xFF0F111A);
  static const Color surface = Color(0xFF171A27);
  static const Color surface2 = Color(0xFF1E2233);
  static const Color border = Color(0xFF282D42);
  static const Color primary = Color(0xFF7C5CFF);
  static const Color primaryLight = Color(0xFF9B82FF);
  static const Color amber = Color(0xFFFF8A4C);
  static const Color mint = Color(0xFF2DD4A8);
  static const Color danger = Color(0xFFFF6B6B);
  static const Color text = Color(0xFFF3F4F9);
  static const Color muted = Color(0xFF9AA3BC);

  static const List<Color> chartPalette = [
    Color(0xFF7C5CFF),
    Color(0xFFFF8A4C),
    Color(0xFF2DD4A8),
    Color(0xFF38BDF8),
    Color(0xFFC084FC),
    Color(0xFFF59E0B),
    Color(0xFFEC4899),
    Color(0xFF60A5FA),
  ];

  static Color parseHex(String hex, [Color fallback = primary]) {
    final clean = hex.replaceAll('#', '').trim();
    if (clean.length == 6) {
      final parsed = int.tryParse('FF$clean', radix: 16);
      if (parsed != null) return Color(parsed);
    }
    return fallback;
  }
}

ThemeData buildSplitNowTheme() {
  const scheme = ColorScheme.dark(
    primary: SplitNowColors.primary,
    secondary: SplitNowColors.mint,
    tertiary: SplitNowColors.amber,
    surface: SplitNowColors.surface,
    error: SplitNowColors.danger,
    onPrimary: Colors.white,
    onSecondary: Color(0xFF09221B),
    onSurface: SplitNowColors.text,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: SplitNowColors.bg,
    canvasColor: SplitNowColors.bg,
    cardTheme: CardThemeData(
      color: SplitNowColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: SplitNowColors.border),
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: SplitNowColors.bg,
      foregroundColor: SplitNowColors.text,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: SplitNowColors.text,
        fontSize: 19,
        fontWeight: FontWeight.w800,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: SplitNowColors.bg,
      hintStyle: const TextStyle(color: SplitNowColors.muted, fontSize: 14),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: SplitNowColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: SplitNowColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: SplitNowColors.primary, width: 1.5),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: SplitNowColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: SplitNowColors.text,
        side: const BorderSide(color: SplitNowColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: SplitNowColors.border,
      thickness: 1,
      space: 1,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: SplitNowColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: SplitNowColors.surface2,
      contentTextStyle: const TextStyle(color: SplitNowColors.text, fontWeight: FontWeight.w600),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: SplitNowColors.border),
      ),
      behavior: SnackBarBehavior.floating,
    ),
  );
}

class SplitNowLogo extends StatelessWidget {
  final double size;
  const SplitNowLogo({super.key, this.size = 64});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF16192A),
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(color: SplitNowColors.primary.withValues(alpha: 0.45), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: SplitNowColors.primary.withValues(alpha: 0.28),
            blurRadius: size * 0.45,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: CustomPaint(painter: _SplitPillPainter()),
    );
  }
}

class _SplitPillPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    canvas.save();
    canvas.translate(w * 0.5, h * 0.5);
    canvas.rotate(-0.785398); // -45 deg

    final violetPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF7C5CFF), Color(0xFFB57CFF)],
      ).createShader(Rect.fromLTWH(-w * 0.34, -h * 0.14, w * 0.38, h * 0.28));
    final amberPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFFB155), Color(0xFFFF6F4C)],
      ).createShader(Rect.fromLTWH(-w * 0.04, -h * 0.14, w * 0.38, h * 0.28));

    final leftRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(-w * 0.30, -h * 0.14, w * 0.30, h * 0.21),
      Radius.circular(w * 0.09),
    );
    final rightRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.02, -h * 0.07, w * 0.30, h * 0.21),
      Radius.circular(w * 0.09),
    );

    canvas.drawRRect(leftRect, violetPaint);
    canvas.drawRRect(rightRect, amberPaint);

    // Center aqua-mint split dot
    canvas.drawCircle(
      Offset(w * 0.01, 0),
      w * 0.068,
      Paint()..color = const Color(0xFF16192A),
    );
    canvas.drawCircle(
      Offset(w * 0.01, 0),
      w * 0.042,
      Paint()..color = SplitNowColors.mint,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class GroupTileIcon extends StatelessWidget {
  final String theme;
  final double size;
  const GroupTileIcon({super.key, required this.theme, this.size = 50});

  @override
  Widget build(BuildContext context) {
    final (colors, icon) = switch (theme) {
      'trip' => ([const Color(0xFF5B3DF5), const Color(0xFFC04DFF)], Icons.flight_takeoff_rounded),
      'home' => ([const Color(0xFF0284C7), const Color(0xFF7C5CFF)], Icons.home_rounded),
      'party' => ([const Color(0xFFFFB155), const Color(0xFFFF6F4C)], Icons.celebration_rounded),
      'food' => ([const Color(0xFFEC4899), const Color(0xFFFF8A4C)], Icons.restaurant_rounded),
      'road' => ([const Color(0xFF0EA5E9), const Color(0xFF2DD4A8)], Icons.directions_car_rounded),
      _ => ([const Color(0xFF5B3DF5), const Color(0xFF2DD4A8)], Icons.receipt_long_rounded),
    };
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icon, color: Colors.white, size: size * 0.5),
    );
  }
}

class MemberAvatar extends StatelessWidget {
  final String name;
  final String colorHex;
  final double radius;
  const MemberAvatar({
    super.key,
    required this.name,
    required this.colorHex,
    this.radius = 18,
  });

  @override
  Widget build(BuildContext context) {
    final bg = SplitNowColors.parseHex(colorHex);
    final letter = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    return CircleAvatar(
      radius: radius,
      backgroundColor: bg.withValues(alpha: 0.22),
      child: Text(
        letter,
        style: TextStyle(
          color: Color.lerp(bg, Colors.white, 0.35),
          fontWeight: FontWeight.w800,
          fontSize: radius * 0.78,
        ),
      ),
    );
  }
}
