import 'dart:math' as math;
import 'package:flutter/material.dart';

import 'pixelfx_engine.dart';
import 'school_lobby_config.dart';

/// ═══════════════════════════════════════════════════════════════════════════
///  PIXELFX SPORTS EQUIPMENT CATALOG & PROCEDURAL PIXEL-ART RENDERER
/// ═══════════════════════════════════════════════════════════════════════════
/// Hand-crafted using `patch-gg/pixelfx` visual rules:
/// - Quantized `2px` pixel grid (`isAntiAlias = false`)
/// - Hard 4-step palette ramps (`darkEdge -> mid -> bright -> hotCore`)
/// - Top-left directional lighting & dark edge contrast for 1x readability
/// - Dual-buffer additive glow (`BlendMode.plus`) for higher-tier equipment!

class SportsGearSpec {
  final String id;
  final String category; // 'sport_badminton' | 'sport_table_tennis' | 'sport_sepak_takraw'
  final PlayerSportActivity sport;
  final String name;
  final String subtitle;
  final int xpCost;
  final bool isStarter;
  final String hexColor;
  final Color primaryColor;
  final Color secondaryColor;
  final Color trimColor;
  final Color glowColor;
  final List<Color> vfxRamp; // 4-step hard PixelFX ramp: [dark, mid, bright, core]

  const SportsGearSpec({
    required this.id,
    required this.category,
    required this.sport,
    required this.name,
    required this.subtitle,
    required this.xpCost,
    required this.isStarter,
    required this.hexColor,
    required this.primaryColor,
    required this.secondaryColor,
    required this.trimColor,
    required this.glowColor,
    required this.vfxRamp,
  });

  String get itemKey => '$category:$id';
}

