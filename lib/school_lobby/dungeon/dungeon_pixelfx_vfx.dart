import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../spritecast_engine.dart';
import 'dungeon_enemy_sprites.dart';

class _VfxSheetBurst {
  bool active = false;
  String sheetKey = 'sword_slash';
  double x = 0.0;
  double y = 0.0;
  double scale = 0.28;
  bool flipX = false;
  double rotationRad = 0.0;
  Color glowColor = Colors.white;
  double durationSec = 0.25;
  double ageSec = 0.0;

  void reset({
    required String sheetKey,
    required double x,
    required double y,
    required double scale,
    required bool flipX,
    required double rotationRad,
    required Color glowColor,
    required double durationSec,
  }) {
    active = true;
    this.sheetKey = sheetKey;
    this.x = x;
    this.y = y;
    this.scale = scale;
    this.flipX = flipX;
    this.rotationRad = rotationRad;
    this.glowColor = glowColor;
    this.durationSec = durationSec;
    ageSec = 0.0;
  }

  bool get isExpired => !active || ageSec >= durationSec;
  double get progress =>
      durationSec <= 0.0 ? 1.0 : (ageSec / durationSec).clamp(0.0, 1.0);
}

class _VfxSpark {
  bool active = false;
  double x = 0.0;
  double y = 0.0;
  double vx = 0.0;
  double vy = 0.0;
  double? groundY;
  Color color = Colors.white;
  Color coreColor = Colors.white;
  double lifeSec = 0.25;
  double ageSec = 0.0;

  void reset({
    required double x,
    required double y,
    required double vx,
    required double vy,
    required Color color,
    required Color coreColor,
    required double lifeSec,
    double? groundY,
  }) {
    active = true;
    this.x = x;
    this.y = y;
    this.vx = vx;
    this.vy = vy;
    this.color = color;
    this.coreColor = coreColor;
    this.lifeSec = lifeSec;
    this.groundY = groundY;
    ageSec = 0.0;
  }

  bool get isExpired => !active || ageSec >= lifeSec;
}

class _VfxDebrisBit {
  bool active = false;
  double x = 0.0;
  double y = 0.0;
  double vx = 0.0;
  double vy = 0.0;
  double? groundY;
  double width = 2.5;
  double height = 2.5;
  Color color = Colors.white;
  Color shadeColor = Colors.black;
  double lifeSec = 0.4;
  double ageSec = 0.0;

  void reset({
    required double x,
    required double y,
    required double vx,
    required double vy,
    required double width,
    required double height,
    required Color color,
    required Color shadeColor,
    required double lifeSec,
    double? groundY,
  }) {
    active = true;
    this.x = x;
    this.y = y;
    this.vx = vx;
    this.vy = vy;
    this.width = width;
    this.height = height;
    this.color = color;
    this.shadeColor = shadeColor;
    this.lifeSec = lifeSec;
    this.groundY = groundY;
    ageSec = 0.0;
  }

  bool get isExpired => !active || ageSec >= lifeSec;
}

class _VfxFloorRing {
  bool active = false;
  double x = 0.0;
  double y = 0.0;
  double maxRadiusX = 32.0;
  double maxRadiusY = 7.0;
  Color color = Colors.white;
  double durationSec = 0.42;
  double ageSec = 0.0;

  void reset({
    required double x,
    required double y,
    required double maxRadiusX,
    required double maxRadiusY,
    required Color color,
    required double durationSec,
  }) {
    active = true;
    this.x = x;
    this.y = y;
    this.maxRadiusX = maxRadiusX;
    this.maxRadiusY = maxRadiusY;
    this.color = color;
    this.durationSec = durationSec;
    ageSec = 0.0;
  }

  bool get isExpired => !active || ageSec >= durationSec;

