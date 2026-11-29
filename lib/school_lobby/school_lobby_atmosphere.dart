import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'school_lobby_avatar.dart';
import 'school_lobby_config.dart';

/// Controls how the Virtual School Lobby determines Day / Sunset / Night atmosphere.
/// Defaults to [autoDeviceClock] so students automatically experience morning, daytime,
/// golden sunset, and cozy nighttime lighting matching their device's local clock!
enum CampusDaylightMode {
  autoDeviceClock,
  forceDay,
  forceNight;

  String get label {
    switch (this) {
      case CampusDaylightMode.autoDeviceClock:
        return 'Auto (Device Time)';
      case CampusDaylightMode.forceDay:
        return 'Daylight';
      case CampusDaylightMode.forceNight:
        return 'Nighttime';
    }
  }
}

/// Resolved ambient lighting snapshot computed from device clock (or manual preview override).
class CampusDaylightState {
  /// `0.0` = bright midday, `1.0` = full starry nighttime.
  final double nightFactor;

  /// `0.0..1.0` warm golden-amber dawn/sunset wash intensity.
  final double goldenHourFactor;

  /// Smooth ambient overlay tint color (painted with alpha scaled by phase).
  final Color ambientVeilColor;

  /// Window light-shaft tint (sunbeam gold -> dusk coral -> silver moonlight).
  final Color windowShaftColor;

  final String periodLabel;
  final String periodEmoji;

  const CampusDaylightState({
    required this.nightFactor,
    required this.goldenHourFactor,
    required this.ambientVeilColor,
    required this.windowShaftColor,
    required this.periodLabel,
    required this.periodEmoji,
  });

  bool get isNight => nightFactor >= 0.5;

  /// Computes smooth real-time lighting from [now] (the student's device local time).
  static CampusDaylightState resolve({
    CampusDaylightMode mode = CampusDaylightMode.autoDeviceClock,
    DateTime? now,
  }) {
    if (mode == CampusDaylightMode.forceDay) {
      return const CampusDaylightState(
        nightFactor: 0.0,
        goldenHourFactor: 0.0,
        ambientVeilColor: Color(0x00000000),
        windowShaftColor: Color(0x38FEF3C7),
        periodLabel: 'Daytime',
        periodEmoji: '☀️',
      );
    }
    if (mode == CampusDaylightMode.forceNight) {
      return const CampusDaylightState(
        nightFactor: 1.0,
        goldenHourFactor: 0.0,
        ambientVeilColor: Color(0x94070C1C),
        windowShaftColor: Color(0x34BAE6FD),
        periodLabel: 'Nighttime',
        periodEmoji: '🌙',
      );
    }

    final dt = now ?? DateTime.now();
    final h = dt.hour + dt.minute / 60.0;

    // 05:30 - 07:00: Dawn transition (Night -> Warm Morning Sun)
    if (h >= 5.5 && h < 7.0) {
      final t = ((h - 5.5) / 1.5).clamp(0.0, 1.0);
      final night = (1.0 - t) * 0.85;
      final gold = math.sin(t * math.pi) * 0.65;
      return CampusDaylightState(
        nightFactor: night,
        goldenHourFactor: gold,
        ambientVeilColor: Color.lerp(
          const Color(0x78131B36),
          const Color(0x28FDBA74),
          t,
        )!,
        windowShaftColor: Color.lerp(
          const Color(0x30BAE6FD),
          const Color(0x46FDE68A),
          t,
        )!,
        periodLabel: 'Dawn',
        periodEmoji: '🌅',
      );
    }

    // 07:00 - 17:00: Bright Campus Daytime
    if (h >= 7.0 && h < 17.0) {
      return const CampusDaylightState(
        nightFactor: 0.0,
        goldenHourFactor: 0.0,
        ambientVeilColor: Color(0x00000000),
        windowShaftColor: Color(0x38FEF3C7),
        periodLabel: 'Daytime',
        periodEmoji: '☀️',
      );
    }

    // 17:00 - 18:15: Golden Hour Sunset -> Dusk
    if (h >= 17.0 && h < 18.25) {
      final t = ((h - 17.0) / 1.25).clamp(0.0, 1.0);
      final night = t * 0.88;
      final gold = math.sin(t * math.pi) * 0.85;
      return CampusDaylightState(
        nightFactor: night,
        goldenHourFactor: gold,
        ambientVeilColor: Color.lerp(
          const Color(0x38FB923C),
          const Color(0x8A0A1024),
          t,
        )!,
        windowShaftColor: Color.lerp(
          const Color(0x48FDBA74),
          const Color(0x34BAE6FD),
          t,
        )!,
        periodLabel: 'Sunset',
        periodEmoji: '🌇',
      );
    }

    // 18:15 - 05:29: Cozy Auto-Nighttime
    return const CampusDaylightState(
      nightFactor: 1.0,
      goldenHourFactor: 0.0,
      ambientVeilColor: Color(0x94070C1C),
      windowShaftColor: Color(0x34BAE6FD),
      periodLabel: 'Nighttime',
      periodEmoji: '🌙',
    );
  }
}

/// Street-food vendor treat or Cafeteria meal/drink available for purchase with spendable XP.
class CampusTreatItem {
  final String id;
  final String name;
  final String subtitle;
  final String emoji;
  final String vendorKind; // 'hotdog' | 'palamig' | 'cafeteria'
  final int xpCost;
  final int primaryColor;
  final int accentColor;
  final bool isDrink;

  const CampusTreatItem({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.emoji,
    required this.vendorKind,
    required this.xpCost,
    required this.primaryColor,
    required this.accentColor,
    this.isDrink = false,
  });
}