const List<SportsGearSpec> kSportsGearCatalog = <SportsGearSpec>[
  // ── BADMINTON RACKETS ──────────────────────────────────────────────────
  SportsGearSpec(
    id: 'badm_classic',
    category: 'sport_badminton',
    sport: PlayerSportActivity.badminton,
    name: '🏸 Campus Alloy Racket',
    subtitle: 'Balanced club frame with crisp Sky-Cyan swing wake.',
    xpCost: 0,
    isStarter: true,
    hexColor: '#38BDF8',
    primaryColor: Color(0xFF0284C7),
    secondaryColor: Color(0xFF38BDF8),
    trimColor: Color(0xFF1E293B),
    glowColor: Color(0xFF38BDF8),
    vfxRamp: <Color>[
      Color(0xFF0369A1),
      Color(0xFF0284C7),
      Color(0xFF38BDF8),
      Color(0xFFE0F2FE),
    ],
  ),
  SportsGearSpec(
    id: 'badm_emerald_wind',
    category: 'sport_badminton',
    sport: PlayerSportActivity.badminton,
    name: '🍃 Zephyr Jade Racket',
    subtitle: 'Featherlight emerald alloy with gusting wind PixelFX arcs!',
    xpCost: 80,
    isStarter: false,
    hexColor: '#10B981',
    primaryColor: Color(0xFF059669),
    secondaryColor: Color(0xFF34D399),
    trimColor: Color(0xFF064E3B),
    glowColor: Color(0xFF34D399),
    vfxRamp: <Color>[
      Color(0xFF065F46),
      Color(0xFF10B981),
      Color(0xFF6EE7B7),
      Color(0xFFECFDF5),
    ],
  ),
  SportsGearSpec(
    id: 'badm_crimson_blaze',
    category: 'sport_badminton',
    sport: PlayerSportActivity.badminton,
    name: '🔥 Volcanic Blaze Racket',
    subtitle: 'Obsidian carbon shaft + glowing magma PixelFX smash trails!',
    xpCost: 160,
    isStarter: false,
    hexColor: '#EF4444',
    primaryColor: Color(0xFFDC2626),
    secondaryColor: Color(0xFFF97316),
    trimColor: Color(0xFF18181B),
    glowColor: Color(0xFFF97316),
    vfxRamp: <Color>[
      Color(0xFF991B1B),
      Color(0xFFEF4444),
      Color(0xFFFB923C),
      Color(0xFFFEF08A),
    ],
  ),
  SportsGearSpec(
    id: 'badm_celestial_gold',
    category: 'sport_badminton',
    sport: PlayerSportActivity.badminton,
    name: '👑 Sovereign Sunblade',
    subtitle: 'Royal gold filigree frame with radiant solar PixelFX bursts!',
    xpCost: 280,
    isStarter: false,
    hexColor: '#FACC15',
    primaryColor: Color(0xFFD97706),
    secondaryColor: Color(0xFFFACC15),
    trimColor: Color(0xFF78350F),
    glowColor: Color(0xFFFDE047),
    vfxRamp: <Color>[
      Color(0xFFB45309),
      Color(0xFFF59E0B),
      Color(0xFFFACC15),
      Color(0xFFFFFBEB),
    ],
  ),

  // ── TABLE TENNIS PADDLES ───────────────────────────────────────────────
  SportsGearSpec(
    id: 'tt_classic',
    category: 'sport_table_tennis',
    sport: PlayerSportActivity.tableTennis,
    name: '🏓 Club Red Paddle',
    subtitle: 'Tournament oak handle & crisp crimson sponge rubber.',
    xpCost: 0,
    isStarter: true,
    hexColor: '#EF4444',
    primaryColor: Color(0xFFDC2626),
    secondaryColor: Color(0xFFF87171),
    trimColor: Color(0xFFD97706),
    glowColor: Color(0xFFEF4444),
    vfxRamp: <Color>[
      Color(0xFF991B1B),
      Color(0xFFEF4444),
      Color(0xFFFCA5A5),
      Color(0xFFFFFFFF),
    ],
  ),
  SportsGearSpec(
    id: 'tt_cyber_volt',
    category: 'sport_table_tennis',
    sport: PlayerSportActivity.tableTennis,
    name: '⚡ Cyber Volt Paddle',
    subtitle: 'Neon electric blade that fires crackling cyan spin arcs!',
    xpCost: 80,
    isStarter: false,
    hexColor: '#06B6D4',
    primaryColor: Color(0xFF0891B2),
    secondaryColor: Color(0xFF22D3EE),
    trimColor: Color(0xFF0F172A),
    glowColor: Color(0xFF22D3EE),
    vfxRamp: <Color>[
      Color(0xFF155E75),
      Color(0xFF06B6D4),
      Color(0xFF67E8F9),
      Color(0xFFFFFFFF),
    ],
  ),
  SportsGearSpec(
    id: 'tt_sakura_spin',
    category: 'sport_table_tennis',
    sport: PlayerSportActivity.tableTennis,
    name: '🌸 Sakura Spin Paddle',
    subtitle: 'Rose-blossom composite blade with pink PixelFX curve trails!',
    xpCost: 160,
    isStarter: false,
    hexColor: '#EC4899',
    primaryColor: Color(0xFFDB2777),
    secondaryColor: Color(0xFFF472B6),
    trimColor: Color(0xFFFDE68A),
    glowColor: Color(0xFFF472B6),
    vfxRamp: <Color>[
      Color(0xFF9D174D),
      Color(0xFFEC4899),
      Color(0xFFF9A8D4),
      Color(0xFFFFF1F2),
    ],
  ),
  SportsGearSpec(
    id: 'tt_obsidian_dragon',
    category: 'sport_table_tennis',
    sport: PlayerSportActivity.tableTennis,
    name: '🐉 Dragon Carbon Blade',
    subtitle: 'Obsidian carbon-ply paddle forged with golden dragon aura!',
    xpCost: 280,
    isStarter: false,
    hexColor: '#F59E0B',
    primaryColor: Color(0xFF18181B),
    secondaryColor: Color(0xFFFACC15),
    trimColor: Color(0xFFDC2626),
    glowColor: Color(0xFFFACC15),
    vfxRamp: <Color>[
      Color(0xFF92400E),
      Color(0xFFF59E0B),
      Color(0xFFFDE047),
      Color(0xFFFFFFFF),
    ],
  ),

  // ── SEPAK TAKRAW BOOTS & ANKLE WRAPS ───────────────────────────────────
  SportsGearSpec(
    id: 'sepak_classic',
    category: 'sport_sepak_takraw',
    sport: PlayerSportActivity.sepakTakraw,
    name: '👟 Canvas Sipa Shoes',
    subtitle: 'Reliable campus gym cleats with crisp blue kick arcs.',
    xpCost: 0,
    isStarter: true,
    hexColor: '#38BDF8',
    primaryColor: Color(0xFF1E3A8A),
    secondaryColor: Color(0xFF38BDF8),
    trimColor: Color(0xFFF8FAFC),
    glowColor: Color(0xFF38BDF8),
    vfxRamp: <Color>[
      Color(0xFF0369A1),
      Color(0xFF0284C7),
      Color(0xFF38BDF8),
      Color(0xFFE0F2FE),
    ],
  ),
  SportsGearSpec(
    id: 'sepak_lightning_cleats',
    category: 'sport_sepak_takraw',
    sport: PlayerSportActivity.sepakTakraw,
    name: '⚡ Kidlat Volt Cleats',
    subtitle: 'High-voltage cleats with electric-bolt PixelFX sipa kicks!',
    xpCost: 80,
    isStarter: false,
    hexColor: '#EAB308',
    primaryColor: Color(0xFFCA8A04),
    secondaryColor: Color(0xFFFEF08A),
    trimColor: Color(0xFF0284C7),
    glowColor: Color(0xFF38BDF8),
    vfxRamp: <Color>[
      Color(0xFF0284C7),
      Color(0xFF38BDF8),
      Color(0xFFFEF08A),
      Color(0xFFFFFFFF),
    ],
  ),
  SportsGearSpec(
    id: 'sepak_flame_anklets',
    category: 'sport_sepak_takraw',
    sport: PlayerSportActivity.sepakTakraw,
    name: '🔥 Apoy Striker Wraps',
    subtitle: 'Blazing striker ankle wraps for fiery Sunback Roll Spikes!',
    xpCost: 160,
    isStarter: false,
    hexColor: '#F97316',
    primaryColor: Color(0xFFB91C1C),
    secondaryColor: Color(0xFFF97316),
    trimColor: Color(0xFFFACC15),
    glowColor: Color(0xFFFB923C),
    vfxRamp: <Color>[
      Color(0xFF991B1B),
      Color(0xFFEA580C),
      Color(0xFFFACC15),
      Color(0xFFFFFBEB),
    ],
  ),
  SportsGearSpec(
    id: 'sepak_maharlika_gold',
    category: 'sport_sepak_takraw',
    sport: PlayerSportActivity.sepakTakraw,
    name: '☀️ Maharlika Sun Boots',
    subtitle: 'Philippine sun-gold greaves unleashing royal golden bursts!',
    xpCost: 280,
    isStarter: false,
    hexColor: '#FACC15',
    primaryColor: Color(0xFFB45309),
    secondaryColor: Color(0xFFFACC15),
    trimColor: Color(0xFFFEF08A),
    glowColor: Color(0xFFFDE047),
    vfxRamp: <Color>[
      Color(0xFF92400E),
      Color(0xFFF59E0B),
      Color(0xFFFDE047),
      Color(0xFFFFFFFF),
    ],
  ),
];