  /// `ease.outQuart`: fast outward punch, smooth linger (`pixelfx` SKILL.md rule).
  double get easedRadiusFactor {
    final u = durationSec <= 0.0 ? 1.0 : (ageSec / durationSec).clamp(0.0, 1.0);
    final inv = 1.0 - u;
    return 1.0 - inv * inv * inv * inv;
  }

  double get alpha =>
      durationSec <= 0.0 ? 0.0 : (1.0 - (ageSec / durationSec)).clamp(0.0, 1.0);
}

/// Dual-buffer (`paintBack` + `paintFront` + additive glow) pixel-art VFX engine
/// powered by `patch-gg/pixelfx` sprite sheets and **zero-allocation fixed-capacity
/// object pools** (`craft-game-floors` + `2d-pixel-perfect` 60fps mobile craft!).
class DungeonPixelfxVfxManager {
  static const int kBurstPoolCapacity = 32;
  static const int kSparkPoolCapacity = 112;
  static const int kBitPoolCapacity = 64;
  static const int kRingPoolCapacity = 14;

  final List<_VfxSheetBurst> _burstPool = List<_VfxSheetBurst>.generate(
    kBurstPoolCapacity,
    (_) => _VfxSheetBurst(),
    growable: false,
  );
  final List<_VfxSpark> _sparkPool = List<_VfxSpark>.generate(
    kSparkPoolCapacity,
    (_) => _VfxSpark(),
    growable: false,
  );
  final List<_VfxDebrisBit> _bitPool = List<_VfxDebrisBit>.generate(
    kBitPoolCapacity,
    (_) => _VfxDebrisBit(),
    growable: false,
  );
  final List<_VfxFloorRing> _ringPool = List<_VfxFloorRing>.generate(
    kRingPoolCapacity,
    (_) => _VfxFloorRing(),
    growable: false,
  );

  int _burstCursor = 0;
  int _sparkCursor = 0;
  int _bitCursor = 0;
  int _ringCursor = 0;

  final math.Random _rng = math.Random(1987);

  static final Paint _fill = Paint()
    ..style = PaintingStyle.fill
    ..isAntiAlias = false;
  static final Paint _stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.square
    ..isAntiAlias = false;
  static final Paint _glow = Paint()
    ..style = PaintingStyle.fill
    ..blendMode = BlendMode.plus;
  static final Paint _imgPaint = Paint()..filterQuality = FilterQuality.none;

  int get activeBurstCount {
    var n = 0;
    for (final b in _burstPool) {
      if (b.active) n++;
    }
    return n;
  }

  int get activeSparkCount {
    var n = 0;
    for (final s in _sparkPool) {
      if (s.active) n++;
    }
    return n;
  }

  int get activeBitCount {
    var n = 0;
    for (final b in _bitPool) {
      if (b.active) n++;
    }
    return n;
  }

  int get activeRingCount {
    var n = 0;
    for (final r in _ringPool) {
      if (r.active) n++;
    }
    return n;
  }

  int get activeCount =>
      activeBurstCount + activeSparkCount + activeBitCount + activeRingCount;

  void clear() {
    for (final b in _burstPool) {
      b.active = false;
    }
    for (final s in _sparkPool) {
      s.active = false;
    }
    for (final bit in _bitPool) {
      bit.active = false;
    }
    for (final r in _ringPool) {
      r.active = false;
    }
  }

  _VfxSheetBurst _acquireBurst() {
    for (var i = 0; i < kBurstPoolCapacity; i++) {
      final idx = (_burstCursor + i) % kBurstPoolCapacity;
      if (!_burstPool[idx].active) {
        _burstCursor = (idx + 1) % kBurstPoolCapacity;
        return _burstPool[idx];
      }
    }
    final slot = _burstPool[_burstCursor];
    _burstCursor = (_burstCursor + 1) % kBurstPoolCapacity;
    return slot;
  }