const List<CampusTreatItem> kCampusTreatCatalog = <CampusTreatItem>[
  // ── Park Hotdog Vendor Cart (Kuya Jun) ──
  CampusTreatItem(
    id: 'hotdog_stick',
    name: 'Pinoy Red Hotdog on Stick',
    subtitle: 'Classic juicy red hotdog with marshmallow tip!',
    emoji: '🌭',
    vendorKind: 'hotdog',
    xpCost: 5,
    primaryColor: 0xFFDC2626,
    accentColor: 0xFFFDE047,
  ),
  CampusTreatItem(
    id: 'waffle_dog',
    name: 'Crispy Waffle Dog',
    subtitle: 'Golden hotdog waffle with sweet ketchup drizzle.',
    emoji: '🧇',
    vendorKind: 'hotdog',
    xpCost: 10,
    primaryColor: 0xFFD97706,
    accentColor: 0xFFEF4444,
  ),
  CampusTreatItem(
    id: 'cheese_footlong',
    name: 'Cheesy Footlong Sandwich',
    subtitle: 'Grilled footlong in toasted bun with melted cheese!',
    emoji: '🥖',
    vendorKind: 'hotdog',
    xpCost: 15,
    primaryColor: 0xFFF59E0B,
    accentColor: 0xFFFEF08A,
  ),
  // ── Park Palamig Vendor Cart (Ate Lorna) ──
  CampusTreatItem(
    id: 'sagot_gulaman',
    name: "Ice-Cold Sago't Gulaman",
    subtitle: 'Sweet arnibal syrup with chewy sago & black gulaman!',
    emoji: '🧋',
    vendorKind: 'palamig',
    xpCost: 5,
    primaryColor: 0xFF92400E,
    accentColor: 0xFFFDE68A,
    isDrink: true,
  ),
  CampusTreatItem(
    id: 'buko_pandan',
    name: 'Creamy Buko Pandan Palamig',
    subtitle: 'Chilled pandan jelly, young coconut strips & cream.',
    emoji: '🥤',
    vendorKind: 'palamig',
    xpCost: 10,
    primaryColor: 0xFF10B981,
    accentColor: 0xFFD1FAE5,
    isDrink: true,
  ),
  CampusTreatItem(
    id: 'calamansi_cooler',
    name: 'Fresh Calamansi Honey Cooler',
    subtitle: 'Zesty iced calamansi juice for sunny park walks!',
    emoji: '🍋',
    vendorKind: 'palamig',
    xpCost: 8,
    primaryColor: 0xFFEAB308,
    accentColor: 0xFFFEF9C3,
    isDrink: true,
  ),
  // ── Cafeteria Food Counter (Chef Marco) ──
  CampusTreatItem(
    id: 'adobo_bowl',
    name: 'Chicken Adobo Rice Bowl',
    subtitle: 'Savory garlic-soy adobo over steaming jasmine rice.',
    emoji: '🍛',
    vendorKind: 'cafeteria',
    xpCost: 12,
    primaryColor: 0xFF78350F,
    accentColor: 0xFFF8FAFC,
  ),
  CampusTreatItem(
    id: 'pancit_canton',
    name: 'Hot Pancit Canton Special',
    subtitle: 'Stir-fried noodles with veggies & calamansi wedge.',
    emoji: '🍜',
    vendorKind: 'cafeteria',
    xpCost: 10,
    primaryColor: 0xFFEA580C,
    accentColor: 0xFF84CC16,
  ),
  CampusTreatItem(
    id: 'siomai_cup',
    name: 'Steamed Pork Siomai Cup',
    subtitle: '4-piece siomai with chili-garlic toyomansi dip.',
    emoji: '🥟',
    vendorKind: 'cafeteria',
    xpCost: 8,
    primaryColor: 0xFFFBBF24,
    accentColor: 0xFFDC2626,
  ),
  CampusTreatItem(
    id: 'wintermelon_milktea',
    name: 'Iced Wintermelon Milktea',
    subtitle: 'Creamy milktea with brown sugar pearls.',
    emoji: '🧋',
    vendorKind: 'cafeteria',
    xpCost: 12,
    primaryColor: 0xFFD97706,
    accentColor: 0xFF451A03,
    isDrink: true,
  ),
  CampusTreatItem(
    id: 'caramel_macchiato',
    name: 'Iced Caramel Macchiato',
    subtitle: 'Study-session espresso with cold milk & caramel.',
    emoji: '☕',
    vendorKind: 'cafeteria',
    xpCost: 15,
    primaryColor: 0xFF92400E,
    accentColor: 0xFFFEF3C7,
    isDrink: true,
  ),
  CampusTreatItem(
    id: 'clubhouse_sandwich',
    name: 'Toasted Clubhouse Sandwich',
    subtitle: 'Triple-decker toasted bread, egg & crisp lettuce.',
    emoji: '🥪',
    vendorKind: 'cafeteria',
    xpCost: 10,
    primaryColor: 0xFFCA8A04,
    accentColor: 0xFF22C55E,
  ),
];

CampusTreatItem? findCampusTreatById(String? id) {
  if (id == null || id.isEmpty) return null;
  for (final item in kCampusTreatCatalog) {
    if (item.id == id) return item;
  }
  return null;
}

List<CampusTreatItem> campusTreatsForVendor(String vendorKind) =>
    kCampusTreatCatalog.where((t) => t.vendorKind == vendorKind).toList();

/// Rich procedural pixel-art painters for the v3.0 Online School Campus:
/// - Sports Complex Courts (Sepak Takraw, Badminton, Table Tennis + live rally balls)
/// - Campus Park Stone Fountain + 9 Swimming Koi Fishes + Swaying Trees + Hotdog/Palamig Carts + Cafeteria Entrance
/// - South Windowed Hallway sunlit/moonlit glass arches
/// - Avatar 60 FPS Sports Equipment & Held Street-Food/Cafeteria Props
/// - Device-Clock Auto-Nighttime radial lightmap & Park fireflies
class SchoolLobbyAtmospherePainter {
  SchoolLobbyAtmospherePainter._();

  // ═══════════════════════════════════════════════════════════════════════
  //  1. SPORTS COMPLEX COURTS & LIVE RALLY BALLS
  // ═══════════════════════════════════════════════════════════════════════

  static void paintSportsComplexCourts(
    Canvas canvas, {
    required double timeSec,
    required bool isNight,
    required Set<PlayerSportActivity> activeSports,
  }) {
    // 1. SEPAK TAKRAW COURT (Top-Left `168, 192, 464, 244`)
    const sepakRect = Rect.fromLTWH(168, 192, 464, 244);
    canvas.drawRRect(
      RRect.fromRectAndRadius(sepakRect, const Radius.circular(6)),
      Paint()
        ..color = isNight ? const Color(0xFF9A3412) : const Color(0xFFC2410C),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(sepakRect.deflate(6), const Radius.circular(4)),
      Paint()
        ..color = isNight ? const Color(0xFF1E3A5F) : const Color(0xFF0284C7),
    );
    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.88)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawRect(sepakRect.deflate(12), linePaint);
    // Service circles & quarter circles
    canvas.drawCircle(const Offset(290, 314), 16, linePaint);
    canvas.drawCircle(const Offset(510, 314), 16, linePaint);
    // Center elevated Takraw net
    canvas.drawLine(
      const Offset(400, 198),
      const Offset(400, 430),
      Paint()
        ..color = const Color(0xFFF8FAFC)
        ..strokeWidth = 3.2,
    );
    for (var ny = 204.0; ny < 428.0; ny += 12) {
      canvas.drawLine(
        Offset(396, ny),
        Offset(404, ny),
        Paint()
          ..color = const Color(0xFFCBD5E1).withValues(alpha: 0.65)
          ..strokeWidth = 1.0,
      );
    }
    // Posts
    canvas.drawCircle(
      const Offset(400, 198),
      4.5,
      Paint()..color = const Color(0xFF475569),
    );
    canvas.drawCircle(
      const Offset(400, 430),
      4.5,
      Paint()..color = const Color(0xFF475569),
    );