SportsGearSpec findSportsGearSpec(String? gearId, PlayerSportActivity sport) {
  if (gearId != null && gearId.isNotEmpty) {
    for (final spec in kSportsGearCatalog) {
      if (spec.id == gearId) return spec;
    }
  }
  for (final spec in kSportsGearCatalog) {
    if (spec.sport == sport && spec.isStarter) return spec;
  }
  return kSportsGearCatalog.first;
}

List<SportsGearSpec> sportsGearForCategory(String category) {
  return kSportsGearCatalog.where((g) => g.category == category).toList();
}

/// Persisted student loadout of equipped PixelFX Sports Equipment across all 3 sports.
class LobbySportsGearConfig {
  final String badmintonGearId;
  final String tableTennisGearId;
  final String sepakGearId;

  const LobbySportsGearConfig({
    this.badmintonGearId = 'badm_classic',
    this.tableTennisGearId = 'tt_classic',
    this.sepakGearId = 'sepak_classic',
  });

  String gearIdForSport(PlayerSportActivity sport) {
    switch (sport) {
      case PlayerSportActivity.badminton:
        return badmintonGearId;
      case PlayerSportActivity.tableTennis:
        return tableTennisGearId;
      case PlayerSportActivity.sepakTakraw:
        return sepakGearId;
      case PlayerSportActivity.none:
        return badmintonGearId;
    }
  }