  _VfxSpark _acquireSpark() {
    for (var i = 0; i < kSparkPoolCapacity; i++) {
      final idx = (_sparkCursor + i) % kSparkPoolCapacity;
      if (!_sparkPool[idx].active) {
        _sparkCursor = (idx + 1) % kSparkPoolCapacity;
        return _sparkPool[idx];
      }
    }
    final slot = _sparkPool[_sparkCursor];
    _sparkCursor = (_sparkCursor + 1) % kSparkPoolCapacity;
    return slot;
  }

  _VfxDebrisBit _acquireBit() {
    for (var i = 0; i < kBitPoolCapacity; i++) {
      final idx = (_bitCursor + i) % kBitPoolCapacity;
      if (!_bitPool[idx].active) {
        _bitCursor = (idx + 1) % kBitPoolCapacity;
        return _bitPool[idx];
      }
    }
    final slot = _bitPool[_bitCursor];
    _bitCursor = (_bitCursor + 1) % kBitPoolCapacity;
    return slot;
  }

  _VfxFloorRing _acquireRing() {
    for (var i = 0; i < kRingPoolCapacity; i++) {
      final idx = (_ringCursor + i) % kRingPoolCapacity;
      if (!_ringPool[idx].active) {
        _ringCursor = (idx + 1) % kRingPoolCapacity;
        return _ringPool[idx];
      }
    }
    final slot = _ringPool[_ringCursor];
    _ringCursor = (_ringCursor + 1) % kRingPoolCapacity;
    return slot;
  }

