import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// ─────────────────────────────────────────────
//  SILVER-MATE  ·  Design System
//  Dark bg · Deep violet surfaces · Amber CTA
// ─────────────────────────────────────────────

class AppColors {
  // Backgrounds
  static const bg        = Color(0xFF0D0B1A);   // almost-black base
  static const surface0  = Color(0xFF120F24);   // card surface
  static const surface1  = Color(0xFF1C1638);   // elevated card
  static const surface2  = Color(0xFF261E4A);   // higher card
  static const surface3  = Color(0xFF32295C);   // top elevation

  // Violet brand
  static const violet    = Color(0xFF7B2FBE);
  static const violetMd  = Color(0xFF9B4DCA);
  static const violetLt  = Color(0xFFB57BFF);
  static const violetXl  = Color(0xFFD4ADFF);

  // Amber / Gold — primary CTA (matches reference)
  static const amber     = Color(0xFFE8A020);
  static const amberLt   = Color(0xFFF5B83D);
  static const amberDark = Color(0xFFB57A10);

  // Status
  static const green     = Color(0xFF22C55E);
  static const greenDark = Color(0xFF166534);
  static const rose      = Color(0xFFF43F5E);
  static const roseDark  = Color(0xFF9F1239);
  static const teal      = Color(0xFF14B8A6);

  // Text
  static const textHi    = Color(0xFFF0EEFF);   // primary text
  static const textMd    = Color(0xFF9C94C0);   // secondary text
  static const textLo    = Color(0xFF4E4870);   // hint / disabled
  static const textAmber = Color(0xFFFFD580);

  // Borders
  static const border    = Color(0x2AFFFFFF);
  static const borderMd  = Color(0x40FFFFFF);
}

class AppGradients {
  static const violet = LinearGradient(
    colors: [Color(0xFF7B2FBE), Color(0xFF4A1280)],
    begin: Alignment.topLeft, end: Alignment.bottomRight);

  static const amber = LinearGradient(
    colors: [Color(0xFFE8A020), Color(0xFFB57810)],
    begin: Alignment.topLeft, end: Alignment.bottomRight);

  static const teal = LinearGradient(
    colors: [Color(0xFF0D9488), Color(0xFF0F766E)],
    begin: Alignment.topLeft, end: Alignment.bottomRight);

  static const rose = LinearGradient(
    colors: [Color(0xFFE11D48), Color(0xFF9F1239)],
    begin: Alignment.topLeft, end: Alignment.bottomRight);

  static const green = LinearGradient(
    colors: [Color(0xFF16A34A), Color(0xFF14532D)],
    begin: Alignment.topLeft, end: Alignment.bottomRight);

  static const card1 = LinearGradient(
    colors: [Color(0xFF3D1A78), Color(0xFF261E4A)],
    begin: Alignment.topLeft, end: Alignment.bottomRight);

  static const card2 = LinearGradient(
    colors: [Color(0xFF1A3A5C), Color(0xFF0F2238)],
    begin: Alignment.topLeft, end: Alignment.bottomRight);

  static const bg = LinearGradient(
    colors: [Color(0xFF0D0B1A), Color(0xFF130E28)],
    begin: Alignment.topCenter, end: Alignment.bottomCenter);
}

class AppTheme {
  static ThemeData get theme => ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.bg,
    fontFamily: 'Nunito',
    colorScheme: const ColorScheme.dark(
      primary:   AppColors.violet,
      secondary: AppColors.amber,
      surface:   AppColors.surface1,
      error:     AppColors.rose,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: AppColors.textHi,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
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
        backgroundColor: AppColors.violet,
        foregroundColor: Colors.white,
        minimumSize: const Size(double.infinity, 58),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          fontFamily: 'Nunito'),
        elevation: 0,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface1,
      labelStyle: const TextStyle(
        color: AppColors.textMd, fontSize: 16),
      hintStyle: const TextStyle(
        color: AppColors.textLo, fontSize: 16),
      prefixIconColor: AppColors.violetLt,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 20, vertical: 18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.border)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.border)),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(
          color: AppColors.violetMd, width: 2)),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.rose)),
    ),
  );
}

// ─── Reusable Widgets ─────────────────────────────────────────────────────────