  LobbySportsGearConfig copyWith({
    String? badmintonGearId,
    String? tableTennisGearId,
    String? sepakGearId,
  }) {
    return LobbySportsGearConfig(
      badmintonGearId: badmintonGearId ?? this.badmintonGearId,
      tableTennisGearId: tableTennisGearId ?? this.tableTennisGearId,
      sepakGearId: sepakGearId ?? this.sepakGearId,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'badm': badmintonGearId,
        'tt': tableTennisGearId,
        'sepak': sepakGearId,
      };

  factory LobbySportsGearConfig.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const LobbySportsGearConfig();
    return LobbySportsGearConfig(
      badmintonGearId: json['badm']?.toString().trim().isNotEmpty == true
          ? json['badm'].toString().trim()
          : 'badm_classic',
      tableTennisGearId: json['tt']?.toString().trim().isNotEmpty == true
          ? json['tt'].toString().trim()
          : 'tt_classic',
      sepakGearId: json['sepak']?.toString().trim().isNotEmpty == true
          ? json['sepak'].toString().trim()
          : 'sepak_classic',
    );
  }
}

/// Interactive PixelFX Equipment Thumbnail rendered live in the Campus Shop & Loadout Header!
class PixelFxSportsGearThumbnail extends StatelessWidget {
  final SportsGearSpec spec;
  final double size;
  final int animTick;

  const PixelFxSportsGearThumbnail({
    super.key,
    required this.spec,
    this.size = 48.0,
    this.animTick = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF090E1A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: spec.secondaryColor.withValues(alpha: 0.72),
          width: 1.3,
        ),
      ),
      child: CustomPaint(
        painter: _PixelFxSportsGearIconPainter(
          spec: spec,
          animTick: animTick,
        ),
      ),
    );
  }
}

class _PixelFxSportsGearIconPainter extends CustomPainter {
  final SportsGearSpec spec;
  final int animTick;