  void step(double dt) {
    final safeDt = dt.clamp(0.0, 0.05);
    if (safeDt <= 0.0) return;

    for (final b in _burstPool) {
      if (!b.active) continue;
      b.ageSec += safeDt;
      if (b.ageSec >= b.durationSec) b.active = false;
    }

    for (final r in _ringPool) {
      if (!r.active) continue;
      r.ageSec += safeDt;
      if (r.ageSec >= r.durationSec) r.active = false;
    }

    for (final s in _sparkPool) {
      if (!s.active) continue;
      s.ageSec += safeDt;
      if (s.ageSec >= s.lifeSec) {
        s.active = false;
        continue;
      }
      s.vy += 380.0 * safeDt;
      s.x += s.vx * safeDt;
      s.y += s.vy * safeDt;
      if (s.groundY != null && s.y >= s.groundY! && s.vy > 0.0) {
        s.y = s.groundY!;
        s.vy = -s.vy * 0.46;
        s.vx *= 0.72;
      }
    }

    for (final bit in _bitPool) {
      if (!bit.active) continue;
      bit.ageSec += safeDt;
      if (bit.ageSec >= bit.lifeSec) {
        bit.active = false;
        continue;
      }
      bit.vy += 440.0 * safeDt;
      bit.x += bit.vx * safeDt;
      bit.y += bit.vy * safeDt;
      if (bit.groundY != null && bit.y >= bit.groundY! && bit.vy > 0.0) {
        bit.y = bit.groundY!;
        bit.vy = -bit.vy * 0.32;
        bit.vx *= 0.58;
      }
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  SPAWNERS FOR MELEE, PARRY, CRIT, SHOCKWAVES, SHATTERS & NEW 12 PIXELFX
  // ═══════════════════════════════════════════════════════════════════════════

  void spawnSlashArc({
    required double x,
    required double y,
    required int facing,
    double rotationRad = 0.0,
    bool isFinisher = false,
    String sheetKey = 'sword_slash',
    double? groundY,
    Color? glowColor,
  }) {
    final scale = sheetKey == 'heavy_cleave'
        ? 0.33
        : (sheetKey == 'double_slash'
            ? 0.30
            : (sheetKey == 'spin_slash'
                ? 0.28
                : (sheetKey == 'thrust' ? 0.30 : (isFinisher ? 0.34 : 0.26))));
    final duration = sheetKey == 'heavy_cleave'
        ? 0.38
        : (sheetKey == 'double_slash' ? 0.28 : (isFinisher ? 0.32 : 0.22));

    _acquireBurst().reset(
      sheetKey: sheetKey,
      x: x,
      y: y,
      scale: scale,
      flipX: facing < 0,
      rotationRad: rotationRad,
      glowColor: glowColor ?? SpriteCastPalette.endesga32[18],
      durationSec: duration,
    );

    if (isFinisher || sheetKey == 'heavy_cleave') {
      spawnFloorShockwave(
        x: x + facing * 12.0,
        groundY: groundY ?? (y + 7.0),
        color: glowColor ?? SpriteCastPalette.endesga32[11],
        maxRadiusX: 32.0,
      );
      _spawnSparkFan(
        x: x + facing * 12.0,
        y: y,
        count: 10,
        color: glowColor ?? SpriteCastPalette.endesga32[11],
        minSpeed: 55.0,
        maxSpeed: 135.0,
        groundY: groundY,
      );
    } else if (sheetKey == 'double_slash' || sheetKey == 'thrust') {
      _spawnSparkFan(
        x: x + facing * 10.0,
        y: y,
        count: 5,
        color: glowColor ?? SpriteCastPalette.endesga32[29],
        minSpeed: 40.0,
        maxSpeed: 95.0,
        groundY: groundY,
      );
    }
  }

  void spawnHitImpact({
    required double x,
    required double y,
    required Color color,
    bool isCritOrKill = false,
    double? groundY,
  }) {
    if (isCritOrKill) {
      _acquireBurst().reset(
        sheetKey: 'crit_hit',
        x: x,
        y: y,
        scale: 0.28,
        flipX: _rng.nextBool(),
        rotationRad: 0.0,
        glowColor: color,
        durationSec: 0.42,
      );
    }
    _spawnSparkFan(
      x: x,
      y: y,
      count: isCritOrKill ? 12 : 7,
      color: color,
      minSpeed: 55.0,
      maxSpeed: isCritOrKill ? 155.0 : 110.0,
      groundY: groundY,
    );
  }

  void spawnGoldenParry({
    required double x,
    required double y,
    double? groundY,
  }) {
    _acquireBurst().reset(
      sheetKey: 'parry',
      x: x,
      y: y,
      scale: 0.32,
      flipX: false,
      rotationRad: 0.0,
      glowColor: SpriteCastPalette.endesga32[11],
      durationSec: 0.46,
    );
    spawnFloorShockwave(
      x: x,
      groundY: groundY ?? (y + 8.0),
      color: SpriteCastPalette.endesga32[11],
      maxRadiusX: 30.0,
    );
    _spawnSparkFan(
      x: x,
      y: y,
      count: 14,
      color: SpriteCastPalette.endesga32[11],
      minSpeed: 70.0,
      maxSpeed: 165.0,
      groundY: groundY,
    );
  }

  /// Cannon / mortar / grenadier fire blast (`explosion_cannon.png`).
  void spawnCannonExplosion({
    required double x,
    required double y,
    double? groundY,
  }) {
    _acquireBurst().reset(
      sheetKey: 'explosion_cannon',
      x: x,
      y: y,
      scale: 0.28,
      flipX: _rng.nextBool(),
      rotationRad: 0.0,
      glowColor: SpriteCastPalette.endesga32[9],
      durationSec: 0.56,
    );
    spawnFloorShockwave(
      x: x,
      groundY: groundY ?? (y + 6.0),
      color: SpriteCastPalette.endesga32[9],
      maxRadiusX: 40.0,
    );
    _spawnSparkFan(
      x: x,
      y: y,
      count: 12,
      color: SpriteCastPalette.endesga32[10],
      minSpeed: 60.0,
      maxSpeed: 145.0,
      groundY: groundY,
    );
  }

  /// Assassin / caster flash-step smoke puff (`smoke_blink.png`).
  void spawnBlinkSmoke({
    required double x,
    required double y,
  }) {
    _acquireBurst().reset(
      sheetKey: 'smoke_blink',
      x: x,
      y: y,
      scale: 0.34,
      flipX: _rng.nextBool(),
      rotationRad: 0.0,
      glowColor: SpriteCastPalette.endesga32[18],
      durationSec: 0.44,
    );
    _spawnSparkFan(
      x: x,
      y: y,
      count: 6,
      color: SpriteCastPalette.endesga32[29],
      minSpeed: 30.0,
      maxSpeed: 82.0,
    );
  }

  /// Banner Buffer rally morale wave (`aura_rally.png`).
  void spawnRallyAura({
    required double x,
    required double y,
    double? groundY,
  }) {
    _acquireBurst().reset(
      sheetKey: 'aura_rally',
      x: x,
      y: y,
      scale: 0.30,
      flipX: false,
      rotationRad: 0.0,
      glowColor: SpriteCastPalette.endesga32[11],
      durationSec: 0.62,
    );
    spawnFloorShockwave(
      x: x,
      groundY: groundY ?? (y + 8.0),
      color: SpriteCastPalette.endesga32[11],
      maxRadiusX: 46.0,
    );
  }

  /// Heavy Sumo / Juggernaut / Boss / Jump Meteor Landing quake (`slam_quake.png`).
  void spawnSlamQuake({
    required double x,
    required double y,
    double? groundY,
    Color? color,
  }) {
    final c = color ?? SpriteCastPalette.endesga32[9];
    _acquireBurst().reset(
      sheetKey: 'slam_quake',
      x: x,
      y: y,
      scale: 0.42,
      flipX: false,
      rotationRad: 0.0,
      glowColor: c,
      durationSec: 0.52,
    );
    spawnFloorShockwave(
      x: x,
      groundY: groundY ?? y,
      color: c,
      maxRadiusX: 52.0,
    );
    spawnDebrisShatter(
      x: x,
      y: y - 4.0,
      color: SpriteCastPalette.endesga32[22],
      shadeColor: SpriteCastPalette.endesga32[24],
      count: 10,
      groundY: groundY ?? y,
    );
  }

  /// Waystone checkpoint pillar of sovereign light (`waystone_beam.png`).
  void spawnWaystoneBeam({
    required double x,
    required double y,
    double? groundY,
  }) {
    _acquireBurst().reset(
      sheetKey: 'waystone_beam',
      x: x,
      y: y,
      scale: 0.34,
      flipX: false,
      rotationRad: 0.0,
      glowColor: SpriteCastPalette.endesga32[18],
      durationSec: 0.85,
    );
    spawnFloorShockwave(
      x: x,
      groundY: groundY ?? y,
      color: SpriteCastPalette.endesga32[18],
      maxRadiusX: 38.0,
    );
  }

  /// Pressure-plate / Charter Switch / Timed Gate unlock sigil (`rune_unlock.png`).
  void spawnRuneUnlock({
    required double x,
    required double y,
  }) {
    _acquireBurst().reset(
      sheetKey: 'rune_unlock',
      x: x,
      y: y,
      scale: 0.30,
      flipX: false,
      rotationRad: 0.0,
      glowColor: SpriteCastPalette.endesga32[11],
      durationSec: 0.62,
    );
    _spawnSparkFan(
      x: x,
      y: y,
      count: 9,
      color: SpriteCastPalette.endesga32[11],
      minSpeed: 35.0,
      maxSpeed: 90.0,
    );
  }

  /// Lock-In Ambush Arena crimson barrier activation (`ambush_seal.png`).
  void spawnAmbushSeal({
    required double x,
    required double y,
  }) {
    _acquireBurst().reset(
      sheetKey: 'ambush_seal',
      x: x,
      y: y,
      scale: 0.36,
      flipX: false,
      rotationRad: 0.0,
      glowColor: SpriteCastPalette.endesga32[26],
      durationSec: 0.88,
    );
    spawnFloorShockwave(
      x: x,
      groundY: y + 8.0,
      color: SpriteCastPalette.endesga32[26],
      maxRadiusX: 48.0,
    );
  }

  /// Boss Phase 2 / Phase 3 dramatic shockwave nova (`boss_phase.png`).
  void spawnBossPhaseBurst({
    required double x,
    required double y,
    double? groundY,
  }) {
    _acquireBurst().reset(
      sheetKey: 'boss_phase',
      x: x,
      y: y,
      scale: 0.38,
      flipX: false,
      rotationRad: 0.0,
      glowColor: SpriteCastPalette.endesga32[9],
      durationSec: 0.68,
    );
    spawnFloorShockwave(
      x: x,
      groundY: groundY ?? (y + 12.0),
      color: SpriteCastPalette.endesga32[9],
      maxRadiusX: 56.0,
    );
    _spawnSparkFan(
      x: x,
      y: y,
      count: 14,
      color: SpriteCastPalette.endesga32[11],
      minSpeed: 75.0,
      maxSpeed: 165.0,
      groundY: groundY,
    );
  }

  /// Crisp golden collectible glint (`pickup_glint.png`).
  void spawnPickupGlint({
    required double x,
    required double y,
    Color? color,
  }) {
    final c = color ?? SpriteCastPalette.endesga32[11];
    _acquireBurst().reset(
      sheetKey: 'pickup_glint',
      x: x,
      y: y,
      scale: 0.24,
      flipX: false,
      rotationRad: 0.0,
      glowColor: c,
      durationSec: 0.36,
    );
    spawnPickupSparkle(x: x, y: y, color: c);
  }

  /// Dispatches a `vfxKey` emitted by `DungeonEnemyEvent`.
  void spawnVfxByKey(String key, double x, double y, {double? groundY}) {
    switch (key) {
      case 'explosion_cannon':
        spawnCannonExplosion(x: x, y: y, groundY: groundY);
        break;
      case 'smoke_blink':
        spawnBlinkSmoke(x: x, y: y);
        break;
      case 'aura_rally':
        spawnRallyAura(x: x, y: y, groundY: groundY);
        break;
      case 'slam_quake':
        spawnSlamQuake(x: x, y: y, groundY: groundY);
        break;
      case 'boss_phase':
        spawnBossPhaseBurst(x: x, y: y, groundY: groundY);
        break;
      case 'waystone_beam':
        spawnWaystoneBeam(x: x, y: y, groundY: groundY);
        break;
      case 'rune_unlock':
        spawnRuneUnlock(x: x, y: y);
        break;
      case 'ambush_seal':
        spawnAmbushSeal(x: x, y: y);
        break;
      case 'pickup_glint':
        spawnPickupGlint(x: x, y: y);
        break;
      default:
        break;
    }
  }

  void spawnFloorShockwave({
    required double x,
    required double groundY,
    required Color color,
    double maxRadiusX = 36.0,
  }) {
    _acquireRing().reset(
      x: x,
      y: groundY,
      maxRadiusX: maxRadiusX,
      maxRadiusY: math.max(3.5, maxRadiusX * 0.22),
      color: color,
      durationSec: 0.42,
    );
  }

  void spawnDebrisShatter({
    required double x,
    required double y,
    required Color color,
    Color? shadeColor,
    int count = 8,
    double? groundY,
  }) {
    final shade = shadeColor ?? SpriteCastPalette.woodDark;
    for (var i = 0; i < count; i++) {
      final angle = -math.pi * 0.15 - _rng.nextDouble() * math.pi * 0.70;
      final spd = 45.0 + _rng.nextDouble() * 95.0;
      _acquireBit().reset(
        x: x + (_rng.nextDouble() - 0.5) * 8.0,
        y: y + (_rng.nextDouble() - 0.5) * 8.0,
        vx: math.cos(angle) * spd * (_rng.nextBool() ? 1.0 : -1.0),
        vy: math.sin(angle) * spd - 35.0,
        width: 2.2 + _rng.nextDouble() * 1.8,
        height: 2.0 + _rng.nextDouble() * 1.6,
        color: color,
        shadeColor: shade,
        lifeSec: 0.36 + _rng.nextDouble() * 0.26,
        groundY: groundY,
      );
    }
  }

  void spawnPickupSparkle({
    required double x,
    required double y,
    required Color color,
  }) {
    _spawnSparkFan(
      x: x,
      y: y,
      count: 6,
      color: color,
      minSpeed: 28.0,
      maxSpeed: 68.0,
    );
  }

  void _spawnSparkFan({
    required double x,
    required double y,
    required int count,
    required Color color,
    required double minSpeed,
    required double maxSpeed,
    double? groundY,
  }) {
    for (var i = 0; i < count; i++) {
      final angle = _rng.nextDouble() * math.pi * 2.0;
      final spd = minSpeed + _rng.nextDouble() * (maxSpeed - minSpeed);
      _acquireSpark().reset(
        x: x,
        y: y,
        vx: math.cos(angle) * spd,
        vy: math.sin(angle) * spd - 32.0,
        color: color,
        coreColor: SpriteCastPalette.endesga32[19],
        lifeSec: 0.22 + _rng.nextDouble() * 0.24,
        groundY: groundY,
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  DUAL-PLANE RENDERING (`paintBack` BEHIND ENTITIES, `paintFront` IN FRONT)
  // ═══════════════════════════════════════════════════════════════════════════

  void paintBack(Canvas canvas, {DungeonPixelfxSheetCache? sheetCache}) {
    for (final ring in _ringPool) {
      if (ring.isExpired) continue;
      final k = ring.easedRadiusFactor;
      final rx = ring.maxRadiusX * k;
      final ry = ring.maxRadiusY * k;
      final rect = Rect.fromCenter(
        center: Offset(ring.x.roundToDouble(), ring.y.roundToDouble()),
        width: rx * 2,
        height: ry * 2,
      );

      _glow.color = ring.color.withValues(alpha: 0.16 * ring.alpha);
      canvas.drawOval(rect.inflate(2.0), _glow);

      _stroke
        ..color = ring.color.withValues(alpha: 0.72 * ring.alpha)
        ..strokeWidth = 1.6;
      canvas.drawArc(rect, math.pi, math.pi, false, _stroke);
    }
  }

  void paintFront(Canvas canvas, {DungeonPixelfxSheetCache? sheetCache}) {
    final cache = sheetCache ?? DungeonPixelfxSheetCache.instance;

    // 1. Near half-ellipse (`0` -> `pi`) of floor shockwaves in front of characters' feet!
    for (final ring in _ringPool) {
      if (ring.isExpired) continue;
      final k = ring.easedRadiusFactor;
      final rx = ring.maxRadiusX * k;
      final ry = ring.maxRadiusY * k;
      final rect = Rect.fromCenter(
        center: Offset(ring.x.roundToDouble(), ring.y.roundToDouble()),
        width: rx * 2,
        height: ry * 2,
      );

      _stroke
        ..color = SpriteCastPalette.ink.withValues(alpha: 0.65 * ring.alpha)
        ..strokeWidth = 3.2;
      canvas.drawArc(rect, 0.0, math.pi, false, _stroke);
      _stroke
        ..color = ring.color.withValues(alpha: 0.92 * ring.alpha)
        ..strokeWidth = 1.8;
      canvas.drawArc(rect, 0.0, math.pi, false, _stroke);
      _stroke
        ..color = SpriteCastPalette.endesga32[19].withValues(alpha: 0.75 * ring.alpha)
        ..strokeWidth = 0.9;
      canvas.drawArc(rect, 0.12, math.pi - 0.24, false, _stroke);
    }

    // 2. Exported `pixelfx` one-shot sprite-sheet bursts + 1-frame white hero punch!
    for (final b in _burstPool) {
      if (b.isExpired) continue;
      final spec = cache.specFor(b.sheetKey);
      final frameIdx = spec != null
          ? (b.progress * spec.frames).floor().clamp(0, spec.frames - 1)
          : 0;

      final px = b.x.roundToDouble();
      final py = b.y.roundToDouble();

      if (b.ageSec < 0.045) {
        _glow.color = SpriteCastPalette.endesga32[19].withValues(alpha: 0.65);
        canvas.drawCircle(Offset(px, py), 9.0, _glow);
      }

      final fade = (1.0 - b.progress).clamp(0.0, 1.0);
      _glow.color = b.glowColor.withValues(alpha: 0.24 * fade);
      canvas.drawCircle(Offset(px, py), 14.0 * (0.7 + 0.3 * b.progress), _glow);

      final drew = cache.drawSheetFrame(
        canvas: canvas,
        reusablePaint: _imgPaint,
        key: b.sheetKey,
        worldX: px,
        worldY: py,
        frameIndex: frameIdx,
        scale: b.scale,
        flipX: b.flipX,
        rotationRad: b.rotationRad,
        opacity: (1.15 - b.progress * 0.65).clamp(0.0, 1.0),
      );

      if (!drew) {
        final r = (b.sheetKey == 'parry' ? 14.0 : 11.0) * (0.4 + 0.6 * b.progress);
        _stroke
          ..color = b.glowColor.withValues(alpha: fade)
          ..strokeWidth = 2.0;
        canvas.drawCircle(Offset(px, py), r, _stroke);
        _stroke
          ..color = SpriteCastPalette.endesga32[19].withValues(alpha: fade)
          ..strokeWidth = 1.2;
        canvas.drawLine(Offset(px - r, py), Offset(px + r, py), _stroke);
        canvas.drawLine(Offset(px, py - r), Offset(px, py + r), _stroke);
      }
    }

    // 3. Tumbling 1px-outlined debris bits
    for (final bit in _bitPool) {
      if (bit.isExpired) continue;
      final a = (1.0 - bit.ageSec / bit.lifeSec).clamp(0.0, 1.0);
      final r = Rect.fromCenter(
        center: Offset(bit.x.roundToDouble(), bit.y.roundToDouble()),
        width: bit.width,
        height: bit.height,
      );
      _fill.color = SpriteCastPalette.ink.withValues(alpha: a);
      canvas.drawRect(r.inflate(0.8), _fill);
      _fill.color = (bit.ageSec * 18.0).floor().isEven
          ? bit.color.withValues(alpha: a)
          : bit.shadeColor.withValues(alpha: a);
      canvas.drawRect(r, _fill);
    }

    // 4. Speed-stretched floor-bouncing sparks
    for (final s in _sparkPool) {
      if (s.isExpired) continue;
      final u = (s.ageSec / s.lifeSec).clamp(0.0, 1.0);
      final a = (1.0 - u).clamp(0.0, 1.0);
      final speed = math.sqrt(s.vx * s.vx + s.vy * s.vy);
      if (speed > 12.0) {
        final stretch = (speed * 0.032).clamp(1.6, 6.2);
        final dx = (s.vx / speed) * stretch;
        final dy = (s.vy / speed) * stretch;
        _stroke
          ..color = s.color.withValues(alpha: a)
          ..strokeWidth = 1.6;
        canvas.drawLine(Offset(s.x - dx, s.y - dy), Offset(s.x, s.y), _stroke);
      }
      _fill.color = (u < 0.35 ? s.coreColor : s.color).withValues(alpha: a);
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(s.x.roundToDouble(), s.y.roundToDouble()),
          width: 1.8,
          height: 1.8,
        ),
        _fill,
      );
    }
  }
}
