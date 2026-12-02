import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'pixelfx_engine.dart';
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
    final lineShadow = Paint()
      ..color = Colors.black.withValues(alpha: 0.24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2;
    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.94)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    // ── 1. HD SEPAK TAKRAW COURT (Top-Left `168, 192, 464, 244`) ──────────
    const sepakRect = Rect.fromLTWH(168, 192, 464, 244);
    // Grounded arena mat outer drop shadow
    canvas.drawRRect(
      RRect.fromRectAndRadius(sepakRect.shift(const Offset(0, 5)), const Radius.circular(9)),
      Paint()..color = Colors.black.withValues(alpha: 0.28),
    );
    // Terracotta tournament run-off border with directional gradient
    canvas.drawRRect(
      RRect.fromRectAndRadius(sepakRect, const Radius.circular(8)),
      Paint()
        ..shader = ui.Gradient.linear(
          sepakRect.topLeft,
          sepakRect.bottomRight,
          isNight
              ? const [Color(0xFFB45309), Color(0xFF7C2D12)]
              : const [Color(0xFFEA580C), Color(0xFF9A3412)],
        ),
    );
    // Vibrant Royal-Cerulean SEA Games playable deck with stadium spotlight sheen
    final sepakInner = sepakRect.deflate(8);
    canvas.drawRRect(
      RRect.fromRectAndRadius(sepakInner, const Radius.circular(5)),
      Paint()
        ..shader = ui.Gradient.radial(
          sepakInner.center,
          sepakInner.width * 0.62,
          isNight
              ? const [Color(0xFF1D4ED8), Color(0xFF172554)]
              : const [Color(0xFF0EA5E9), Color(0xFF0369A1)],
        ),
    );
    // Subtle HD court traction micro-stripes
    final stripePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.045)
      ..strokeWidth = 1.0;
    for (var sx = sepakInner.left + 16; sx < sepakInner.right; sx += 24) {
      canvas.drawLine(
        Offset(sx, sepakInner.top),
        Offset(sx, sepakInner.bottom),
        stripePaint,
      );
    }
    // Crisp beveled court perimeter + center line + Tekong service circles + quarter-circle feeder arcs!
    final sepakPlay = sepakRect.deflate(14);
    canvas.drawRect(sepakPlay.shift(const Offset(0, 1.2)), lineShadow);
    canvas.drawRect(sepakPlay, linePaint);
    // Left & Right Tekong service circles
    canvas.drawCircle(const Offset(290, 314), 17, lineShadow);
    canvas.drawCircle(const Offset(290, 314), 17, linePaint);
    canvas.drawCircle(const Offset(510, 314), 17, lineShadow);
    canvas.drawCircle(const Offset(510, 314), 17, linePaint);
    // Authentic front-net Feeder quarter-circle arcs (`r = 26`)!
    canvas.drawArc(
      Rect.fromCircle(center: const Offset(400, 206), radius: 26),
      0.0,
      math.pi,
      false,
      linePaint,
    );
    canvas.drawArc(
      Rect.fromCircle(center: const Offset(400, 422), radius: 26),
      math.pi,
      math.pi,
      false,
      linePaint,
    );
    // 3D Net Shadow + Tensioned Dark-Weave Mesh + Bright Gold-White Top Tape + Steel Stanchions
    canvas.drawLine(
      const Offset(405, 200),
      const Offset(405, 432),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.34)
        ..strokeWidth = 5.0,
    );
    canvas.drawRect(
      const Rect.fromLTWH(396, 198, 8, 232),
      Paint()..color = const Color(0xFF0F172A).withValues(alpha: 0.62),
    );
    for (var ny = 202.0; ny < 428.0; ny += 8) {
      canvas.drawLine(
        Offset(396, ny),
        Offset(404, ny),
        Paint()
          ..color = const Color(0xFFE2E8F0).withValues(alpha: 0.55)
          ..strokeWidth = 1.0,
      );
    }
    canvas.drawLine(
      const Offset(400, 198),
      const Offset(400, 430),
      Paint()
        ..color = const Color(0xFFFEF9C3)
        ..strokeWidth = 3.2,
    );
    for (final py in const [196.0, 432.0]) {
      canvas.drawCircle(
        Offset(402, py + 2),
        6.0,
        Paint()..color = Colors.black.withValues(alpha: 0.35),
      );
      canvas.drawCircle(
        Offset(400, py),
        5.5,
        Paint()..color = const Color(0xFF334155),
      );
      canvas.drawCircle(
        Offset(398.8, py - 1.2),
        2.0,
        Paint()..color = const Color(0xFFCBD5E1),
      );
    }

    // ── 2. HD BADMINTON COURT (Bottom-Left `168, 556, 464, 252`) ──────────
    const badmRect = Rect.fromLTWH(168, 556, 464, 252);
    canvas.drawRRect(
      RRect.fromRectAndRadius(badmRect.shift(const Offset(0, 5)), const Radius.circular(9)),
      Paint()..color = Colors.black.withValues(alpha: 0.28),
    );
    // Deep forest outer mat border
    canvas.drawRRect(
      RRect.fromRectAndRadius(badmRect, const Radius.circular(8)),
      Paint()
        ..color = isNight ? const Color(0xFF022C22) : const Color(0xFF047857),
    );
    // BWF Tournament Emerald-Jade Mat with overhead arena spotlight gradient!
    final badmInner = badmRect.deflate(6);
    canvas.drawRRect(
      RRect.fromRectAndRadius(badmInner, const Radius.circular(5)),
      Paint()
        ..shader = ui.Gradient.radial(
          badmInner.center,
          badmInner.width * 0.64,
          isNight
              ? const [Color(0xFF065F46), Color(0xFF022C22)]
              : const [Color(0xFF10B981), Color(0xFF047857)],
        ),
    );
    // Subtle HD mat sheen bands
    for (var bx = badmInner.left + 20; bx < badmInner.right; bx += 28) {
      canvas.drawLine(
        Offset(bx, badmInner.top),
        Offset(bx, badmInner.bottom),
        stripePaint,
      );
    }
    final badmPlay = badmRect.deflate(12);
    canvas.drawRect(badmPlay.shift(const Offset(0, 1.2)), lineShadow);
    canvas.drawRect(badmPlay, linePaint);
    // Singles/Doubles tramlines, short service lines & back doubles service lines!
    canvas.drawLine(const Offset(180, 586), const Offset(620, 586), linePaint);
    canvas.drawLine(const Offset(180, 778), const Offset(620, 778), linePaint);
    canvas.drawLine(const Offset(202, 568), const Offset(202, 796), linePaint);
    canvas.drawLine(const Offset(598, 568), const Offset(598, 796), linePaint);
    canvas.drawLine(const Offset(346, 568), const Offset(346, 796), linePaint);
    canvas.drawLine(const Offset(454, 568), const Offset(454, 796), linePaint);
    canvas.drawLine(const Offset(180, 682), const Offset(346, 682), linePaint);
    canvas.drawLine(const Offset(454, 682), const Offset(620, 682), linePaint);
    // 3D Badminton Net with mesh shadow, crisp diamond weave & steel posts
    canvas.drawLine(
      const Offset(405, 564),
      const Offset(405, 804),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.30)
        ..strokeWidth = 4.5,
    );
    canvas.drawRect(
      const Rect.fromLTWH(397, 562, 6, 240),
      Paint()..color = const Color(0xFF0F172A).withValues(alpha: 0.45),
    );
    for (var ny = 566.0; ny < 800.0; ny += 8) {
      canvas.drawLine(
        Offset(397, ny),
        Offset(403, ny),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.48)
          ..strokeWidth = 0.9,
      );
    }
    canvas.drawLine(
      const Offset(400, 562),
      const Offset(400, 802),
      Paint()
        ..color = Colors.white
        ..strokeWidth = 3.0,
    );
    for (final py in const [560.0, 804.0]) {
      canvas.drawCircle(
        Offset(400, py),
        5.0,
        Paint()..color = const Color(0xFF1E293B),
      );
      canvas.drawCircle(
        Offset(399, py - 1),
        1.8,
        Paint()..color = const Color(0xFFE2E8F0),
      );
    }

    // ── 3. ENLARGED HD TABLE TENNIS ARENA (`768, 160, 520, 292`) ──────────
    // Over 5× larger Tournament Ping-Pong Table (`916, 224, 224, 160`) — crisp HD arcade centerpiece!
    const ttFloor = Rect.fromLTWH(768, 160, 520, 292);
    canvas.drawRRect(
      RRect.fromRectAndRadius(ttFloor.shift(const Offset(0, 5)), const Radius.circular(10)),
      Paint()..color = Colors.black.withValues(alpha: 0.30),
    );
    // ITTF Arena Crimson-Ruby Border & Cushioned Mat with Arena Spotlight Radial Glow!
    canvas.drawRRect(
      RRect.fromRectAndRadius(ttFloor, const Radius.circular(10)),
      Paint()
        ..color = isNight ? const Color(0xFF4C0519) : const Color(0xFF881337),
    );
    final ttInner = ttFloor.deflate(7);
    canvas.drawRRect(
      RRect.fromRectAndRadius(ttInner, const Radius.circular(7)),
      Paint()
        ..shader = ui.Gradient.radial(
          ttInner.center,
          ttInner.width * 0.62,
          isNight
              ? const [Color(0xFF881337), Color(0xFF3F0D22)]
              : const [Color(0xFFE11D48), Color(0xFF9F1239)],
        ),
    );
    // Crisp tournament arena surround line
    canvas.drawRRect(
      RRect.fromRectAndRadius(ttFloor.deflate(10), const Radius.circular(6)),
      Paint()
        ..color = const Color(0xFFF8FAFC).withValues(alpha: 0.82)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // ENLARGED HD 3D TOURNAMENT PING-PONG TABLE (`916..1140, 224..384` -> 224×160 px!)
    const tableRect = Rect.fromLTWH(916, 224, 224, 160);
    // Grounded soft 3D shadow directly beneath the big table
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(912, 244, 232, 164),
        const Radius.circular(8),
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.38),
    );
    // Heavy-duty steel folding undercarriage, legs, crossbar & castor wheels!
    final metalDark = Paint()..color = const Color(0xFF0F172A);
    final metalMid = Paint()..color = const Color(0xFF475569);
    canvas.drawRect(const Rect.fromLTWH(930, 384, 10, 22), metalDark);
    canvas.drawRect(const Rect.fromLTWH(1116, 384, 10, 22), metalDark);
    canvas.drawRect(const Rect.fromLTWH(1018, 384, 20, 18), metalDark);
    canvas.drawRect(const Rect.fromLTWH(940, 394, 176, 5), metalMid);
    canvas.drawCircle(const Offset(1022, 404), 4.0, metalMid);
    canvas.drawCircle(const Offset(1034, 404), 4.0, metalMid);

    // 3D Beveled Table Side Apron (deep navy + metallic trim stripe)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(916, 380, 224, 14),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFF0F172A),
    );
    canvas.drawRect(
      const Rect.fromLTWH(918, 381, 220, 6),
      Paint()..color = const Color(0xFF1E3A8A),
    );
    canvas.drawRect(
      const Rect.fromLTWH(918, 387, 220, 2),
      Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 0.55),
    );

    // HD ITTF Royal-Blue Matte Tabletop with Diagonal Stadium Light Reflection!
    canvas.drawRRect(
      RRect.fromRectAndRadius(tableRect, const Radius.circular(3)),
      Paint()
        ..shader = ui.Gradient.linear(
          tableRect.topLeft,
          tableRect.bottomRight,
          isNight
              ? const [Color(0xFF1E40AF), Color(0xFF172554)]
              : const [Color(0xFF2563EB), Color(0xFF1D4ED8), Color(0xFF1E3A8A)],
          isNight ? const [0.0, 1.0] : const [0.0, 0.55, 1.0],
        ),
    );
    // Subtle diagonal overhead stadium specular highlight ribbon across tabletop
    final sheenPath = Path()
      ..moveTo(936, 226)
      ..lineTo(1002, 226)
      ..lineTo(954, 382)
      ..lineTo(918, 382)
      ..close();
    canvas.drawPath(
      sheenPath,
      Paint()..color = Colors.white.withValues(alpha: isNight ? 0.05 : 0.10),
    );
    // Crisp beveled outer metallic frame + tournament white border + center doubles stripe!
    canvas.drawRRect(
      RRect.fromRectAndRadius(tableRect, const Radius.circular(3)),
      Paint()
        ..color = const Color(0xFF93C5FD).withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    canvas.drawRect(
      tableRect.deflate(5),
      Paint()
        ..color = const Color(0xFFF8FAFC)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6,
    );
    canvas.drawLine(
      const Offset(921, 304),
      const Offset(1135, 304),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.88)
        ..strokeWidth = 1.8,
    );

    // Elevated HD 3D Ping-Pong Mesh Net + Steel Clamp Brackets (`x = 1028`, `y = 214..394`)!
    // Cast net shadow onto blue tabletop
    canvas.drawRect(
      const Rect.fromLTWH(1031, 224, 6, 160),
      Paint()..color = Colors.black.withValues(alpha: 0.28),
    );
    // Steel screw-clamp brackets top & bottom
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(1023, 212, 10, 12),
        const Radius.circular(2),
      ),
      metalDark,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(1023, 384, 10, 12),
        const Radius.circular(2),
      ),
      metalDark,
    );
    // Taut dark nylon mesh webbing + crisp woven rungs + pure white top net tape!
    canvas.drawRect(
      const Rect.fromLTWH(1024, 218, 8, 172),
      Paint()..color = const Color(0xFF0F172A).withValues(alpha: 0.72),
    );
    for (var ny = 222.0; ny <= 386.0; ny += 6.0) {
      canvas.drawLine(
        Offset(1024, ny),
        Offset(1032, ny),
        Paint()
          ..color = const Color(0xFFCBD5E1).withValues(alpha: 0.65)
          ..strokeWidth = 1.0,
      );
    }
    canvas.drawRect(
      const Rect.fromLTWH(1026.5, 216, 3.0, 176),
      Paint()..color = const Color(0xFFF8FAFC),
    );

    // Subtle inlaid hardwood court crests (non-intrusive architectural floor paint!)
    _paintCourtInlayTitle(canvas, 'SEPAK TAKRAW • 3v3', const Offset(400, 180));
    _paintCourtInlayTitle(canvas, 'BADMINTON • 1v1 / 2v2', const Offset(400, 544));
    _paintCourtInlayTitle(canvas, 'TABLE TENNIS • 1v1', const Offset(1028, 148));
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
  //  2. CAMPUS PARK PIXELFX CASCADING STONE FOUNTAIN & ARTICULATED KOI POND
  // ═══════════════════════════════════════════════════════════════════════

  static void paintParkFountainAndFishes(
    Canvas canvas, {
    required double timeSec,
    required double nightFactor,
  }) {
    const basinRect = Rect.fromLTWH(640, 396, 256, 168);
    final basinRRect = RRect.fromRectAndRadius(basinRect, const Radius.circular(46));
    final pxFill = Paint()..isAntiAlias = false;
    final pxGlow = Paint()
      ..blendMode = BlendMode.plus
      ..isAntiAlias = false;

    // 1. Chiseled Multi-Block Limestone Coping Rim & Ground Contact Shadow
    canvas.drawRRect(
      basinRRect.shift(const Offset(2, 6)).inflate(11),
      Paint()..color = Colors.black.withValues(alpha: 0.30),
    );
    // Dark bottom-right stone bevel
    canvas.drawRRect(
      basinRRect.inflate(10),
      Paint()..color = const Color(0xFF57534E),
    );
    // Warm chiseled stone body
    canvas.drawRRect(
      basinRRect.inflate(8),
      Paint()..color = Color.lerp(const Color(0xFFA8A29E), const Color(0xFF57534E), nightFactor * 0.45)!,
    );
    // Top-left sunlit stone coping highlight
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        basinRect.inflate(6).shift(const Offset(-1, -1)),
        const Radius.circular(48),
      ),
      Paint()
        ..color = Color.lerp(const Color(0xFFE7E5E4), const Color(0xFF94A3B8), nightFactor * 0.55)!
            .withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    // Chiseled mortar joints around coping stone perimeter
    final jointPaint = Paint()
      ..color = const Color(0xFF44403C).withValues(alpha: 0.55)
      ..strokeWidth = 1.4;
    for (var i = 0; i < 16; i++) {
      final a = (i / 16.0) * math.pi * 2.0;
      final ix = 768.0 + math.cos(a) * 124.0;
      final iy = 480.0 + math.sin(a) * 80.0;
      final ox = 768.0 + math.cos(a) * 134.0;
      final oy = 480.0 + math.sin(a) * 88.0;
      canvas.drawLine(Offset(ix, iy), Offset(ox, oy), jointPaint);
    }

    // 2. Stepped Deep Pixel Water Basin (Outer Shallow Turquoise -> Mid Cerulean -> Deep Center)
    final waterShallow = Color.lerp(const Color(0xFF38BDF8), const Color(0xFF0E7490), nightFactor)!;
    final waterMid = Color.lerp(const Color(0xFF0284C7), const Color(0xFF0C4A6E), nightFactor)!;
    final waterDeep = Color.lerp(const Color(0xFF0369A1), const Color(0xFF082F49), nightFactor)!;

    // Inner sunken stone wall lip
    canvas.drawRRect(
      basinRRect.inflate(1.5),
      Paint()..color = const Color(0xFF292524).withValues(alpha: 0.65),
    );
    canvas.drawRRect(basinRRect, Paint()..color = waterShallow);
    canvas.drawRRect(
      RRect.fromRectAndRadius(basinRect.deflate(9), const Radius.circular(38)),
      Paint()..color = waterMid,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(basinRect.deflate(24), const Radius.circular(28)),
      Paint()..color = waterDeep,
    );

    // Subtle animated underwater caustic wave bands (quantized 2px pixel bars!)
    pxFill.color = const Color(0xFFBAE6FD).withValues(alpha: 0.14 * (1.0 - nightFactor * 0.4));
    for (var row = 0; row < 6; row++) {
      final wy = 418.0 + row * 22.0;
      final waveShift = math.sin(timeSec * 1.8 + row * 1.3) * 10.0;
      canvas.drawRect(Rect.fromLTWH(684 + waveShift, wy, 36, 2), pxFill);
      canvas.drawRect(Rect.fromLTWH(798 - waveShift, wy + 8, 42, 2), pxFill);
    }

    // Nighttime warm underwater fountain uplighting (additive BlendMode.plus)
    if (nightFactor > 0.15) {
      pxGlow.color = const Color(0xFF38BDF8).withValues(alpha: 0.24 * nightFactor);
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(768, 480), width: 148, height: 96),
        pxGlow,
      );
    }

    // 3. Articulated Pixel-Art Swimming Koi Fishes (9 Authentic Varieties with Sinuous Flex!)
    const koiSpecs = <({
      Color base,
      Color mark,
      Color fin,
      double rx,
      double ry,
      double speed,
      double dir,
      double phase,
      double scale,
      bool tancho,
    })>[
      (base: Color(0xFFF8FAFC), mark: Color(0xFFDC2626), fin: Color(0xFFE2E8F0), rx: 94, ry: 54, speed: 0.42, dir: 1, phase: 0.0, scale: 1.05, tancho: false), // Kohaku
      (base: Color(0xFFFACC15), mark: Color(0xFFF59E0B), fin: Color(0xFFFEF08A), rx: 82, ry: 46, speed: 0.48, dir: -1, phase: 1.1, scale: 0.96, tancho: false), // Yamabuki Gold
      (base: Color(0xFFF8FAFC), mark: Color(0xFFEF4444), fin: Color(0xFFCBD5E1), rx: 102, ry: 56, speed: 0.36, dir: 1, phase: 2.2, scale: 1.00, tancho: true), // Tancho Red Crown
      (base: Color(0xFFF97316), mark: Color(0xFF0F172A), fin: Color(0xFFFED7AA), rx: 74, ry: 40, speed: 0.54, dir: -1, phase: 3.1, scale: 0.92, tancho: false), // Hi Utsuri
      (base: Color(0xFFF8FAFC), mark: Color(0xFFEA580C), fin: Color(0xFFF1F5F9), rx: 90, ry: 50, speed: 0.40, dir: 1, phase: 4.0, scale: 1.02, tancho: false), // Sanke
      (base: Color(0xFFFDE047), mark: Color(0xFFEA580C), fin: Color(0xFFFEF9C3), rx: 68, ry: 36, speed: 0.50, dir: 1, phase: 4.9, scale: 0.86, tancho: false), // Kin Matsuba
      (base: Color(0xFFFB7185), mark: Color(0xFFF8FAFC), fin: Color(0xFFFECDD3), rx: 98, ry: 52, speed: 0.38, dir: -1, phase: 5.7, scale: 0.94, tancho: false), // Sakura Ogon
      (base: Color(0xFFE0F2FE), mark: Color(0xFF38BDF8), fin: Color(0xFFFFFFFF), rx: 78, ry: 44, speed: 0.46, dir: 1, phase: 0.6, scale: 0.90, tancho: false), // Asagi Platinum
      (base: Color(0xFFEA580C), mark: Color(0xFFFACC15), fin: Color(0xFFFDE68A), rx: 86, ry: 48, speed: 0.44, dir: -1, phase: 2.7, scale: 0.98, tancho: false), // Orenji Ogon
    ];

    for (var i = 0; i < koiSpecs.length; i++) {
      final k = koiSpecs[i];
      final ang = timeSec * k.speed * k.dir + k.phase;
      // Gentle natural figure-eight wobble so Koi glide organically rather than robotic circles
      final wobble = math.sin(ang * 2.0 + i) * 7.5;
      final fx = 768.0 + math.cos(ang) * (k.rx + wobble);
      final fy = 480.0 + math.sin(ang) * (k.ry + wobble * 0.5);
      // Tangent heading via finite-difference so orientation ALWAYS matches velocity!
      const eps = 0.04;
      final angNext = ang + eps * k.dir;
      final wobbleNext = math.sin(angNext * 2.0 + i) * 7.5;
      final nx = 768.0 + math.cos(angNext) * (k.rx + wobbleNext);
      final ny = 480.0 + math.sin(angNext) * (k.ry + wobbleNext * 0.5);
      final heading = math.atan2(ny - fy, nx - fx);

      _paintArticulatedPixelKoi(
        canvas,
        pos: Offset(fx, fy),
        heading: heading,
        baseColor: k.base,
        markingColor: k.mark,
        finColor: k.fin,
        scale: k.scale,
        tanchoCrown: k.tancho,
        swimPhase: timeSec * 8.2 + i * 1.7,
        nightFactor: nightFactor,
      );
    }

    // 4. Notched Pixel Lily Pads & Layered Lotus Blossoms
    final bob = math.sin(timeSec * 1.8) * 1.4;
    _paintPixelLilyPad(canvas, Offset(678, 434 + bob), radius: 13.0, hasLotus: true, flip: false);
    _paintPixelLilyPad(canvas, Offset(696, 450 - bob * 0.7), radius: 9.0, hasLotus: false, flip: true);
    _paintPixelLilyPad(canvas, Offset(856, 524 - bob), radius: 12.5, hasLotus: true, flip: true);
    _paintPixelLilyPad(canvas, Offset(838, 536 + bob * 0.6), radius: 8.5, hasLotus: false, flip: false);

    // 5. Concentric Expanding Splash Ripples where the 4 main water streams land in the pond!
    const splashPoints = <Offset>[
      Offset(728, 474),
      Offset(808, 474),
      Offset(744, 496),
      Offset(792, 496),
    ];
    for (var s = 0; s < splashPoints.length; s++) {
      final sp = splashPoints[s];
      for (var ring = 0; ring < 2; ring++) {
        final p = ((timeSec * 1.15 + s * 0.23 + ring * 0.5) % 1.0);
        final inv = 1.0 - p;
        final eased = 1.0 - inv * inv * inv;
        final alpha = (1.0 - p) * 0.62;
        canvas.drawOval(
          Rect.fromCenter(center: sp, width: 8.0 + eased * 32.0, height: 4.0 + eased * 16.0),
          Paint()
            ..color = const Color(0xFFE0F2FE).withValues(alpha: alpha)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
      }
    }

    // 6. Sculpted Two-Tier Carved Stone Fountain Pedestal (`center: 768, 480`)
    final stoneDark = Color.lerp(const Color(0xFF57534E), const Color(0xFF334155), nightFactor * 0.45)!;
    final stoneMid = Color.lerp(const Color(0xFFA8A29E), const Color(0xFF64748B), nightFactor * 0.45)!;
    final stoneLight = Color.lerp(const Color(0xFFE7E5E4), const Color(0xFF94A3B8), nightFactor * 0.45)!;

    // Pedestal underwater shadow + octagonal submerged plinth
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(768, 490), width: 70, height: 38),
      Paint()..color = Colors.black.withValues(alpha: 0.28),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(768, 484), width: 62, height: 34),
      Paint()..color = stoneDark,
    );
    // Lower scalloped stone catch-basin (with gleaming water inside!)
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(768, 476), width: 58, height: 28),
      Paint()..color = stoneMid,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(768, 474), width: 52, height: 22),
      Paint()..color = stoneLight,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(768, 474), width: 44, height: 16),
      Paint()..color = waterShallow,
    );

    // Fluted center column
    pxFill.color = stoneDark;
    canvas.drawRect(const Rect.fromLTWH(760, 444, 16, 30), pxFill);
    pxFill.color = stoneMid;
    canvas.drawRect(const Rect.fromLTWH(761, 444, 12, 28), pxFill);
    pxFill.color = stoneLight;
    canvas.drawRect(const Rect.fromLTWH(762, 444, 4, 28), pxFill);

    // Upper carved bowl + turquoise water pool + finial spout
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(768, 445), width: 36, height: 18),
      Paint()..color = stoneDark,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(768, 442), width: 34, height: 15),
      Paint()..color = stoneLight,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(768, 442), width: 26, height: 10),
      Paint()..color = const Color(0xFF7DD3FC),
    );
    // Top finial nozzle
    pxFill.color = stoneDark;
    canvas.drawRect(const Rect.fromLTWH(764, 430, 8, 12), pxFill);
    pxFill.color = stoneLight;
    canvas.drawRect(const Rect.fromLTWH(765, 430, 4, 10), pxFill);
    canvas.drawCircle(const Offset(768, 429), 4.0, Paint()..color = stoneLight);

    // 7. Shimmering Waterfall Curtain Sheets spilling smoothly from the upper bowl -> lower bowl -> pond!
    final sheetShift = (timeSec * 28.0) % 8.0;
    for (final cx in const <double>[754, 762, 774, 782]) {
      // Upper bowl spill curtain
      pxFill.color = const Color(0xFF38BDF8).withValues(alpha: 0.78);
      canvas.drawRect(Rect.fromLTWH(cx - 2, 448, 4, 24), pxFill);
      pxFill.color = const Color(0xFFE0F2FE).withValues(alpha: 0.88);
      for (var wy = 448.0 + (sheetShift % 6.0); wy < 470.0; wy += 6.0) {
        canvas.drawRect(Rect.fromLTWH(cx - 1, wy, 2, 3), pxFill);
      }
    }
    for (final cx in const <double>[746, 756, 768, 780, 790]) {
      // Lower basin spill curtain into Koi pond
      pxFill.color = const Color(0xFF7DD3FC).withValues(alpha: 0.72);
      canvas.drawRect(Rect.fromLTWH(cx - 2, 480, 4, 14), pxFill);
      pxFill.color = Colors.white.withValues(alpha: 0.85);
      canvas.drawRect(
        Rect.fromLTWH(cx - 1, 481 + ((sheetShift + cx) % 6.0), 2, 3),
        pxFill,
      );
    }

    // 8. Continuous Arching Parabolic Water Jets (SMOOTH CASCADING STREAMS — ZERO DOTS!)
    const jetConfigs = <({double dx, double peakH, double endY, double width})>[
      (dx: -40.0, peakH: 30.0, endY: 474.0, width: 4.2), // Far-Left arch into pond
      (dx: 40.0, peakH: 30.0, endY: 474.0, width: 4.2),  // Far-Right arch into pond
      (dx: -24.0, peakH: 24.0, endY: 496.0, width: 3.6), // Front-Left arch into pond
      (dx: 24.0, peakH: 24.0, endY: 496.0, width: 3.6),  // Front-Right arch into pond
      (dx: -13.0, peakH: 20.0, endY: 443.0, width: 3.0), // Inner-Left into upper bowl
      (dx: 13.0, peakH: 20.0, endY: 443.0, width: 3.0),  // Inner-Right into upper bowl
    ];

    const spoutOrigin = Offset(768.0, 428.0);
    for (var j = 0; j < jetConfigs.length; j++) {
      final jc = jetConfigs[j];
      final jetPath = Path()..moveTo(spoutOrigin.dx, spoutOrigin.dy);
      final ctrlX = spoutOrigin.dx + jc.dx * 0.52;
      final ctrlY = spoutOrigin.dy - jc.peakH;
      final endX = spoutOrigin.dx + jc.dx;
      final endY = jc.endY;
      jetPath.quadraticBezierTo(ctrlX, ctrlY, endX, endY);

      // Outer translucent cerulean water volume
      canvas.drawPath(
        jetPath,
        Paint()
          ..color = const Color(0xFF38BDF8).withValues(alpha: 0.65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = jc.width
          ..strokeCap = StrokeCap.round,
      );
      // Inner bright aqua continuous core
      canvas.drawPath(
        jetPath,
        Paint()
          ..color = const Color(0xFFBAE6FD).withValues(alpha: 0.88)
          ..style = PaintingStyle.stroke
          ..strokeWidth = jc.width * 0.52
          ..strokeCap = StrokeCap.round,
      );

      // Animated flowing white foam highlights racing seamlessly down the continuous stream!
      for (var seg = 0; seg < 3; seg++) {
        final t0 = ((timeSec * 1.45 + seg / 3.0 + j * 0.14) % 1.0);
        final t1 = (t0 + 0.14).clamp(0.0, 1.0);
        Offset bezierAt(double t) {
          final u = 1.0 - t;
          return Offset(
            u * u * spoutOrigin.dx + 2 * u * t * ctrlX + t * t * endX,
            u * u * spoutOrigin.dy + 2 * u * t * ctrlY + t * t * endY,
          );
        }
        canvas.drawLine(
          bezierAt(t0),
          bezierAt(t1),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.92 * (1.0 - t0 * 0.35))
            ..strokeWidth = 1.6
            ..strokeCap = StrokeCap.round,
        );
      }

      // PixelFX animated white splash crown where the stream plunges into the water!
      final crownPulse = 0.5 + 0.5 * math.sin(timeSec * 11.0 + j * 1.7);
      pxFill.color = const Color(0xFFE0F2FE).withValues(alpha: 0.92);
      canvas.drawRect(Rect.fromCenter(center: Offset(endX, endY), width: 10 + crownPulse * 4, height: 3), pxFill);
      pxFill.color = Colors.white;
      canvas.drawRect(Rect.fromLTWH(endX - 4, endY - 3 - crownPulse * 2, 2, 3), pxFill);
      canvas.drawRect(Rect.fromLTWH(endX + 2, endY - 3 - (1.0 - crownPulse) * 2, 2, 3), pxFill);
      // Subtle additive sparkle glint at spout apex & splash
      pxGlow.color = const Color(0xFFE0F2FE).withValues(alpha: 0.25 + 0.15 * crownPulse);
      canvas.drawRect(Rect.fromCenter(center: Offset(endX, endY - 1), width: 12, height: 6), pxGlow);
    }

    // Center finial plume crown + additive light shimmer
    final plumePulse = math.sin(timeSec * 9.0) * 2.0;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(768, 425 - plumePulse * 0.4), width: 12, height: 7),
      Paint()..color = const Color(0xFFE0F2FE).withValues(alpha: 0.92),
    );
    pxGlow.color = const Color(0xFFFFFFFF).withValues(alpha: 0.34);
    canvas.drawCircle(const Offset(768, 425), 8, pxGlow);
  }

  /// Renders a hand-crafted articulated 3-segment PixelFX Koi fish with sinuous spine flex,
  /// sweeping pectoral fins, forked caudal tail, distinct Koi markings, and underwater shadow!
  static void _paintArticulatedPixelKoi(
    Canvas canvas, {
    required Offset pos,
    required double heading,
    required Color baseColor,
    required Color markingColor,
    required Color finColor,
    required double scale,
    required bool tanchoCrown,
    required double swimPhase,
    required double nightFactor,
  }) {
    final s = scale;
    final bodyFlex = math.sin(swimPhase) * 2.1 * s;
    final tailFlex = math.sin(swimPhase - 1.15) * 3.6 * s;
    final finSweep = math.sin(swimPhase * 0.85) * 0.30;

    canvas.save();
    canvas.translate(pos.dx, pos.dy);

    // Soft underwater wake ripple trailing behind the Koi
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(-math.cos(heading) * 10 * s, -math.sin(heading) * 10 * s),
        width: 11 * s,
        height: 5 * s,
      ),
      Paint()
        ..color = const Color(0xFFE0F2FE).withValues(alpha: 0.22 * (1.0 - nightFactor * 0.4))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // 1. Underwater Depth Drop Shadow (offset straight down in world space!)
    canvas.save();
    canvas.translate(0, 6.0 * s);
    canvas.rotate(heading);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 15 * s, height: 6.2 * s),
      Paint()..color = const Color(0xFF042F2E).withValues(alpha: 0.26),
    );
    canvas.restore();

    // 2. Articulated Koi Body in local swim space (`+X` is forward nose!)
    canvas.rotate(heading);
    final fill = Paint()..isAntiAlias = false;

    // Sweeping translucent side pectoral fins
    for (final side in const <double>[-1.0, 1.0]) {
      canvas.save();
      canvas.translate(2.5 * s, side * 2.6 * s);
      canvas.rotate(side * (0.55 + finSweep));
      final finPath = Path()
        ..moveTo(0, 0)
        ..lineTo(-4.8 * s, side * 3.6 * s)
        ..lineTo(-6.2 * s, side * 1.0 * s)
        ..close();
      canvas.drawPath(
        finPath,
        Paint()..color = finColor.withValues(alpha: 0.78),
      );
      canvas.restore();
    }

    // Forked oscillating caudal tail fin
    final tailBase = Offset(-7.2 * s, bodyFlex * 0.65);
    final tailTipY = tailFlex;
    final tailPath = Path()
      ..moveTo(tailBase.dx, tailBase.dy - 1.2 * s)
      ..lineTo(-13.8 * s, tailTipY - 4.2 * s)
      ..lineTo(-11.2 * s, tailTipY)
      ..lineTo(-13.8 * s, tailTipY + 4.2 * s)
      ..lineTo(tailBase.dx, tailBase.dy + 1.2 * s)
      ..close();
    canvas.drawPath(
      tailPath,
      Paint()..color = finColor.withValues(alpha: 0.88),
    );

    // Tapered rear tail-peduncle segment (flexes with `bodyFlex`)
    final rearPath = Path()
      ..moveTo(-1.0 * s, -3.2 * s)
      ..quadraticBezierTo(-4.5 * s, bodyFlex * 0.5 - 2.4 * s, tailBase.dx, tailBase.dy - 1.3 * s)
      ..lineTo(tailBase.dx, tailBase.dy + 1.3 * s)
      ..quadraticBezierTo(-4.5 * s, bodyFlex * 0.5 + 2.4 * s, -1.0 * s, 3.2 * s)
      ..close();
    canvas.drawPath(rearPath, Paint()..color = baseColor);

    // Broad sculpted Koi shoulders & rounded head (`-2..+8.5`)
    final headBody = Path()
      ..moveTo(8.5 * s, 0)
      ..quadraticBezierTo(6.5 * s, -4.0 * s, 0.5 * s, -3.8 * s)
      ..lineTo(-2.2 * s, -3.1 * s)
      ..lineTo(-2.2 * s, 3.1 * s)
      ..lineTo(0.5 * s, 3.8 * s)
      ..quadraticBezierTo(6.5 * s, 4.0 * s, 8.5 * s, 0)
      ..close();
    canvas.drawPath(headBody, Paint()..color = baseColor);

    // Authentic Koi dorsal markings (Tancho red crown OR Kohaku/Calico saddles!)
    fill.color = markingColor;
    if (tanchoCrown) {
      canvas.drawCircle(Offset(4.2 * s, 0), 2.1 * s, fill);
    } else {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(2.0 * s, -0.4 * s), width: 5.5 * s, height: 4.4 * s),
        fill,
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(-4.2 * s, bodyFlex * 0.35), width: 4.2 * s, height: 2.8 * s),
        fill,
      );
    }

    // Crisp white dorsal fin spine highlight along the back
    canvas.drawLine(
      Offset(2.5 * s, 0),
      Offset(-5.0 * s, bodyFlex * 0.45),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.72)
        ..strokeWidth = 1.2 * s
        ..strokeCap = StrokeCap.round,
    );

    // Tiny crisp dark pixel eyes near snout
    fill.color = const Color(0xFF0F172A);
    canvas.drawRect(Rect.fromLTWH(5.2 * s, -2.5 * s, 1.5 * s, 1.5 * s), fill);
    canvas.drawRect(Rect.fromLTWH(5.2 * s, 1.0 * s, 1.5 * s, 1.5 * s), fill);

    canvas.restore();
  }

  /// Renders a notched pixel-art Lily Pad with optional layered pink/white Lotus flower.
  static void _paintPixelLilyPad(
    Canvas canvas,
    Offset center, {
    required double radius,
    required bool hasLotus,
    required bool flip,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    if (flip) canvas.scale(-1, 1);

    // Underwater pad shadow
    canvas.drawCircle(
      const Offset(1, 2.5),
      radius,
      Paint()..color = Colors.black.withValues(alpha: 0.22),
    );
    // Notched lily pad wedge
    final padPath = Path()
      ..moveTo(0, 0)
      ..arcTo(
        Rect.fromCircle(center: Offset.zero, radius: radius),
        0.38,
        math.pi * 2.0 - 0.72,
        false,
      )
      ..close();
    canvas.drawPath(padPath, Paint()..color = const Color(0xFF15803D));
    canvas.drawPath(
      padPath,
      Paint()
        ..color = const Color(0xFF4ADE80).withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    if (hasLotus) {
      for (var p = 0; p < 6; p++) {
        final a = (p / 6.0) * math.pi * 2.0;
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(math.cos(a) * 3.5, math.sin(a) * 3.5 - 1),
            width: 5.0,
            height: 3.2,
          ),
          Paint()..color = p.isEven ? const Color(0xFFF472B6) : const Color(0xFFFBCFE8),
        );
      }
      canvas.drawCircle(
        const Offset(0, -1),
        2.0,
        Paint()..color = const Color(0xFFFACC15),
      );
    }
    canvas.restore();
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

  /// Renders a visible pixel-art Hotdog, Palamig cup, or Cafeteria snack/drink in the avatar's hand
  /// that visibly depletes bite-by-bite / sip-by-sip (`remainingFraction` 1.0 -> 0.0) and disappears cleanly!
  static void paintAvatarHeldTreatProp(
    Canvas canvas, {
    required Offset pos,
    required AvatarFacing facing,
    required String? treatId,
    required double timeSec,
    double remainingFraction = 1.0,
  }) {
    final item = findCampusTreatById(treatId);
    if (item == null || remainingFraction <= 0.01) return;

    final frac = remainingFraction.clamp(0.0, 1.0);
    final fadeOut = frac < 0.14 ? (frac / 0.14).clamp(0.0, 1.0) : 1.0;
    final sideX = facing == AvatarFacing.left ? -10.5 : 10.5;
    // Gentle periodic sip/bite raise every ~2.8s
    final sipPhase = (timeSec % 2.8);
    final isTakingBite = sipPhase < 0.65;
    final raiseY =
        isTakingBite ? -math.sin((sipPhase / 0.65) * math.pi) * 5.8 : 0.0;
    final anchor = Offset(pos.dx + sideX, pos.dy - 17.0 + raiseY);
    final px = Paint()..isAntiAlias = false;

    if (item.isDrink) {
      // Clear pixel cup shell whose drink level visibly drains down as `frac` decreases!
      final cupRect = Rect.fromCenter(center: anchor, width: 8.0, height: 11.0);
      canvas.drawRRect(
        RRect.fromRectAndRadius(cupRect, const Radius.circular(2)),
        Paint()..color = const Color(0xFFE2E8F0).withValues(alpha: 0.42 * fadeOut),
      );
      final liquidH = (9.0 * (0.12 + 0.88 * frac)).clamp(1.5, 9.0);
      final liquidRect = Rect.fromLTWH(
        cupRect.left + 1.0,
        cupRect.bottom - 1.0 - liquidH,
        6.0,
        liquidH,
      );
      px.color = Color(item.primaryColor).withValues(alpha: fadeOut);
      canvas.drawRect(liquidRect, px);
      // Cup outline + crisp dome lid + straw
      canvas.drawRRect(
        RRect.fromRectAndRadius(cupRect, const Radius.circular(2)),
        Paint()
          ..color = const Color(0xFF0F172A).withValues(alpha: 0.65 * fadeOut)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
      px.color = Colors.white.withValues(alpha: 0.92 * fadeOut);
      canvas.drawRect(
        Rect.fromCenter(
            center: Offset(anchor.dx, anchor.dy - 5.4), width: 9.0, height: 2.0),
        px,
      );
      canvas.drawLine(
        Offset(anchor.dx + 1, anchor.dy - 5.5),
        Offset(anchor.dx + 3.2, anchor.dy - 11.0),
        Paint()
          ..color = Color(item.accentColor).withValues(alpha: fadeOut)
          ..strokeWidth = 1.6,
      );
    } else if (item.vendorKind == 'hotdog') {
      // Skewered Pinoy hotdog / waffle dog — eaten from top down exposing the bamboo stick!
      canvas.drawLine(
        Offset(anchor.dx, anchor.dy + 4),
        Offset(anchor.dx, anchor.dy - 10),
        Paint()
          ..color = const Color(0xFFFDE68A).withValues(alpha: fadeOut)
          ..strokeWidth = 1.5,
      );
      final biteH = (11.0 * (0.20 + 0.80 * frac)).clamp(2.2, 11.0);
      final dogBottom = anchor.dy + 1.5;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(anchor.dx - 3.0, dogBottom - biteH, 6.0, biteH),
          const Radius.circular(3),
        ),
        Paint()..color = Color(item.primaryColor).withValues(alpha: fadeOut),
      );
      // Marshmallow tip disappears cleanly after the first ~25% is eaten!
      if (frac > 0.72) {
        canvas.drawCircle(
          Offset(anchor.dx, dogBottom - biteH - 1.5),
          2.2,
          Paint()..color = Color(item.accentColor).withValues(alpha: fadeOut),
        );
      }
    } else {
      // Cafeteria meal bowl / sandwich — food mound visibly shrinks as student eats!
      final bowlRect = Rect.fromCenter(center: anchor, width: 11.0, height: 6.5);
      canvas.drawRRect(
        RRect.fromRectAndRadius(bowlRect, const Radius.circular(2.5)),
        Paint()..color = Color(item.primaryColor).withValues(alpha: fadeOut),
      );
      final foodW = (8.5 * (0.18 + 0.82 * frac)).clamp(2.0, 8.5);
      final foodH = (3.2 * (0.30 + 0.70 * frac)).clamp(1.2, 3.2);
      px.color = Color(item.accentColor).withValues(alpha: fadeOut);
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(anchor.dx, anchor.dy - 2.4),
          width: foodW,
          height: foodH,
        ),
        px,
      );
      // Gentle rising pixel steam wisp while hot & fresh (`frac > 0.45`)
      if (frac > 0.45) {
        final steamPhase = (timeSec * 1.4) % 1.0;
        px.color = Colors.white.withValues(alpha: (1.0 - steamPhase) * 0.55);
        canvas.drawRect(
          Rect.fromLTWH(
            anchor.dx + math.sin(timeSec * 5.0) * 2.0 - 1,
            anchor.dy - 6.0 - steamPhase * 8.0,
            2,
            2,
          ),
          px,
        );
      }
    }

    // PixelFX bite crumb / sip sparkle pop while actively eating or drinking!
    if (isTakingBite && sipPhase > 0.22 && sipPhase < 0.56) {
      final p = (sipPhase - 0.22) / 0.34;
      final sparkCol = item.isDrink
          ? const Color(0xFFBAE6FD)
          : Color(item.accentColor);
      px.color = sparkCol.withValues(alpha: (1.0 - p) * 0.85 * fadeOut);
      canvas.drawRect(
        Rect.fromLTWH(anchor.dx + sideX * 0.25 + p * 4, anchor.dy - 4 + p * 5, 2, 2),
        px,
      );
      canvas.drawRect(
        Rect.fromLTWH(anchor.dx - p * 4, anchor.dy - 6 - p * 3, 2, 2),
        px,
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
          (pos: Offset(400, 314), radius: 295, color: Color(0xFFE0F2FE)),
          (pos: Offset(400, 682), radius: 295, color: Color(0xFFE0F2FE)),
          (pos: Offset(1028, 306), radius: 320, color: Color(0xFFE0F2FE)),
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
