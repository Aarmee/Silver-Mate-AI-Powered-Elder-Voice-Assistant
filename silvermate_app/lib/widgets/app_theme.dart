import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  SILVER-MATE  ·  Design System  v3
//  White + Teal — calm, accessible, elderly-friendly
// ─────────────────────────────────────────────────────────────────────────────

class AppColors {
  // ── Core palette ──────────────────────────────────────────────────────────
  static const white      = Color(0xFFFFFFFF);
  static const bg         = Color(0xFFF8FFFE);   // near-white with teal tint
  static const surface0   = Color(0xFFFFFFFF);
  static const surface1   = Color(0xFFF0FDFB);   // very light teal surface
  static const surface2   = Color(0xFFE0F7F4);
  static const surface3   = Color(0xFFCCF2ED);

  // ── Teal brand ────────────────────────────────────────────────────────────
  static const teal       = Color(0xFF14B8A6);   // primary
  static const tealDark   = Color(0xFF0D9488);
  static const tealLight  = Color(0xFF5EEAD4);
  static const tealXLight = Color(0xFFCCFBF1);
  static const tealGlow   = Color(0xFF99F6E4);

  // ── Accent ────────────────────────────────────────────────────────────────
  static const green      = Color(0xFF10B981);
  static const greenLight = Color(0xFFD1FAE5);
  static const rose       = Color(0xFFEF4444);
  static const roseLight  = Color(0xFFFEE2E2);
  static const amber      = Color(0xFFF59E0B);
  static const amberLight = Color(0xFFFEF3C7);
  static const amberLt    = Color(0xFFFCD34D);

  // ── Text ──────────────────────────────────────────────────────────────────
  static const textHi     = Color(0xFF0F172A);   // near-black — high contrast
  static const textMd     = Color(0xFF475569);   // medium grey
  static const textLo     = Color(0xFF94A3B8);   // hint / disabled
  static const textTeal   = Color(0xFF0D9488);

  // ── Borders ───────────────────────────────────────────────────────────────
  static const border     = Color(0xFFE2E8F0);
  static const borderTeal = Color(0xFF99F6E4);

  // ── Legacy aliases (keep existing code compiling) ─────────────────────────
  static const bg0        = bg;
  static const bg1        = surface0;
  static const bg2        = surface1;
  static const bg3        = surface2;
  static const violet     = teal;
  static const violetMd   = tealDark;
  static const violetLt   = teal;
  static const violetXl   = tealLight;
  static const violetX    = tealLight;
  static const amberDark  = Color(0xFFD97706);
  static const greenDark  = Color(0xFF059669);
  static const roseDark   = Color(0xFFDC2626);
  static const textAmber  = amberLt;
  static const borderMd   = borderTeal;
  static const surface4   = surface3;
}

class AppGradients {
  static const teal = LinearGradient(
    colors: [Color(0xFF14B8A6), Color(0xFF0D9488)],
    begin: Alignment.topLeft, end: Alignment.bottomRight);

  static const tealSoft = LinearGradient(
    colors: [Color(0xFFF0FDFB), Color(0xFFCCFBF1)],
    begin: Alignment.topLeft, end: Alignment.bottomRight);

  static const tealHero = LinearGradient(
    colors: [Color(0xFF0D9488), Color(0xFF14B8A6), Color(0xFF5EEAD4)],
    begin: Alignment.topLeft, end: Alignment.bottomRight);

  static const green = LinearGradient(
    colors: [Color(0xFF10B981), Color(0xFF059669)],
    begin: Alignment.topLeft, end: Alignment.bottomRight);

  static const rose = LinearGradient(
    colors: [Color(0xFFEF4444), Color(0xFFDC2626)],
    begin: Alignment.topLeft, end: Alignment.bottomRight);

  static const amber = LinearGradient(
    colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
    begin: Alignment.topLeft, end: Alignment.bottomRight);

  static const bg = LinearGradient(
    colors: [Color(0xFFF8FFFE), Color(0xFFF0FDFB)],
    begin: Alignment.topCenter, end: Alignment.bottomCenter);

  // Legacy aliases
  static const violet = teal;
  static const card1  = tealSoft;
  static const card2  = tealSoft;
}

class AppTheme {
  static ThemeData get theme => ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.bg,
    fontFamily: 'Nunito',
    colorScheme: ColorScheme.light(
      primary:    AppColors.teal,
      secondary:  AppColors.green,
      surface:    AppColors.surface0,
      background: AppColors.bg,
      error:      AppColors.rose,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: AppColors.textHi,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
      titleTextStyle: TextStyle(
        color: AppColors.textHi,
        fontSize: 20,
        fontWeight: FontWeight.w800,
        fontFamily: 'Nunito',
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.teal,
        foregroundColor: Colors.white,
        minimumSize: const Size(double.infinity, 58),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(
          fontSize: 18, fontWeight: FontWeight.w800, fontFamily: 'Nunito'),
        elevation: 0,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface0,
      labelStyle: const TextStyle(color: AppColors.textMd, fontSize: 16),
      hintStyle:  const TextStyle(color: AppColors.textLo, fontSize: 16),
      prefixIconColor: AppColors.teal,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.border)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.border)),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.teal, width: 2)),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.rose)),
    ),
  );
}

// ─── Reusable Widgets ─────────────────────────────────────────────────────────