    // 2. BADMINTON COURT (Bottom-Left `168, 556, 464, 252`)
    const badmRect = Rect.fromLTWH(168, 556, 464, 252);
    canvas.drawRRect(
      RRect.fromRectAndRadius(badmRect, const Radius.circular(6)),
      Paint()
        ..color = isNight ? const Color(0xFF064E3B) : const Color(0xFF059669),
    );
    canvas.drawRect(badmRect.deflate(12), linePaint);
    // Doubles sidelines & short service lines
    canvas.drawLine(const Offset(180, 586), const Offset(620, 586), linePaint);
    canvas.drawLine(const Offset(180, 778), const Offset(620, 778), linePaint);
    canvas.drawLine(const Offset(346, 568), const Offset(346, 796), linePaint);
    canvas.drawLine(const Offset(454, 568), const Offset(454, 796), linePaint);
    canvas.drawLine(const Offset(180, 682), const Offset(346, 682), linePaint);
    canvas.drawLine(const Offset(454, 682), const Offset(620, 682), linePaint);
    // Center Badminton net
    canvas.drawLine(
      const Offset(400, 562),
      const Offset(400, 802),
      Paint()
        ..color = Colors.white
        ..strokeWidth = 2.8,
    );

    // 3. TABLE TENNIS COURT (Center-Right `768, 360, 364, 272`)
    const ttFloor = Rect.fromLTWH(768, 360, 364, 272);
    canvas.drawRRect(
      RRect.fromRectAndRadius(ttFloor, const Radius.circular(8)),
      Paint()
        ..color = isNight ? const Color(0xFF334155) : const Color(0xFF9F1239).withValues(alpha: 0.22),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(ttFloor, const Radius.circular(8)),
      Paint()
        ..color = const Color(0xFFF8FAFC).withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    // Ping-Pong Table (`896..1004, 466..526`)
    const tableRect = Rect.fromLTWH(896, 464, 108, 64);
    // Table shadow & legs
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        tableRect.shift(const Offset(0, 8)),
        const Radius.circular(4),
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.32),
    );
    canvas.drawRect(
      const Rect.fromLTWH(904, 524, 6, 12),
      Paint()..color = const Color(0xFF1E293B),
    );
    canvas.drawRect(
      const Rect.fromLTWH(990, 524, 6, 12),
      Paint()..color = const Color(0xFF1E293B),
    );
    // Blue table surface
    canvas.drawRRect(
      RRect.fromRectAndRadius(tableRect, const Radius.circular(3)),
      Paint()..color = const Color(0xFF1D4ED8),
    );
    canvas.drawRect(
      tableRect.deflate(3),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.92)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    // Center white divider line & ping-pong net
    canvas.drawLine(
      const Offset(899, 496),
      const Offset(1001, 496),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.7)
        ..strokeWidth = 1.2,
    );
    canvas.drawLine(
      const Offset(950, 460),
      const Offset(950, 532),
      Paint()
        ..color = const Color(0xFFE2E8F0)
        ..strokeWidth = 2.6,
    );

    // Subtle inlaid hardwood court crests (non-intrusive architectural floor paint!)
    _paintCourtInlayTitle(canvas, 'SEPAK TAKRAW', const Offset(400, 180));
    _paintCourtInlayTitle(canvas, 'BADMINTON', const Offset(400, 544));
    _paintCourtInlayTitle(canvas, 'TABLE TENNIS', const Offset(950, 346));

    // Animated Balls / Shuttlecocks whenever someone is playing that court!
    if (activeSports.contains(PlayerSportActivity.sepakTakraw)) {
      final cycle = (timeSec * 1.15) % 2.0;
      final forward = cycle < 1.0;
      final t = forward ? cycle : (2.0 - cycle);
      final bx = ui.lerpDouble(324, 476, t)!;
      final arcHeight = math.sin(t * math.pi) * 46.0;
      final by = 304.0 - arcHeight;
      // Ground shadow
      canvas.drawOval(
        Rect.fromCenter(center: Offset(bx, 318), width: 12, height: 5),
        Paint()..color = Colors.black.withValues(alpha: 0.28),
      );
      // Woven rattan takraw ball
      canvas.drawCircle(
        Offset(bx, by),
        5.5,
        Paint()..color = const Color(0xFFD97706),
      );
      canvas.drawCircle(
        Offset(bx, by),
        5.5,
        Paint()
          ..color = const Color(0xFFFDE68A)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3,
      );
    }

    if (activeSports.contains(PlayerSportActivity.badminton)) {
      final cycle = (timeSec * 1.45) % 2.0;
      final forward = cycle < 1.0;
      final t = forward ? cycle : (2.0 - cycle);
      final sx = ui.lerpDouble(318, 482, t)!;
      final arcHeight = math.sin(t * math.pi) * 54.0;
      final sy = 670.0 - arcHeight;
      canvas.drawOval(
        Rect.fromCenter(center: Offset(sx, 686), width: 9, height: 4),
        Paint()..color = Colors.black.withValues(alpha: 0.22),
      );
      // Feathered white shuttlecock
      final dir = forward ? 1.0 : -1.0;
      canvas.drawCircle(
        Offset(sx + dir * 2.5, sy),
        2.8,
        Paint()..color = const Color(0xFFEF4444),
      );
      final featherPath = Path()
        ..moveTo(sx + dir * 1.5, sy)
        ..lineTo(sx - dir * 5.5, sy - 3.5)
        ..lineTo(sx - dir * 5.5, sy + 3.5)
        ..close();
      canvas.drawPath(featherPath, Paint()..color = Colors.white);
    }

    if (activeSports.contains(PlayerSportActivity.tableTennis)) {
      final cycle = (timeSec * 2.4) % 2.0;
      final forward = cycle < 1.0;
      final t = forward ? cycle : (2.0 - cycle);
      final px = ui.lerpDouble(878, 1022, t)!;
      final bounce = (math.sin(t * math.pi * 2.0)).abs() * 14.0;
      final py = 486.0 - bounce;
      canvas.drawCircle(
        Offset(px, 496),
        3.0,
        Paint()..color = Colors.black.withValues(alpha: 0.24),
      );
      canvas.drawCircle(
        Offset(px, py),
        3.2,
        Paint()..color = const Color(0xFFFFEDD5),
      );
    }
  }

  static void _paintCourtInlayTitle(Canvas canvas, String text, Offset center) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: const Color(0xFFFDE68A).withValues(alpha: 0.65),
          fontSize: 9.0,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.6,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
  }

  // ═══════════════════════════════════════════════════════════════════════
  //  2. CAMPUS PARK FOUNTAIN + 9 SWIMMING FISHES + SWAYING TREES + VENDORS
  // ═══════════════════════════════════════════════════════════════════════

  static void paintParkFountainAndFishes(
    Canvas canvas, {
    required double timeSec,
    required double nightFactor,
  }) {
    const basinRect = Rect.fromLTWH(640, 396, 256, 168);
    final basinRRect = RRect.fromRectAndRadius(basinRect, const Radius.circular(42));

    // Stone coping rim & drop shadow
    canvas.drawRRect(
      basinRRect.shift(const Offset(0, 5)).inflate(9),
      Paint()..color = Colors.black.withValues(alpha: 0.28),
    );
    canvas.drawRRect(
      basinRRect.inflate(8),
      Paint()..color = const Color(0xFFA8A29E),
    );
    canvas.drawRRect(
      basinRRect.inflate(8),
      Paint()
        ..color = const Color(0xFF57534E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Sparkling water basin gradient
    final waterColorTop = Color.lerp(
      const Color(0xFF38BDF8),
      const Color(0xFF0C4A6E),
      nightFactor,
    )!;
    final waterColorBot = Color.lerp(
      const Color(0xFF0284C7),
      const Color(0xFF082F49),
      nightFactor,
    )!;
    canvas.drawRRect(
      basinRRect,
      Paint()
        ..shader = ui.Gradient.linear(
          basinRect.topCenter,
          basinRect.bottomCenter,
          [waterColorTop, waterColorBot],
        ),
    );

    // Nighttime underwater fountain LED glow
    if (nightFactor > 0.2) {
      canvas.drawCircle(
        const Offset(768, 480),
        74,
        Paint()
          ..shader = ui.Gradient.radial(
            const Offset(768, 480),
            74,
            [
              const Color(0xFF38BDF8).withValues(alpha: 0.36 * nightFactor),
              Colors.transparent,
            ],
          ),
      );
    }

    // Animated water shimmer ripples
    final ripple1 = (timeSec * 22.0) % 44.0;
    final ripple2 = ((timeSec * 22.0) + 22.0) % 44.0;
    for (final r in [ripple1, ripple2]) {
      final alpha = (1.0 - r / 44.0) * 0.42;
      canvas.drawOval(
        Rect.fromCenter(
          center: const Offset(768, 480),
          width: 48 + r * 2.2,
          height: 30 + r * 1.35,
        ),
        Paint()
          ..color = Colors.white.withValues(alpha: alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }

    // 9 Animated Small Swimming Fishes (Koi & Goldfish with wagging pixel tails!)
    const fishColors = <Color>[
      Color(0xFFF97316),
      Color(0xFFFACC15),
      Color(0xFFEF4444),
      Color(0xFFF8FAFC),
      Color(0xFFFB923C),
      Color(0xFFFDE047),
      Color(0xFFFB7185),
      Color(0xFF38BDF8),
      Color(0xFFF59E0B),
    ];
    for (var i = 0; i < fishColors.length; i++) {
      final speed = 0.55 + (i % 3) * 0.22;
      final dir = i.isEven ? 1.0 : -1.0;
      final angle = timeSec * speed * dir + i * 0.72;
      final rx = 62.0 + (i % 4) * 14.0;
      final ry = 36.0 + (i % 3) * 11.0;
      final fx = 768.0 + math.cos(angle) * rx;
      final fy = 480.0 + math.sin(angle) * ry;
      final heading = math.atan2(
        math.cos(angle) * ry * dir,
        -math.sin(angle) * rx * dir,
      );
      final tailWag = math.sin(timeSec * 12.0 + i * 1.9) * 0.35;

      canvas.save();
      canvas.translate(fx, fy);
      canvas.rotate(heading);
      // Fish shadow
      canvas.drawOval(
        const Rect.fromLTWH(-5, -1, 10, 4.5),
        Paint()..color = Colors.black.withValues(alpha: 0.20),
      );
      // Fish body
      canvas.drawOval(
        const Rect.fromLTWH(-5.5, -2.6, 11.0, 5.2),
        Paint()..color = fishColors[i],
      );
      // Wagging pixel tail fin
      canvas.save();
      canvas.translate(-5.2, 0);
      canvas.rotate(tailWag);
      final tailPath = Path()
        ..moveTo(0, 0)
        ..lineTo(-4.8, -3.2)
        ..lineTo(-4.8, 3.2)
        ..close();
      canvas.drawPath(
        tailPath,
        Paint()..color = fishColors[i].withValues(alpha: 0.88),
      );
      canvas.restore();
      canvas.restore();
    }

    // Lily pads + pink lotus flowers floating gently
    final bob = math.sin(timeSec * 2.0) * 1.4;
    canvas.drawCircle(
      Offset(688, 444 + bob),
      11,
      Paint()..color = const Color(0xFF15803D),
    );
    canvas.drawCircle(
      Offset(691, 443 + bob),
      3.8,
      Paint()..color = const Color(0xFFF472B6),
    );
    canvas.drawCircle(
      Offset(848, 522 - bob),
      10,
      Paint()..color = const Color(0xFF16A34A),
    );

    // Central Carved Two-Tier Stone Fountain Pedestal
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(768, 484), width: 54, height: 34),
      Paint()..color = const Color(0xFF78716C),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(768, 476), width: 42, height: 24),
      Paint()..color = const Color(0xFFD6D3D1),
    );
    canvas.drawRect(
      const Rect.fromLTWH(760, 446, 16, 30),
      Paint()..color = const Color(0xFFA8A29E),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(768, 446), width: 26, height: 14),
      Paint()..color = const Color(0xFFE7E5E4),
    );

    // Animated Cascading Fountain Water Arcs (4 parabolic streams + sparkle droplets!)
    for (var jet = 0; jet < 4; jet++) {
      final dxDir = (jet - 1.5) * 16.0;
      for (var d = 0; d < 6; d++) {
        final phase = ((timeSec * 1.9 + d / 6.0 + jet * 0.17) % 1.0);
        final px = 768.0 + dxDir * phase;
        final py = 442.0 - math.sin(phase * math.pi) * 26.0 + phase * 32.0;
        canvas.drawCircle(
          Offset(px, py),
          2.2 * (1.0 - phase * 0.35),
          Paint()..color = const Color(0xFFE0F2FE).withValues(alpha: 0.9 - phase * 0.4),
        );
      }
    }
  }

  /// Renders a lush multi-tiered Park Tree with smooth wind-swinging canopy & drifting leaves.
  static void paintParkSwayingTree(
    Canvas canvas, {
    required ParkTreeSpec tree,
    required double timeSec,
    required double nightFactor,
  }) {
    final pos = tree.basePos;
    final sc = tree.canopyScale;
    final phase = pos.dx * 0.015 + pos.dy * 0.01;
    final swing = math.sin(timeSec * 1.9 + phase) * 5.2 * sc;
    final upperSwing = math.sin(timeSec * 1.9 + phase - 0.45) * 7.6 * sc;

    // Grounded soft shadow oval
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(pos.dx + 4, pos.dy + 4),
        width: 68 * sc,
        height: 26 * sc,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.26),
    );

    // Wooden trunk with subtle root flare
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(pos.dx - 8 * sc, pos.dy - 36 * sc, 16 * sc, 38 * sc),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFF78350F),
    );
    canvas.drawRect(
      Rect.fromLTWH(pos.dx - 3 * sc, pos.dy - 34 * sc, 4 * sc, 32 * sc),
      Paint()..color = const Color(0xFF92400E),
    );

    // Foliage color trio based on tree variant & night dimming
    Color darkCol;
    Color midCol;
    Color lightCol;
    if (tree.variant == 1) {
      darkCol = const Color(0xFF3F6212);
      midCol = const Color(0xFF65A30D);
      lightCol = const Color(0xFFA3E635);
    } else if (tree.variant == 2) {
      darkCol = const Color(0xFF065F46);
      midCol = const Color(0xFF059669);
      lightCol = const Color(0xFF34D399);
    } else {
      darkCol = const Color(0xFF14532D);
      midCol = const Color(0xFF16A34A);
      lightCol = const Color(0xFF4ADE80);
    }
    if (nightFactor > 0.05) {
      darkCol = Color.lerp(darkCol, const Color(0xFF0A1F18), nightFactor * 0.55)!;
      midCol = Color.lerp(midCol, const Color(0xFF0F2F24), nightFactor * 0.50)!;
      lightCol = Color.lerp(lightCol, const Color(0xFF1E4D3B), nightFactor * 0.45)!;
    }

    // Swaying lower canopy cluster
    canvas.drawCircle(
      Offset(pos.dx - 18 * sc + swing * 0.8, pos.dy - 46 * sc),
      22 * sc,
      Paint()..color = darkCol,
    );
    canvas.drawCircle(
      Offset(pos.dx + 18 * sc + swing * 0.8, pos.dy - 46 * sc),
      22 * sc,
      Paint()..color = darkCol,
    );
    canvas.drawCircle(
      Offset(pos.dx + swing, pos.dy - 54 * sc),
      28 * sc,
      Paint()..color = midCol,
    );
    // Sunlit swaying upper crown
    canvas.drawCircle(
      Offset(pos.dx - 7 * sc + upperSwing, pos.dy - 66 * sc),
      19 * sc,
      Paint()..color = lightCol,
    );
    canvas.drawCircle(
      Offset(pos.dx + 11 * sc + upperSwing * 0.9, pos.dy - 61 * sc),
      15 * sc,
      Paint()..color = lightCol.withValues(alpha: 0.9),
    );

    // Gentle drifting leaf pixel
    final leafT = (timeSec * 0.35 + phase) % 1.0;
    final lx = pos.dx + math.sin(leafT * math.pi * 3 + phase) * 26 * sc;
    final ly = pos.dy - 54 * sc + leafT * 52 * sc;
    canvas.drawRect(
      Rect.fromCenter(center: Offset(lx, ly), width: 3.5, height: 2.5),
      Paint()..color = lightCol.withValues(alpha: (1.0 - leafT) * 0.75),
    );
  }

  /// Renders the Pinoy Hotdog Cart or Samalamig/Palamig Vendor Cart in Campus Park.
  static void paintParkVendorCart(
    Canvas canvas, {
    required ParkVendorCartSpec cart,
    required double timeSec,
    required double nightFactor,
  }) {
    final c = cart.center;
    final isHotdog = cart.kind == 'hotdog';
    final cartBody = Rect.fromCenter(center: Offset(c.dx, c.dy - 8), width: 92, height: 42);

    // Cart shadow
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        cartBody.shift(const Offset(0, 10)),
        const Radius.circular(6),
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.28),
    );
    // Cart wheels
    canvas.drawCircle(
      Offset(cartBody.left + 14, cartBody.bottom + 4),
      8,
      Paint()..color = const Color(0xFF1F2937),
    );
    canvas.drawCircle(
      Offset(cartBody.right - 14, cartBody.bottom + 4),
      8,
      Paint()..color = const Color(0xFF1F2937),
    );

    // Main cart counter wood/metal body
    canvas.drawRRect(
      RRect.fromRectAndRadius(cartBody, const Radius.circular(5)),
      Paint()
        ..color = isHotdog ? const Color(0xFFB91C1C) : const Color(0xFF0369A1),
    );
    canvas.drawRect(
      Rect.fromLTWH(cartBody.left + 4, cartBody.top + 4, cartBody.width - 8, 12),
      Paint()..color = const Color(0xFFFEF3C7),
    );

    if (isHotdog) {
      // Sizzling hotdog grill + red hotdogs + condiment bottles + rising steam!
      canvas.drawRect(
        Rect.fromLTWH(cartBody.left + 10, cartBody.top + 4, 42, 11),
        Paint()..color = const Color(0xFF334155),
      );
      for (var i = 0; i < 3; i++) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(cartBody.left + 14 + i * 12, cartBody.top + 6, 9, 4),
            const Radius.circular(2),
          ),
          Paint()..color = const Color(0xFFEF4444),
        );
      }
      // Ketchup & mustard bottles
      canvas.drawRect(
        Rect.fromLTWH(cartBody.right - 26, cartBody.top - 2, 6, 12),
        Paint()..color = const Color(0xFFDC2626),
      );
      canvas.drawRect(
        Rect.fromLTWH(cartBody.right - 17, cartBody.top - 2, 6, 12),
        Paint()..color = const Color(0xFFFACC15),
      );
      // Rising grill smoke wisps
      for (var s = 0; s < 3; s++) {
        final st = (timeSec * 0.9 + s * 0.33) % 1.0;
        canvas.drawCircle(
          Offset(
            cartBody.left + 22 + s * 11 + math.sin(timeSec * 3 + s) * 3,
            cartBody.top - 4 - st * 18,
          ),
          3.2 + st * 2.5,
          Paint()..color = Colors.white.withValues(alpha: (1.0 - st) * 0.38),
        );
      }
    } else {
      // 3 Colorful Palamig Glass Garapon Dispenser Jars (Sago't Gulaman, Buko Pandan, Calamansi)
      const jarColors = <Color>[
        Color(0xFF92400E),
        Color(0xFF10B981),
        Color(0xFFEAB308),
      ];
      for (var j = 0; j < 3; j++) {
        final jx = cartBody.left + 12 + j * 25.0;
        final jarRect = Rect.fromLTWH(jx, cartBody.top - 10, 18, 22);
        canvas.drawRRect(
          RRect.fromRectAndRadius(jarRect, const Radius.circular(3)),
          Paint()..color = const Color(0xFFE0F2FE).withValues(alpha: 0.78),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(jx + 2, cartBody.top - 3, 14, 13),
            const Radius.circular(2),
          ),
          Paint()..color = jarColors[j],
        );
        // Ice cubes bobbing
        final iceY = math.sin(timeSec * 2.8 + j) * 1.2;
        canvas.drawRect(
          Rect.fromLTWH(jx + 4, cartBody.top - 2 + iceY, 4, 4),
          Paint()..color = Colors.white.withValues(alpha: 0.8),
        );
        // Lid
        canvas.drawRect(
          Rect.fromLTWH(jx - 1, cartBody.top - 12, 20, 3),
          Paint()..color = const Color(0xFF334155),
        );
      }
    }

    // Awning poles + striped canopy overhead
    canvas.drawRect(
      Rect.fromLTWH(cartBody.left + 4, cartBody.top - 36, 4, 38),
      Paint()..color = const Color(0xFF78716C),
    );
    canvas.drawRect(
      Rect.fromLTWH(cartBody.right - 8, cartBody.top - 36, 4, 38),
      Paint()..color = const Color(0xFF78716C),
    );
    final canopyRect = Rect.fromLTWH(cartBody.left - 6, cartBody.top - 48, cartBody.width + 12, 18);
    for (var stripe = 0; stripe < 6; stripe++) {
      final sw = canopyRect.width / 6;
      canvas.drawRect(
        Rect.fromLTWH(canopyRect.left + stripe * sw, canopyRect.top, sw + 0.5, canopyRect.height),
        Paint()
          ..color = stripe.isEven
              ? (isHotdog ? const Color(0xFFDC2626) : const Color(0xFF0284C7))
              : const Color(0xFFFEF9C3),
      );
    }
    canvas.drawRect(
      canopyRect,
      Paint()
        ..color = const Color(0xFF1E293B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    // Cozy warm night string bulb under canopy
    if (nightFactor > 0.25) {
      canvas.drawCircle(
        Offset(c.dx, cartBody.top - 26),
        4.0,
        Paint()..color = const Color(0xFFFEF08A),
      );
    }
  }

  /// Renders the Cafeteria Building architectural facade & entrance at the bottom of the Park.
  static void paintParkCafeteriaFacade(
    Canvas canvas, {
    required double nightFactor,
  }) {
    const facadeRect = Rect.fromLTWH(592, 888, 352, 86);
    // Warm cream building wall
    canvas.drawRRect(
      RRect.fromRectAndRadius(facadeRect, const Radius.circular(6)),
      Paint()
        ..color = Color.lerp(
          const Color(0xFFFEF3C7),
          const Color(0xFF334155),
          nightFactor * 0.65,
        )!,
    );
    // Terracotta overhanging roofline
    final roofRect = Rect.fromLTWH(576, 872, 384, 24);
    canvas.drawRRect(
      RRect.fromRectAndRadius(roofRect, const Radius.circular(5)),
      Paint()..color = const Color(0xFFB45309),
    );
    // Glowing cafe windows on both sides of the entrance
    for (final wx in const [620.0, 860.0]) {
      final win = Rect.fromLTWH(wx, 906, 62, 36);
      canvas.drawRRect(
        RRect.fromRectAndRadius(win, const Radius.circular(4)),
        Paint()
          ..color = nightFactor > 0.35
              ? const Color(0xFFFDE68A)
              : const Color(0xFFBAE6FD),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(win, const Radius.circular(4)),
        Paint()
          ..color = const Color(0xFF78350F)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }
    // Clean architectural signboard "CAFETERIA"
    final tp = TextPainter(
      text: const TextSpan(
        text: 'CAFETERIA',
        style: TextStyle(
          color: Color(0xFFFEF9C3),
          fontSize: 10.5,
          fontWeight: FontWeight.w900,
          letterSpacing: 2.2,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(768 - tp.width / 2, 884 - tp.height / 2));
  }

  /// Renders the tall arched glass windows & light shafts of the South Windowed Hallway!
  static void paintSouthPromenadeWindows(
    Canvas canvas, {
    required CampusDaylightState daylight,
  }) {
    const windowYs = <double>[270, 420, 570, 710];
    final glassColor = Color.lerp(
      const Color(0xFFBAE6FD),
      const Color(0xFF1E3A5F),
      daylight.nightFactor,
    )!;
    for (final wy in windowYs) {
      // West wall window + East wall window
      for (final isWest in const [true, false]) {
        final wx = isWest ? 500.0 : 1020.0;
        final winRect = Rect.fromLTWH(wx, wy, 16, 86);
        canvas.drawRect(winRect, Paint()..color = glassColor);
        canvas.drawRect(
          winRect,
          Paint()
            ..color = const Color(0xFF78350F)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4,
        );
        // Diagonal sunlit / sunset / moonlit shaft spilling onto the hallway tiles!
        final shaftPath = Path();
        if (isWest) {
          shaftPath
            ..moveTo(516, wy + 4)
            ..lineTo(664, wy + 28)
            ..lineTo(664, wy + 96)
            ..lineTo(516, wy + 82)
            ..close();
        } else {
          shaftPath
            ..moveTo(1020, wy + 4)
            ..lineTo(872, wy + 28)
            ..lineTo(872, wy + 96)
            ..lineTo(1020, wy + 82)
            ..close();
        }
        canvas.drawPath(
          shaftPath,
          Paint()..color = daylight.windowShaftColor,
        );
      }
    }
  }

  // ═══════════════════════════════════════════════════════════════════════
  //  3. AVATAR 60 FPS SPORTS EQUIPMENT & HELD STREET-FOOD/CAFETERIA PROPS
  // ═══════════════════════════════════════════════════════════════════════

  static void paintAvatarSportsOverlay(
    Canvas canvas, {
    required Offset pos,
    required PlayerSportActivity sport,
    required int side,
    required double timeSec,
  }) {
    if (!sport.isPlaying) return;
    final dir = side == 0 ? 1.0 : -1.0;

    if (sport == PlayerSportActivity.sepakTakraw) {
      // Sipa kick motion arc near kicking foot!
      final phase = (timeSec * 1.15) % 1.0;
      if (phase > 0.28 && phase < 0.56) {
        final arcAlpha = 1.0 - ((phase - 0.28) / 0.28);
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(pos.dx + dir * 10, pos.dy - 14),
            width: 24,
            height: 24,
          ),
          side == 0 ? -0.9 : 2.3,
          1.4,
          false,
          Paint()
            ..color = const Color(0xFFFDE047).withValues(alpha: arcAlpha * 0.85)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4,
        );
      }
    } else if (sport == PlayerSportActivity.badminton) {
      // Smoothly swinging pixel badminton racket anchored to hand
      final swingAngle = math.sin(timeSec * 4.6 + side * math.pi) * 1.05 - 0.35;
      final pivot = Offset(pos.dx + dir * 10, pos.dy - 22);
      canvas.save();
      canvas.translate(pivot.dx, pivot.dy);
      canvas.scale(dir, 1.0);
      canvas.rotate(swingAngle);
      // Grip & shaft
      canvas.drawLine(
        Offset.zero,
        const Offset(14, -14),
        Paint()
          ..color = const Color(0xFF0F172A)
          ..strokeWidth = 2.2,
      );
      // Oval strung racket head
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(19, -19), width: 12, height: 15),
        Paint()
          ..color = const Color(0xFF38BDF8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(19, -19), width: 10, height: 13),
        Paint()..color = Colors.white.withValues(alpha: 0.25),
      );
      canvas.restore();
    } else if (sport == PlayerSportActivity.tableTennis) {
      // Crisp red-and-black ping-pong paddle forehand/backhand sweep
      final sweep = math.sin(timeSec * 7.5 + side * math.pi) * 0.85;
      final pivot = Offset(pos.dx + dir * 11, pos.dy - 18);
      canvas.save();
      canvas.translate(pivot.dx, pivot.dy);
      canvas.scale(dir, 1.0);
      canvas.rotate(sweep);
      canvas.drawRect(
        const Rect.fromLTWH(-1.5, -2, 3, 7),
        Paint()..color = const Color(0xFFD97706),
      );
      canvas.drawCircle(
        const Offset(0, -6),
        5.0,
        Paint()..color = const Color(0xFFDC2626),
      );
      canvas.drawCircle(
        const Offset(0, -6),
        5.0,
        Paint()
          ..color = const Color(0xFF1E293B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
      canvas.restore();
    }
  }

  /// Renders a visible pixel-art Hotdog, Palamig cup, or Cafeteria snack/drink in the avatar's hand!
  static void paintAvatarHeldTreatProp(
    Canvas canvas, {
    required Offset pos,
    required AvatarFacing facing,
    required String? treatId,
    required double timeSec,
  }) {
    final item = findCampusTreatById(treatId);
    if (item == null) return;

    final sideX = facing == AvatarFacing.left ? -10.5 : 10.5;
    // Gentle periodic sip/bite raise every ~3.2s
    final sipPhase = (timeSec % 3.2);
    final raiseY =
        sipPhase < 0.7 ? -math.sin((sipPhase / 0.7) * math.pi) * 5.5 : 0.0;
    final anchor = Offset(pos.dx + sideX, pos.dy - 17.0 + raiseY);

    if (item.isDrink) {
      // Cup with straw
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: anchor, width: 7.5, height: 10.5),
          const Radius.circular(2),
        ),
        Paint()..color = Color(item.primaryColor),
      );
      canvas.drawRect(
        Rect.fromCenter(
            center: Offset(anchor.dx, anchor.dy - 5.2), width: 8.5, height: 2.2),
        Paint()..color = Colors.white,
      );
      canvas.drawLine(
        Offset(anchor.dx + 1, anchor.dy - 5.5),
        Offset(anchor.dx + 3, anchor.dy - 10.5),
        Paint()
          ..color = Color(item.accentColor)
          ..strokeWidth = 1.6,
      );
    } else if (item.vendorKind == 'hotdog') {
      // Skewered Pinoy hotdog / waffle dog on stick
      canvas.drawLine(
        Offset(anchor.dx, anchor.dy + 4),
        Offset(anchor.dx, anchor.dy - 10),
        Paint()
          ..color = const Color(0xFFFDE68A)
          ..strokeWidth = 1.5,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset(anchor.dx, anchor.dy - 4), width: 6.0, height: 11.0),
          const Radius.circular(3),
        ),
        Paint()..color = Color(item.primaryColor),
      );
      // Marshmallow tip or mustard squiggle
      canvas.drawCircle(
        Offset(anchor.dx, anchor.dy - 10.5),
        2.3,
        Paint()..color = Color(item.accentColor),
      );
    } else {
      // Cafeteria meal bowl / sandwich
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: anchor, width: 10.5, height: 6.5),
          const Radius.circular(2.5),
        ),
        Paint()..color = Color(item.primaryColor),
      );
      canvas.drawRect(
        Rect.fromCenter(
            center: Offset(anchor.dx, anchor.dy - 2.5), width: 8.0, height: 2.5),
        Paint()..color = Color(item.accentColor),
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════════════
  //  4. DEVICE-CLOCK AUTO-NIGHTTIME LIGHTMAP & PARK FIREFLIES
  // ═══════════════════════════════════════════════════════════════════════

  static void paintCampusAtmosphereLighting(
    Canvas canvas, {
    required Rect roomBounds,
    required LobbyRoomId room,
    required CampusDaylightState daylight,
    required Offset playerPos,
    required double timeSec,
  }) {
    if (daylight.nightFactor <= 0.02 && daylight.goldenHourFactor <= 0.02) {
      return;
    }

    // Warm dawn/sunset wash
    if (daylight.goldenHourFactor > 0.02) {
      canvas.drawRect(
        roomBounds,
        Paint()
          ..color = const Color(0xFFFB923C)
              .withValues(alpha: 0.14 * daylight.goldenHourFactor),
      );
    }

    if (daylight.nightFactor <= 0.02) return;

    // Collect warm architectural lamp sources for this room
    final lamps = <({Offset pos, double radius, Color color})>[
      (pos: playerPos, radius: 135.0, color: const Color(0xFFFDE68A)),
    ];
    switch (room) {
      case LobbyRoomId.mainLobby:
        lamps.addAll(const [
          (pos: Offset(768, 224), radius: 220, color: Color(0xFFFBBF24)),
          (pos: Offset(768, 520), radius: 240, color: Color(0xFFFDE68A)),
          (pos: Offset(368, 736), radius: 165, color: Color(0xFFF59E0B)),
          (pos: Offset(1104, 736), radius: 165, color: Color(0xFFF59E0B)),
        ]);
        break;
      case LobbyRoomId.academicHallway:
        lamps.addAll(const [
          (pos: Offset(320, 512), radius: 210, color: Color(0xFFFDE68A)),
          (pos: Offset(640, 512), radius: 220, color: Color(0xFFFBBF24)),
          (pos: Offset(1040, 512), radius: 210, color: Color(0xFFFDE68A)),
        ]);
        break;
      case LobbyRoomId.classroom:
      case LobbyRoomId.grade12Classroom:
        lamps.addAll(const [
          (pos: Offset(540, 260), radius: 240, color: Color(0xFFFDE68A)),
          (pos: Offset(540, 620), radius: 240, color: Color(0xFFFDE68A)),
          (pos: Offset(1240, 480), radius: 220, color: Color(0xFFFBBF24)),
        ]);
        break;
      case LobbyRoomId.facultyRoom:
        lamps.addAll(const [
          (pos: Offset(464, 320), radius: 190, color: Color(0xFFFBBF24)),
          (pos: Offset(832, 320), radius: 190, color: Color(0xFFFBBF24)),
          (pos: Offset(464, 650), radius: 190, color: Color(0xFFFBBF24)),
          (pos: Offset(832, 650), radius: 190, color: Color(0xFFFBBF24)),
          (pos: Offset(1160, 290), radius: 200, color: Color(0xFFFDE68A)),
        ]);
        break;
      case LobbyRoomId.sportsComplex:
        lamps.addAll(const [
          (pos: Offset(400, 314), radius: 280, color: Color(0xFFE0F2FE)),
          (pos: Offset(400, 682), radius: 280, color: Color(0xFFE0F2FE)),
          (pos: Offset(950, 496), radius: 250, color: Color(0xFFE0F2FE)),
        ]);
        break;
      case LobbyRoomId.southPromenade:
        lamps.addAll(const [
          (pos: Offset(768, 320), radius: 190, color: Color(0xFFBAE6FD)),
          (pos: Offset(768, 660), radius: 190, color: Color(0xFFBAE6FD)),
        ]);
        break;
      case LobbyRoomId.park:
        lamps.addAll(const [
          (pos: Offset(768, 480), radius: 230, color: Color(0xFF38BDF8)),
          (pos: Offset(348, 430), radius: 185, color: Color(0xFFFBBF24)),
          (pos: Offset(1188, 430), radius: 185, color: Color(0xFFFBBF24)),
          (pos: Offset(768, 900), radius: 210, color: Color(0xFFF59E0B)),
        ]);
        break;
      case LobbyRoomId.canteen:
        lamps.addAll(const [
          (pos: Offset(368, 250), radius: 230, color: Color(0xFFFBBF24)),
          (pos: Offset(1168, 250), radius: 230, color: Color(0xFFFBBF24)),
          (pos: Offset(1152, 560), radius: 210, color: Color(0xFFFDE68A)),
          (pos: Offset(620, 620), radius: 240, color: Color(0xFFFDE68A)),
        ]);
        break;
    }

    // Subtractive night veil with smooth radial lamp cutouts (no harsh yellow circles!)
    final veilAlpha = (room.isOutdoor ? 0.56 : 0.38) * daylight.nightFactor;
    canvas.saveLayer(roomBounds, Paint());
    canvas.drawRect(
      roomBounds,
      Paint()..color = const Color(0xFF060B1A).withValues(alpha: veilAlpha),
    );
    final cutoutPaint = Paint()..blendMode = BlendMode.dstOut;
    for (final l in lamps) {
      cutoutPaint.shader = ui.Gradient.radial(
        l.pos,
        l.radius,
        const [
          Color(0xE8FFFFFF),
          Color(0x66FFFFFF),
          Color(0x00FFFFFF),
        ],
        const [0.0, 0.55, 1.0],
      );
      canvas.drawCircle(l.pos, l.radius, cutoutPaint);
    }
    canvas.restore();

    // Soft additive warm ambient bloom at lamp cores
    final bloomPaint = Paint()..blendMode = BlendMode.plus;
    for (final l in lamps) {
      bloomPaint.shader = ui.Gradient.radial(
        l.pos,
        l.radius * 0.72,
        [
          l.color.withValues(alpha: 0.14 * daylight.nightFactor),
          l.color.withValues(alpha: 0.04 * daylight.nightFactor),
          Colors.transparent,
        ],
        const [0.0, 0.5, 1.0],
      );
      canvas.drawCircle(l.pos, l.radius * 0.72, bloomPaint);
    }

    // Magical blinking golden fireflies drifting across Campus Park at night!
    if (room == LobbyRoomId.park && daylight.nightFactor > 0.45) {
      for (var i = 0; i < 16; i++) {
        final seed = i * 73.1;
        final fx = 220.0 + ((i * 197 + 83) % 1080) + math.sin(timeSec * 0.7 + seed) * 28;
        final fy = 160.0 + ((i * 131 + 47) % 690) + math.cos(timeSec * 0.9 + seed) * 22;
        final pulse = 0.25 + 0.75 * (0.5 + 0.5 * math.sin(timeSec * 2.8 + seed));
        final alpha = pulse * daylight.nightFactor;
        canvas.drawCircle(
          Offset(fx, fy),
          6.0,
          Paint()
            ..color = const Color(0xFFFEF08A).withValues(alpha: alpha * 0.28)
            ..blendMode = BlendMode.plus,
        );
        canvas.drawCircle(
          Offset(fx, fy),
          1.8,
          Paint()..color = const Color(0xFFFEF9C3).withValues(alpha: alpha * 0.95),
        );
      }
    }
  }
}