  const _PixelFxSportsGearIconPainter({
    required this.spec,
    required this.animTick,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final px = (size.width / 24.0).clamp(1.2, 4.0);
    final fill = Paint()..isAntiAlias = false;
    final glow = Paint()
      ..blendMode = BlendMode.plus
      ..isAntiAlias = false;

    void put(int gx, int gy, Color c, {int w = 1, int h = 1}) {
      fill.color = c;
      canvas.drawRect(
        Rect.fromLTWH(gx * px, gy * px, w * px, h * px),
        fill,
      );
    }

    // Soft additive aura behind premium gear
    if (!spec.isStarter) {
      final pulse = 0.20 + 0.10 * math.sin(animTick * 0.45);
      glow.color = spec.glowColor.withValues(alpha: pulse);
      canvas.drawRect(
        Rect.fromLTWH(3 * px, 3 * px, 18 * px, 18 * px),
        glow,
      );
    }

    if (spec.sport == PlayerSportActivity.badminton) {
      // Diagonal pixel badminton racket (bottom-left grip -> top-right strung head!)
      // Grip wrap
      put(3, 19, spec.trimColor, w: 3, h: 3);
      put(5, 17, spec.primaryColor, w: 2, h: 2);
      // Carbon/Alloy Shaft
      for (var i = 0; i < 6; i++) {
        put(6 + i, 16 - i, spec.trimColor, w: 2, h: 2);
        put(6 + i, 15 - i, spec.secondaryColor, w: 1, h: 1);
      }
      // Oval Pixel Racket Head Rim (`11..20, 3..13`)
      put(12, 3, spec.secondaryColor, w: 6, h: 2);
      put(12, 11, spec.primaryColor, w: 6, h: 2);
      put(11, 5, spec.secondaryColor, w: 2, h: 6);
      put(18, 5, spec.primaryColor, w: 2, h: 6);
      // Crisp 1px pixel string mesh inside head
      final stringCol = spec.isStarter
          ? const Color(0xFFE2E8F0)
          : spec.vfxRamp[3].withValues(alpha: 0.85);
      put(14, 5, stringCol, w: 1, h: 6);
      put(16, 5, stringCol, w: 1, h: 6);
      put(13, 7, stringCol, w: 5, h: 1);
      put(13, 9, stringCol, w: 5, h: 1);
      // Top-left specular highlight pixel
      put(12, 4, const Color(0xFFFFFFFF), w: 2, h: 1);
    } else if (spec.sport == PlayerSportActivity.tableTennis) {
      // Crisp Pixel Ping-Pong Paddle (`bottom handle + round blade + emblem`)
      put(10, 16, spec.trimColor, w: 4, h: 6);
      put(10, 16, const Color(0xFFFDE68A), w: 1, h: 5);
      // Round pixel blade (`6..17, 4..15`)
      put(8, 4, spec.primaryColor, w: 8, h: 12);
      put(6, 6, spec.primaryColor, w: 12, h: 8);
      // Bright top-left rubber sheen
      put(8, 5, spec.secondaryColor, w: 6, h: 3);
      put(7, 7, spec.secondaryColor, w: 3, h: 3);
      // Emblem in center of rubber (volt bolt / blossom / dragon crest)
      put(11, 8, spec.vfxRamp[3], w: 2, h: 2);
      put(10, 10, spec.vfxRamp[2], w: 2, h: 2);
      // White edge tape
      put(8, 4, const Color(0xFFFFFFFF), w: 4, h: 1);
    } else {
      // Crisp Pixel Sepak Takraw Cleat / Sipa Boot + Glowing Ankle Wrap!
      // Glowing Ankle Cuff
      put(7, 5, spec.secondaryColor, w: 7, h: 4);
      put(7, 5, spec.vfxRamp[3], w: 5, h: 1);
      // Boot Upper Body
      put(6, 9, spec.primaryColor, w: 8, h: 7);
      put(14, 12, spec.primaryColor, w: 5, h: 4);
      put(15, 11, spec.secondaryColor, w: 3, h: 2);
      // Crisp side lightning/stripe accent
      put(8, 11, spec.trimColor, w: 5, h: 2);
      put(11, 13, spec.vfxRamp[3], w: 4, h: 1);
      // Grippy pixel cleat sole
      put(5, 16, const Color(0xFF0F172A), w: 15, h: 2);
      put(6, 18, spec.secondaryColor, w: 2, h: 2);
      put(11, 18, spec.secondaryColor, w: 2, h: 2);
      put(16, 18, spec.secondaryColor, w: 2, h: 2);
    }

    // Animated PixelFX twinkle star on unlocked/premium gear!
    if (!spec.isStarter) {
      final rng = PixelFxRng(spec.id.hashCode ^ (animTick ~/ 3));
      final sx = rng.intRange(4, 19);
      final sy = rng.intRange(3, 18);
      put(sx, sy, const Color(0xFFFFFFFF), w: 1, h: 1);
      glow.color = spec.glowColor.withValues(alpha: 0.45);
      canvas.drawRect(
        Rect.fromLTWH((sx - 1) * px, (sy - 1) * px, 3 * px, 3 * px),
        glow,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PixelFxSportsGearIconPainter oldDelegate) =>
      oldDelegate.spec.id != spec.id || oldDelegate.animTick != animTick;
}