/// Large elder-friendly primary button (amber gradient = CTA)
class SmPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool loading;
  final IconData? icon;
  final double height;

  const SmPrimaryButton({
    super.key,
    required this.label,
    this.onTap,
    this.loading = false,
    this.icon,
    this.height = 62,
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
            ? const LinearGradient(colors: [
                Color(0xFF4A1280), Color(0xFF4A1280)])
            : AppGradients.amber,
          borderRadius: BorderRadius.circular(18),
          boxShadow: loading ? [] : [
            BoxShadow(
              color: AppColors.amber.withOpacity(0.45),
              blurRadius: 20, offset: const Offset(0, 8)),
          ],
        ),
        child: Center(
          child: loading
            ? const SizedBox(width: 26, height: 26,
                child: CircularProgressIndicator(
                  color: Colors.white, strokeWidth: 3))
            : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                if (icon != null) ...[
                  Icon(icon, color: Colors.white, size: 22),
                  const SizedBox(width: 10),
                ],
                Text(label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.3)),
              ]),
        ),
      ),
    );
  }
}

/// Secondary outlined button (violet border)
class SmSecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final IconData? icon;

  const SmSecondaryButton({
    super.key, required this.label, this.onTap, this.icon});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 58,
        decoration: BoxDecoration(
          color: AppColors.surface1,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.violetMd, width: 1.5)),
        child: Center(
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            if (icon != null) ...[
              Icon(icon, color: AppColors.violetLt, size: 20),
              const SizedBox(width: 8),
            ],
            Text(label,
              style: const TextStyle(
                color: AppColors.violetLt,
                fontSize: 17, fontWeight: FontWeight.w700)),
          ]),
        ),
      ),
    );
  }
}

/// Elder-friendly input field — large text, large touch target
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
    super.key,
    required this.controller,
    required this.label,
    required this.icon,
    this.obscure = false,
    this.keyboardType,
    this.hint,
    this.suffix,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    obscureText: obscure,
    keyboardType: keyboardType,
    style: const TextStyle(
      color: AppColors.textHi, fontSize: 17, fontWeight: FontWeight.w600),
    onSubmitted: onSubmitted,
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, color: AppColors.violetLt, size: 22),
      suffixIcon: suffix,
    ),
  );
}

/// Glassmorphism card with optional gradient top accent
class SmCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;
  final Gradient? gradient;
  final Color? borderColor;
  final double radius;
  final List<BoxShadow>? shadows;

  const SmCard({
    super.key,
    required this.child,
    this.padding,
    this.gradient,
    this.borderColor,
    this.radius = 20,
    this.shadows,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: padding ?? const EdgeInsets.all(20),
    decoration: BoxDecoration(
      gradient: gradient ?? const LinearGradient(
        colors: [AppColors.surface1, AppColors.surface0],
        begin: Alignment.topLeft, end: Alignment.bottomRight),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: borderColor ?? AppColors.border, width: 1),
      boxShadow: shadows ?? [
        BoxShadow(
          color: Colors.black.withOpacity(0.3),
          blurRadius: 16, offset: const Offset(0, 6)),
      ],
    ),
    child: child,
  );
}

/// Error banner — rose background
class SmErrorBanner extends StatelessWidget {
  final String message;
  const SmErrorBanner(this.message, {super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
    decoration: BoxDecoration(
      color: AppColors.rose.withOpacity(0.12),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.rose.withOpacity(0.5))),
    child: Row(children: [
      const Icon(Icons.error_outline_rounded,
        color: AppColors.rose, size: 20),
      const SizedBox(width: 10),
      Expanded(child: Text(message,
        style: const TextStyle(
          color: AppColors.rose, fontSize: 14, height: 1.4))),
    ]),
  );
}

/// Section label — uppercase small caps
class SmSectionLabel extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SmSectionLabel(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(text.toUpperCase(),
          style: const TextStyle(
            color: AppColors.violetLt,
            fontSize: 12, fontWeight: FontWeight.w800,
            letterSpacing: 1.6)),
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
    this.color = AppColors.violetLt,
    this.bgColor = AppColors.surface2});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
    decoration: BoxDecoration(
      color: bgColor,
      borderRadius: BorderRadius.circular(30),
      border: Border.all(color: color.withOpacity(0.4))),
    child: Text(label,
      style: TextStyle(color: color, fontSize: 12,
        fontWeight: FontWeight.w700)),
  );
}

/// Bottom nav bar used across all main screens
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
        border: const Border(
          top: BorderSide(color: AppColors.border, width: 1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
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
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 6),
                    decoration: BoxDecoration(
                      color: selected
                        ? AppColors.violet.withOpacity(0.22)
                        : Colors.transparent,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Icon(
                      selected ? _items[i].$1 : _items[i].$2,
                      color: selected
                        ? AppColors.violetLt
                        : AppColors.textLo,
                      size: 26),
                  ),
                  const SizedBox(height: 2),
                  Text(_items[i].$3,
                    style: TextStyle(
                      color: selected
                        ? AppColors.violetLt
                        : AppColors.textLo,
                      fontSize: 11,
                      fontWeight: selected
                        ? FontWeight.w800 : FontWeight.w500)),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}