/// Large teal primary button
class SmPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool loading;
  final IconData? icon;
  final double height;

  const SmPrimaryButton({
    super.key, required this.label, this.onTap,
    this.loading = false, this.icon, this.height = 62,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: loading ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        height: height,
        decoration: BoxDecoration(
          gradient: loading
            ? const LinearGradient(colors: [Color(0xFF94A3B8), Color(0xFF94A3B8)])
            : AppGradients.teal,
          borderRadius: BorderRadius.circular(18),
          boxShadow: loading ? [] : [
            BoxShadow(
              color: AppColors.teal.withOpacity(0.35),
              blurRadius: 20, offset: const Offset(0, 8)),
          ],
        ),
        child: Center(
          child: loading
            ? const SizedBox(width: 26, height: 26,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
            : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                if (icon != null) ...[
                  Icon(icon, color: Colors.white, size: 22),
                  const SizedBox(width: 10),
                ],
                Text(label, style: const TextStyle(
                  color: Colors.white, fontSize: 19,
                  fontWeight: FontWeight.w800, letterSpacing: 0.3)),
              ]),
        ),
      ),
    );
  }
}

/// Secondary outlined button
class SmSecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final IconData? icon;

  const SmSecondaryButton({super.key, required this.label, this.onTap, this.icon});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      height: 58,
      decoration: BoxDecoration(
        color: AppColors.surface0,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.teal, width: 1.5)),
      child: Center(child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        if (icon != null) ...[Icon(icon, color: AppColors.teal, size: 20), const SizedBox(width: 8)],
        Text(label, style: const TextStyle(
          color: AppColors.teal, fontSize: 17, fontWeight: FontWeight.w700)),
      ])),
    ),
  );
}

/// Elder-friendly input field
class SmField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool obscure;
  final TextInputType? keyboardType;
  final String? hint;
  final Widget? suffix;
  final void Function(String)? onSubmitted;

  const SmField({
    super.key, required this.controller, required this.label,
    required this.icon, this.obscure = false, this.keyboardType,
    this.hint, this.suffix, this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller, obscureText: obscure, keyboardType: keyboardType,
    style: const TextStyle(color: AppColors.textHi, fontSize: 17, fontWeight: FontWeight.w600),
    onSubmitted: onSubmitted,
    decoration: InputDecoration(
      labelText: label, hintText: hint,
      prefixIcon: Icon(icon, color: AppColors.teal, size: 22),
      suffixIcon: suffix,
    ),
  );
}

/// Glassmorphism-style card (white with soft teal border)
class SmCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;
  final Gradient? gradient;
  final Color? borderColor;
  final double radius;
  final List<BoxShadow>? shadows;

  const SmCard({
    super.key, required this.child, this.padding, this.gradient,
    this.borderColor, this.radius = 20, this.shadows,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: padding ?? const EdgeInsets.all(20),
    decoration: BoxDecoration(
      gradient: gradient ?? const LinearGradient(
        colors: [AppColors.surface0, AppColors.surface1],
        begin: Alignment.topLeft, end: Alignment.bottomRight),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor ?? AppColors.borderTeal, width: 1),
      boxShadow: shadows ?? [
        BoxShadow(
          color: AppColors.teal.withOpacity(0.08),
          blurRadius: 16, offset: const Offset(0, 6)),
      ],
    ),
    child: child,
  );
}

/// Error banner
class SmErrorBanner extends StatelessWidget {
  final String message;
  const SmErrorBanner(this.message, {super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
    decoration: BoxDecoration(
      color: AppColors.roseLight,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.rose.withOpacity(0.4))),
    child: Row(children: [
      const Icon(Icons.error_outline_rounded, color: AppColors.rose, size: 20),
      const SizedBox(width: 10),
      Expanded(child: Text(message,
        style: const TextStyle(color: AppColors.rose, fontSize: 14, height: 1.4))),
    ]),
  );
}

/// Section label
class SmSectionLabel extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SmSectionLabel(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(text.toUpperCase(), style: const TextStyle(
        color: AppColors.tealDark, fontSize: 12,
        fontWeight: FontWeight.w800, letterSpacing: 1.6)),
      if (trailing != null) trailing!,
    ]),
  );
}

/// Pill badge
class SmBadge extends StatelessWidget {
  final String label;
  final Color color;
  final Color bgColor;
  const SmBadge(this.label, {super.key,
    this.color = AppColors.teal, this.bgColor = AppColors.tealXLight});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
    decoration: BoxDecoration(
      color: bgColor, borderRadius: BorderRadius.circular(30),
      border: Border.all(color: color.withOpacity(0.4))),
    child: Text(label, style: TextStyle(
      color: color, fontSize: 12, fontWeight: FontWeight.w700)),
  );
}

/// Bottom nav bar
class SmBottomNav extends StatelessWidget {
  final int current;
  final void Function(int) onTap;

  const SmBottomNav({super.key, required this.current, required this.onTap});

  static const _items = [
    (Icons.check_circle_rounded,     Icons.check_circle_outline_rounded, 'Today'),
    (Icons.grid_view_rounded,        Icons.grid_view_outlined,           'Home'),
    (Icons.person_rounded,           Icons.person_outline_rounded,       'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 72,
      decoration: BoxDecoration(
        color: AppColors.surface0,
        border: const Border(top: BorderSide(color: AppColors.border, width: 1)),
        boxShadow: [
          BoxShadow(
            color: AppColors.teal.withOpacity(0.08),
            blurRadius: 20, offset: const Offset(0, -4)),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(_items.length, (i) {
          final selected = current == i;
          return GestureDetector(
            onTap: () => onTap(i),
            behavior: HitTestBehavior.opaque,
            child: SizedBox(
              width: 80,
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color: selected ? AppColors.teal.withOpacity(0.12) : Colors.transparent,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Icon(
                    selected ? _items[i].$1 : _items[i].$2,
                    color: selected ? AppColors.teal : AppColors.textLo,
                    size: 26),
                ),
                const SizedBox(height: 2),
                Text(_items[i].$3, style: TextStyle(
                  color: selected ? AppColors.teal : AppColors.textLo,
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500)),
              ]),
            ),
          );
        }),
      ),
    );
  }
}
