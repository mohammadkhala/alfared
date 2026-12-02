import 'package:flutter/material.dart';

import 'app_theme.dart';

/// Design tokens for the "quiet commerce" direction.
///
/// The old UI carried 14 ad-hoc font sizes, 12 hardcoded corner radii,
/// 28 gradients and 19 coloured glow shadows, with 176 of 182 text styles
/// at w800/w900 — so nothing could stand out because everything shouted.
/// These tokens give each decision one place and a small set of values.
///
/// Rules that hold everywhere:
///   • Orange is the *action* colour. It marks the one thing to tap, never
///     decoration. Blue is identity (shells, headers).
///   • Shadows are neutral and quiet. No coloured glow.
///   • No gradient carries meaning; flat surfaces only.
///   • Nothing below 11sp, and tap targets are at least 44dp.

// ── Spacing ──────────────────────────────────────────────────────────────────

/// A 4pt scale. Use these instead of arbitrary SizedBox numbers.
abstract final class AppSpace {
  static const double xs  = 4;
  static const double sm  = 8;
  static const double md  = 12;
  static const double lg  = 16;
  static const double xl  = 24;
  static const double xxl = 32;
}

// ── Shape ────────────────────────────────────────────────────────────────────

/// Three radii, by role. Mixing more than this reads as sloppy rather
/// than varied.
abstract final class AppShape {
  /// Chips, badges, small tags.
  static const double sm = 8;

  /// The workhorse: buttons, inputs, cards, tiles.
  static const double md = 12;

  /// Sheets, the home shell, bottom bar.
  static const double lg = 20;

  static BorderRadius get rSm => BorderRadius.circular(sm);
  static BorderRadius get rMd => BorderRadius.circular(md);
  static BorderRadius get rLg => BorderRadius.circular(lg);

  /// Pill — only for things that are genuinely pill-shaped (filter chips).
  static BorderRadius get pill => BorderRadius.circular(999);
}

// ── Elevation ────────────────────────────────────────────────────────────────

/// Neutral shadows. The previous theme tinted shadows with the brand orange,
/// which is the single strongest "dated" signal in the old UI.
abstract final class AppElevation {
  /// Resting cards and list rows.
  static List<BoxShadow> low(bool isDark) => [
        BoxShadow(
          color: Colors.black.withValues(alpha: isDark ? 0.24 : 0.05),
          blurRadius: 3,
          offset: const Offset(0, 1),
        ),
      ];

  /// Lifted surfaces: bottom bar, sheets, sticky bars.
  static List<BoxShadow> raised(bool isDark) => [
        BoxShadow(
          color: Colors.black.withValues(alpha: isDark ? 0.34 : 0.08),
          blurRadius: 16,
          offset: const Offset(0, -2),
        ),
      ];
}

// ── Minimum sizes ────────────────────────────────────────────────────────────

abstract final class AppSize {
  /// Smallest comfortable tap target. Anything interactive meets this,
  /// even when the painted control looks smaller.
  static const double tap = 44;

  /// Standard height for primary buttons.
  static const double button = 48;
}

// ── Type ─────────────────────────────────────────────────────────────────────

/// Seven roles instead of fourteen sizes. Weight carries hierarchy now, so
/// body text is finally allowed to be regular weight.
///
/// Arabic needs more leading than Latin to stay readable, hence the
/// generous `height` values.
abstract final class AppType {
  static const String family = 'Cairo';

  /// Screen titles.
  static const TextStyle display = TextStyle(
    fontFamily: family, fontSize: 22, fontWeight: FontWeight.w800, height: 1.35,
  );

  /// Section headers.
  static const TextStyle title = TextStyle(
    fontFamily: family, fontSize: 17, fontWeight: FontWeight.w700, height: 1.4,
  );

  /// Card titles, list row headings.
  static const TextStyle subtitle = TextStyle(
    fontFamily: family, fontSize: 14, fontWeight: FontWeight.w600, height: 1.45,
  );

  /// Default reading text.
  static const TextStyle body = TextStyle(
    fontFamily: family, fontSize: 14, fontWeight: FontWeight.w400, height: 1.55,
  );

  /// Secondary information.
  static const TextStyle caption = TextStyle(
    fontFamily: family, fontSize: 12, fontWeight: FontWeight.w400, height: 1.45,
  );

  /// Badges and meta only — the floor. Never body copy.
  static const TextStyle micro = TextStyle(
    fontFamily: family, fontSize: 11, fontWeight: FontWeight.w600, height: 1.3,
  );

  /// Prices. The one place extra weight is earned.
  static const TextStyle price = TextStyle(
    fontFamily: family, fontSize: 17, fontWeight: FontWeight.w800, height: 1.2,
  );

  /// Button labels.
  static const TextStyle button = TextStyle(
    fontFamily: family, fontSize: 14, fontWeight: FontWeight.w700, height: 1.2,
  );
}

/// `AppType.body.ink(context)` reads better at call sites than repeating
/// `.copyWith(color: ...)` with a ternary every time.
extension AppTypeColor on TextStyle {
  TextStyle on(Color color) => copyWith(color: color);
}

// ── Semantic colour roles ────────────────────────────────────────────────────

/// Resolves the palette against the active brightness.
///
/// `AppColors` stays as the raw palette so the 300-odd existing references
/// keep compiling; this is the layer new and reworked code should use.
extension AppRoles on BuildContext {
  bool get _dark => Theme.of(this).brightness == Brightness.dark;

  /// Identity: shells, headers, brand marks. Not for calls to action.
  Color get brand => _dark ? AppColors.darkText : AppColors.blue;

  /// The single action colour. One per screen region.
  Color get accent => AppColors.orange;

  Color get onAccent => Colors.white;

  /// Neutral plate behind product photography.
  Color get plate => _dark ? const Color(0xFF273549) : const Color(0xFFF1F2F6);

  /// Text that is present but secondary — meta, helper lines.
  Color get inkSubtle => _dark ? const Color(0xFF7D8BA1) : AppColors.grayLight;
}
