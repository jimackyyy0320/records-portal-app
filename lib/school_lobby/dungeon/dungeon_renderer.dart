import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

import '../school_lobby_avatar.dart';
import '../spritecast_engine.dart';
import 'dungeon_architecture.dart';
import 'dungeon_combat.dart';
import 'dungeon_enemy_sprites.dart';
import 'dungeon_missions.dart';
import 'dungeon_models.dart';
import 'dungeon_pixelfx_vfx.dart';

/// Lightweight particle burst element for dust puffs, sparks, bloodless silk shards,
/// crate splinters, and campfire embers (`craft-game-floors` VFX Floor).
class DungeonParticle {
  double x;
  double y;
  double vx;
  double vy;
  double size;
  Color color;
  double ageSec;
  final double lifeSec;
  final double gravityScale;

  DungeonParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.color,
    this.ageSec = 0.0,
    this.lifeSec = 0.42,
    this.gravityScale = 0.6,
  });

  bool get isExpired => ageSec >= lifeSec;
  double get alpha => (1.0 - (ageSec / lifeSec)).clamp(0.0, 1.0);
}

/// Decoupled render descriptor for Part 4 enemies, Rival Mateo, and 7 Era Bosses
/// so [DungeonWorldPainter] renders them in the exact same pixel-perfect pass.
class DungeonEntityRenderSpec {
  final String id;
  final String archetypeId;
  final Rect hitbox;
  final int facing;
  final int hp;
  final int maxHp;
  final bool isBoss;
  final bool isShieldedFront;
  final bool isTelegraphing;
  final bool isStaggered;
  final double hitFlashTimer;
  final Color primaryColor;
  final Color accentColor;
  final double animPhase;
  final Offset? aimTelegraphEnd;
  final String aiStateName;
  final int bossPhase;
  final double stateTimer;
  final double vx;
  final double vy;
  final bool isFlying;
  final bool isRival;
  final String bossAttackName;

  const DungeonEntityRenderSpec({
    required this.id,
    required this.archetypeId,
    required this.hitbox,
    required this.facing,
    required this.hp,
    required this.maxHp,
    required this.primaryColor,
    required this.accentColor,
    this.isBoss = false,
    this.isShieldedFront = false,
    this.isTelegraphing = false,
    this.isStaggered = false,
    this.hitFlashTimer = 0.0,
    this.animPhase = 0.0,
    this.aimTelegraphEnd,
    this.aiStateName = 'patrol',
    this.bossPhase = 1,
    this.stateTimer = 0.0,
    this.vx = 0.0,
    this.vy = 0.0,
    this.isFlying = false,
    this.isRival = false,
    this.bossAttackName = 'dashThrust',
  });
}

/// 2D Platformer Follow Camera Rig (`craft-game-floors` `camera-rigs.md` + `2d-pixel-perfect`).
///
/// Features:
/// - `0.1 × 0.1` viewport deadzone so tiny micro-steps never jitter the frame
/// - Directional velocity look-ahead (`±38 px`) along horizontal travel
/// - Asymmetric damping (smooth horizontal glide, crisp vertical follow)
/// - Chamber boundary clamping + impulse-driven directional screenshake
/// - Visible tile viewport culling (`visibleTileBounds`) for 60 FPS mobile performance
class DungeonCameraRig {
  double x; // Camera top-left world X
  double y; // Camera top-left world Y
  double lookAheadX = 0.0;
  double shakeIntensity = 0.0;
  double _shakeTime = 0.0;

  DungeonCameraRig({this.x = 0.0, this.y = 0.0});

  /// Snaps camera cleanly to center on [player] upon entering a new chamber.
  void snapTo(
    DungeonPlayerPhysicsState player,
    DungeonChamberSpec spec,
  ) {
    lookAheadX = player.facing * 16.0;
    final desiredX = player.centerX + lookAheadX - kDungeonRefWidth * 0.5;
    final desiredY = player.centerY - kDungeonRefHeight * 0.54;
    x = _clampAxis(desiredX, spec.worldWidth, kDungeonRefWidth);
    y = _clampAxis(desiredY, spec.worldHeight, kDungeonRefHeight);
    shakeIntensity = 0.0;
  }

  /// Adds an impulse screenshake kick (takes max so strong boss hits dominate).
  void addShake(double intensity) {
    if (intensity > shakeIntensity) {
      shakeIntensity = intensity.clamp(0.0, 9.0);
    }
  }

  /// Smoothly updates camera follow, look-ahead, boundary clamping, and shake decay.
  void update({
    required double dt,
    required DungeonPlayerPhysicsState player,
    required DungeonChamberSpec spec,
  }) {
    final safeDt = dt.clamp(0.0, 0.05);
    _shakeTime += safeDt;

    // 1. Deliberate, gentle look-ahead (`±22 px`) so players never whip past NPCs or secrets
    final targetLookAhead = player.vx.abs() > 18.0
        ? (player.vx * 0.16).clamp(-22.0, 22.0)
        : player.facing * 14.0;
    lookAheadX += (targetLookAhead - lookAheadX) * math.min(1.0, safeDt * 3.2);

    final targetCenterX = player.centerX + lookAheadX;
    final targetCenterY = player.centerY - 8.0; // slight upward bias (player in lower-middle third)

    final curCenterX = x + kDungeonRefWidth * 0.5;
    final curCenterY = y + kDungeonRefHeight * 0.5;

    // 2. Deadzone (`0.08 × 0.08` of reference viewport)
    const deadHalfW = kDungeonRefWidth * 0.04;
    const deadHalfH = kDungeonRefHeight * 0.04;
    var desiredX = x;
    var desiredY = y;

    if ((targetCenterX - curCenterX).abs() > deadHalfW) {
      final edgeX = targetCenterX > curCenterX
          ? targetCenterX - deadHalfW
          : targetCenterX + deadHalfW;
      desiredX = edgeX - kDungeonRefWidth * 0.5;
    }
    if ((targetCenterY - curCenterY).abs() > deadHalfH) {
      final edgeY = targetCenterY > curCenterY
          ? targetCenterY - deadHalfH
          : targetCenterY + deadHalfH;
      desiredY = edgeY - kDungeonRefHeight * 0.5;
    }

    // 3. Asymmetric damping (calm horizontal glide, crisp vertical platforming follow)
    x += (desiredX - x) * math.min(1.0, safeDt * 6.4);
    y += (desiredY - y) * math.min(1.0, safeDt * (player.vy > 140.0 ? 12.0 : 9.2));

    x = _clampAxis(x, spec.worldWidth, kDungeonRefWidth);
    y = _clampAxis(y, spec.worldHeight, kDungeonRefHeight);

    // 4. Exponential screenshake decay
    if (shakeIntensity > 0.05) {
      shakeIntensity *= math.pow(0.0012, safeDt).toDouble();
    } else {
      shakeIntensity = 0.0;
    }
  }

  /// Current pixel-snapped camera offset including active directional screenshake.
  Offset get snappedOffset {
    var sx = 0.0;
    var sy = 0.0;
    if (shakeIntensity > 0.05) {
      sx = math.sin(_shakeTime * 74.0) * shakeIntensity;
      sy = math.cos(_shakeTime * 91.0) * shakeIntensity * 0.72;
    }
    return Offset((x + sx).roundToDouble(), (y + sy).roundToDouble());
  }

  /// Returns inclusive `(minCol, maxCol, minRow, maxRow)` tile bounds currently visible
  /// inside the camera viewport (with a 1-tile safety margin for smooth scrolling).
  ({int minCol, int maxCol, int minRow, int maxRow}) visibleTileBounds(
    int cols,
    int rows,
  ) {
    if (cols <= 0 || rows <= 0) {
      return (minCol: 0, maxCol: -1, minRow: 0, maxRow: -1);
    }
    final minC = ((x / kDungeonTileSize).floor() - 1).clamp(0, cols - 1);
    final maxC = (((x + kDungeonRefWidth) / kDungeonTileSize).ceil() + 1)
        .clamp(0, cols - 1);
    final minR = ((y / kDungeonTileSize).floor() - 1).clamp(0, rows - 1);
    final maxR = (((y + kDungeonRefHeight) / kDungeonTileSize).ceil() + 1)
        .clamp(0, rows - 1);
    return (minCol: minC, maxCol: maxC, minRow: minR, maxRow: maxR);
  }

  double _clampAxis(double val, double worldLen, double viewLen) {
    if (worldLen <= viewLen) {
      return (worldLen - viewLen) * 0.5;
    }
    return val.clamp(0.0, worldLen - viewLen);
  }
}

/// Computes the 4-bit cardinal Rule-Tile auto-tiling neighbor mask (`create-tile-palette-or-rule-tiles`):
/// - bit 0 (`1`): solid neighbor directly North
/// - bit 1 (`2`): solid neighbor directly East
/// - bit 2 (`4`): solid neighbor directly South
/// - bit 3 (`8`): solid neighbor directly West
int computeSolidNeighborMask(
  DungeonChamberRuntime chamber,
  int col,
  int row,
) {
  var mask = 0;
  if (_isAutoTileConnector(chamber, col, row - 1)) mask |= 1; // N
  if (_isAutoTileConnector(chamber, col + 1, row)) mask |= 2; // E
  if (_isAutoTileConnector(chamber, col, row + 1)) mask |= 4; // S
  if (_isAutoTileConnector(chamber, col - 1, row)) mask |= 8; // W
  return mask;
}

bool _isAutoTileConnector(DungeonChamberRuntime chamber, int col, int row) {
  final t = chamber.effectiveTileAt(col, row);
  return t == DungeonTileType.solidStone ||
      t == DungeonTileType.mossyStone ||
      t == DungeonTileType.secretWall;
}

/// Computes the TinyFloor 48-frame sprite strip index (`0..47`) for rendering
/// the student's custom School Lobby avatar inside the 2D action-platformer dungeon.
///
/// Dungeon-only gear (cape, forged weapon, shoulder armor crest) is composited
/// strictly by [DungeonWorldPainter] and never modifies the student's School Lobby look.
int computeDungeonHeroAvatarFrameIndex(
  DungeonPlayerPhysicsState player,
  double worldTimeSec,
) {
  final AvatarFacing facing;
  if (player.isOnLadder) {
    facing = AvatarFacing.up;
  } else {
    facing = player.facing >= 0 ? AvatarFacing.right : AvatarFacing.left;
  }

  final isMoving = player.isOnLadder
      ? player.vy.abs() > 8.0
      : (player.isDashing || !player.isGrounded || player.vx.abs() > 14.0);

  int stepFrame;
  if (player.isOnLadder) {
    stepFrame = isMoving ? (worldTimeSec * 9.0).floor() : 0;
  } else if (player.isDashing) {
    stepFrame = 2; // Dynamic forward lunge stride
  } else if (!player.isGrounded) {
    stepFrame = player.vy < 0.0 ? 1 : 4; // Rising vs falling mid-air pose
  } else if (isMoving) {
    stepFrame = (player.runAnimTime * 1.4).floor();
  } else {
    stepFrame = (worldTimeSec * 4.0).floor();
  }

  return computeCharacterFrameIndex(
    facing: facing,
    isWalking: isMoving,
    stepFrame: stepFrame.abs() % kCharFramesPerDirection,
  );
}

/// Pixel-Perfect `320×180` 2D Action-Platformer Dungeon Renderer integrating:
/// - 4-layer era-shifting parallax backdrops (Acts I–VII)
/// - 16-neighbor cardinal Rule-Tile auto-tiling with ashlar seams, mossy caps & stalactites
/// - Crisp SpriteCast pixel art for all 19 tile types (zero system emojis!)
/// - Terraria-style cavern darkness + flickering torchlight & orbiting Umalo lantern
/// - Student's custom School Lobby character sprite (`playerAvatarSheet`) with dungeon-only
///   cape, forged blade, armor trim, dash ghosts, grapple silk line, Bind cocoon & Parry dome
/// - Crescent slash arcs, 5 Silk Skill visuals, enemies/bosses, loot drops, particles & floating numbers!
class DungeonWorldPainter extends CustomPainter {
  final DungeonChamberRuntime chamber;
  final DungeonPlayerPhysicsState player;
  final DungeonCombatEngine combat;
  final DungeonProgressSave progress;
  final DungeonCameraRig camera;
  final double worldTimeSec;
  final double Function()? worldTimeGetter;
  final List<DungeonEntityRenderSpec> entities;
  final List<DungeonEntityRenderSpec> Function()? entitiesGetter;
  final List<DungeonParticle> particles;
  final Offset? highlightedGrappleAnchor;
  final Offset? Function()? grappleAnchorGetter;

  /// Student's composite 48-frame School Lobby avatar sheet (`AvatarSpriteCache`).
  /// When provided, the student plays Story Mode as their exact custom character
  /// while dungeon-only cape/weapon/armor overlays never affect School Lobby.
  final ui.Image? playerAvatarSheet;

  /// Dual-buffer `pixelfx` combat, parry, crit & floor-shockwave VFX manager.
  final DungeonPixelfxVfxManager? pixelfxVfx;

  /// Enables full volumetric god-rays & high-intensity additive bloom (`dungeon_settings.dart`).
  final bool highGlowQuality;

  // Pre-allocated static brushes & bounded TextPainter cache for zero-allocation 60 FPS rendering!
  static final Paint _fill = Paint()
    ..style = PaintingStyle.fill
    ..isAntiAlias = false;
  static final Paint _stroke = Paint()
    ..style = PaintingStyle.stroke
    ..isAntiAlias = false;
  static final Paint _imgPaint = Paint()..filterQuality = FilterQuality.none;
  static final Paint _layerPaint = Paint();
  static final Paint _cutoutPaint = Paint()
    ..style = PaintingStyle.fill
    ..blendMode = BlendMode.dstOut;
  static final Map<String, TextPainter> _textCache = <String, TextPainter>{};

  // Per-chamber static `ui.Picture` cache (terrain + 32 era scenery props baked once per room!)
  static String? _cachedStaticKey;
  static ui.Picture? _cachedStaticTerrainPic;
  static ui.Picture? _cachedBgPropsPic;
  static ui.Picture? _cachedFgPropsPic;

  /// Releases cached chamber `ui.Picture` layers (e.g., on screen dispose or tests).
  static void invalidateStaticChamberCache() {
    _cachedStaticKey = null;
    _cachedStaticTerrainPic?.dispose();
    _cachedBgPropsPic?.dispose();
    _cachedFgPropsPic?.dispose();
    _cachedStaticTerrainPic = null;
    _cachedBgPropsPic = null;
    _cachedFgPropsPic = null;
  }

  /// Exposes the currently baked cache key for verification in tests.
  static String? get debugCachedStaticKey => _cachedStaticKey;

  const DungeonWorldPainter({
    super.repaint,
    required this.chamber,
    required this.player,
    required this.combat,
    required this.progress,
    required this.camera,
    required this.worldTimeSec,
    this.worldTimeGetter,
    this.entities = const <DungeonEntityRenderSpec>[],
    this.entitiesGetter,
    this.particles = const <DungeonParticle>[],
    this.highlightedGrappleAnchor,
    this.grappleAnchorGetter,
    this.playerAvatarSheet,
    this.pixelfxVfx,
    this.highGlowQuality = true,
  });

  double get _liveTimeSec => worldTimeGetter?.call() ?? worldTimeSec;
  Offset? get _liveGrappleAnchor =>
      grappleAnchorGetter != null ? grappleAnchorGetter!() : highlightedGrappleAnchor;

  static void _drawFilledRect(Canvas canvas, Rect rect, Color color) {
    _fill.color = color;
    canvas.drawRect(rect, _fill);
  }

  static void _drawFilledCircle(Canvas canvas, Offset center, double radius, Color color) {
    _fill.color = color;
    canvas.drawCircle(center, radius, _fill);
  }

  static void _drawStrokedCircle(
    Canvas canvas,
    Offset center,
    double radius,
    Color color,
    double strokeWidth,
  ) {
    _stroke
      ..color = color
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, _stroke);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final theme = dungeonThemeForAct(chamber.spec.actNumber);
    final liveTime = _liveTimeSec;
    final animTick = (liveTime * 24.0).round();
    final activeEntities = entitiesGetter?.call() ?? entities;

    // Scale pixel-perfect reference frame cleanly to fill the widget viewport
    final scaleX = size.width / kDungeonRefWidth;
    final scaleY = size.height / kDungeonRefHeight;
    final scale = math.min(scaleX, scaleY);
    final viewW = kDungeonRefWidth * scale;
    final viewH = kDungeonRefHeight * scale;
    final offsetX = (size.width - viewW) * 0.5;
    final offsetY = (size.height - viewH) * 0.5;

    // Deep ink pillar/letterbox backdrop (`ENDESGA-32` ink)
    _drawFilledRect(canvas, Offset.zero & size, SpriteCastPalette.ink);

    canvas.save();
    canvas.translate(offsetX, offsetY);
    canvas.clipRect(Rect.fromLTWH(0, 0, viewW, viewH));
    canvas.scale(scale, scale);

    final cam = camera.snappedOffset;

    // PASS 1: 4-Layer Era Parallax Backdrop (`352×198` screen-space scrolled by camera)
    _paintEraParallaxBackdrop(canvas, theme, cam, animTick, liveTime);

    // Transform into snapped world coordinates
    canvas.save();
    canvas.translate(-cam.dx, -cam.dy);

    final bounds = camera.visibleTileBounds(
      chamber.spec.cols,
      chamber.spec.rows,
    );

    // Collect visible light emitters during the tile pass for the Terraria lighting pass
    final lightEmitters = <({Offset pos, Color color, double radius})>[];

    // PASS 2A: Baked Static Chamber Terrain & Background Non-Moving Era Scenery Props (1 GPU Picture call!)
    _ensureStaticChamberPictures(theme);
    if (_cachedStaticTerrainPic != null) {
      canvas.drawPicture(_cachedStaticTerrainPic!);
    }
    if (_cachedBgPropsPic != null) {
      canvas.drawPicture(_cachedBgPropsPic!);
    }

    // PASS 2B: Dynamic / Animated / Interactive Tiles within visible viewport bounds
    for (var r = bounds.minRow; r <= bounds.maxRow; r++) {
      for (var c = bounds.minCol; c <= bounds.maxCol; c++) {
        final tile = chamber.effectiveTileAt(c, r);
        if (tile == DungeonTileType.empty) continue;
        final rect = Rect.fromLTWH(
          c * kDungeonTileSize,
          r * kDungeonTileSize,
          kDungeonTileSize,
          kDungeonTileSize,
        );

        switch (tile) {
          case DungeonTileType.solidStone:
          case DungeonTileType.mossyStone:
          case DungeonTileType.secretWall:
          case DungeonTileType.oneWayBridge:
          case DungeonTileType.ladderVine:
          case DungeonTileType.spikes:
          case DungeonTileType.dartTrapRight:
          case DungeonTileType.dartTrapLeft:
            // Baked into `_cachedStaticTerrainPic` above (zero per-frame tile loop cost!)
            break;
          case DungeonTileType.pendulumAnchor:
          case DungeonTileType.fallingStalactite:
          case DungeonTileType.retractableSpikes:
          case DungeonTileType.flameVent:
            // Rendered dynamically via `_paintActiveTraps` below
            break;
          case DungeonTileType.crumbleBlock:
            _drawCrumbleBlock(canvas, rect, c, r, theme, liveTime);
            break;
          case DungeonTileType.pogoLantern:
            _drawPogoLantern(canvas, rect, theme, animTick, liveTime);
            lightEmitters.add((
              pos: rect.center,
              color: theme.accentHighlight,
              radius: 34.0,
            ));
            break;
          case DungeonTileType.grappleRing:
            _drawGrappleRing(canvas, rect, animTick, liveTime);
            break;
          case DungeonTileType.breakableCrate:
            _drawBreakableCrate(canvas, rect, c, r);
            break;
          case DungeonTileType.crystalVein:
            _drawCrystalVein(canvas, rect, c, r, theme, animTick);
            lightEmitters.add((
              pos: rect.center,
              color: SpriteCastPalette.endesga32[18],
              radius: 28.0,
            ));
            break;
          case DungeonTileType.switchPedestal:
            _drawSwitchPedestal(canvas, rect, c, r, animTick);
            _maybeDrawDiscoveryGlint(
              canvas,
              rect.topCenter,
              isActionable: !chamber.roomGateUnlocked,
              color: SpriteCastPalette.endesga32[11],
              liveTime: liveTime,
            );
            break;
          case DungeonTileType.lockedGate:
            _drawLockedGate(canvas, rect, theme);
            break;
          case DungeonTileType.timedSwitch:
            _drawTimedSwitchBell(canvas, rect, animTick, liveTime);
            lightEmitters.add((
              pos: rect.center,
              color: SpriteCastPalette.endesga32[11],
              radius: chamber.timedGateTimer > 0.0 ? 44.0 : 24.0,
            ));
            _maybeDrawDiscoveryGlint(
              canvas,
              rect.topCenter,
              isActionable: chamber.timedGateTimer <= 0.0,
              color: SpriteCastPalette.endesga32[10],
              liveTime: liveTime,
            );
            break;
          case DungeonTileType.timedGate:
            _drawTimedGate(canvas, rect, theme, liveTime);
            break;
          case DungeonTileType.pressurePlate:
            _drawPressurePlate(canvas, rect, theme);
            break;
          case DungeonTileType.plateGate:
            _drawPlateGate(canvas, rect, theme, liveTime);
            break;
          case DungeonTileType.waystone:
            final lit = chamber.activatedWaystones.contains('${c}_$r');
            _drawWaystone(canvas, rect, theme, lit, liveTime);
            lightEmitters.add((
              pos: Offset(rect.center.dx, rect.top + 4.0),
              color: lit
                  ? SpriteCastPalette.endesga32[18]
                  : theme.accentHighlight,
              radius: lit ? 54.0 : 22.0,
            ));
            break;
          case DungeonTileType.ambushTrigger:
            _drawAmbushSigil(canvas, rect, liveTime);
            break;
          case DungeonTileType.pushBlock:
            // Rendered dynamically via _paintPushBlocks below
            break;
          case DungeonTileType.campfireBench:
            _drawCampfireBench(canvas, rect, animTick, liveTime);
            lightEmitters.add((
              pos: Offset(rect.center.dx, rect.center.dy - 4.0),
              color: SpriteCastPalette.endesga32[10],
              radius: 64.0,
            ));
            break;
          case DungeonTileType.loreTablet:
            _drawLoreTablet(canvas, rect, theme, animTick, liveTime);
            lightEmitters.add((
              pos: rect.center,
              color: SpriteCastPalette.endesga32[18],
              radius: 32.0,
            ));
            final loreId = chamber.spec.loreIdAt(c, r);
            _maybeDrawDiscoveryGlint(
              canvas,
              rect.topCenter,
              isActionable: loreId == null ||
                  !progress.discoveredLoreIds.contains(loreId),
              color: SpriteCastPalette.endesga32[18],
              liveTime: liveTime,
            );
            break;
          case DungeonTileType.treasureChest:
            _drawTreasureChest(canvas, rect, c, r);
            final chestKey = '${chamber.spec.id}:${c}_$r';
            _maybeDrawDiscoveryGlint(
              canvas,
              rect.topCenter,
              isActionable: !progress.openedChestIds.contains(chestKey),
              color: SpriteCastPalette.endesga32[11],
              liveTime: liveTime,
            );
            break;
          case DungeonTileType.roomPortal:
            _drawRoomPortal(canvas, rect, theme, animTick, liveTime);
            break;
          case DungeonTileType.wallTorch:
            _drawWallTorch(canvas, rect, theme, animTick, liveTime);
            lightEmitters.add((
              pos: Offset(rect.center.dx, rect.top + 5.0),
              color: theme.torchGlow,
              radius: 48.0,
            ));
            break;
          case DungeonTileType.empty:
            break;
        }
      }
    }

    // PASS 2C: Active Environmental Traps, Moving Platforms, Push Blocks & Ambush Barriers
    _paintActiveTraps(canvas, theme, liveTime, lightEmitters);
    _paintMovingPlatforms(canvas, theme, liveTime);
    _paintPushBlocks(canvas, theme, liveTime);
    if (chamber.ambushActive) {
      _paintAmbushBarriers(canvas, liveTime);
    }

    // PASS 3: Loot Drops & Back-Plane `pixelfx` Floor Shockwaves
    _paintLootDrops(canvas, animTick, liveTime);
    pixelfxVfx?.paintBack(canvas);

    // PASS 4: Friendly Filipino NPCs + Enemies, Rival Mateo & Multi-Phase Bosses
    DungeonNpcSpritePainter.paintChamberNpcs(
      canvas: canvas,
      chamberId: chamber.spec.id,
      progress: progress,
      playerCenterX: player.centerX,
      worldTimeSec: liveTime,
    );
    for (final entity in activeEntities) {
      _drawDungeonEntity(canvas, entity, animTick, liveTime);
    }

    // PASS 5: Alon Hero + Dash Ghost Trail + Grapple Silk Line + Umalo Lantern Familiar
    _paintSilkGrappleLine(canvas);
    _paintDashAfterimages(canvas);
    _paintUmaloLanternFamiliar(canvas, theme, animTick, liveTime, lightEmitters);
    _paintAlonHero(canvas, theme, animTick, liveTime);

    // PASS 6: Active Slash Arcs, 5 Constitutional Silk Skill VFX & Projectiles
    _paintActiveSlashes(canvas);
    _paintActiveSkillEffects(canvas);
    _paintProjectiles(canvas, liveTime);

    // PASS 7: Particle Bursts, Front-Plane `pixelfx` VFX & Foreground Era Scenery Accents
    _paintParticles(canvas);
    pixelfxVfx?.paintFront(canvas);
    if (_cachedFgPropsPic != null) {
      canvas.drawPicture(_cachedFgPropsPic!);
    }

    // PASS 8: Terraria-Style Cavern Atmosphere & SpriteCast Stepped Pixel Light Pools
    _paintCavernLightingPass(canvas, cam, theme, lightEmitters, animTick, liveTime);

    // PASS 9: Floating Combat Damage / Parry / Secret Popups (always crisp above darkness!)
    _paintFloatingCombatNumbers(canvas);

    canvas.restore(); // exit world space

    // PASS 10: Screen-Space Biome Weather Particles & 1.22x Foreground Parallax Silhouettes
    _paintBiomeWeatherLayer(canvas, theme, cam, liveTime);
    _paintForegroundParallax(canvas, theme, cam, liveTime);

    canvas.restore(); // exit virtual viewport
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  PASS 1: 4-LAYER HISTORICAL ARCHITECTURAL PARALLAX BACKDROP & GOD-RAYS
  // ═══════════════════════════════════════════════════════════════════════════

  void _paintEraParallaxBackdrop(
    Canvas canvas,
    DungeonEraTheme theme,
    Offset cam,
    int animTick,
    double liveTime,
  ) {
    DungeonArchitecturalBackdropPainter.paintBackdrop(
      canvas: canvas,
      theme: theme,
      cameraOffset: cam,
      worldTimeSec: liveTime,
      animTick: animTick,
      enableVolumetricRays: highGlowQuality,
    );
  }

  /// Bakes static chamber tiles + all non-moving Era scenery props into GPU `ui.Picture`
  /// display lists once per room (invalidated automatically when a secret wall breaks!).
  void _ensureStaticChamberPictures(DungeonEraTheme theme) {
    final key =
        '${chamber.spec.id}:${chamber.terrainCacheVersion}:${progress.hasCharmEquipped('tarsier_lantern')}';
    if (_cachedStaticKey == key && _cachedStaticTerrainPic != null) return;

    invalidateStaticChamberCache();
    _cachedStaticKey = key;

    // 1. Static Terrain Layer (stone, moss, secret walls, bridges, ladders, static spikes, dart turrets)
    final terrainRec = ui.PictureRecorder();
    final tCanvas = Canvas(terrainRec);
    for (var r = 0; r < chamber.spec.rows; r++) {
      for (var c = 0; c < chamber.spec.cols; c++) {
        final tile = chamber.effectiveTileAt(c, r);
        final rect = Rect.fromLTWH(
          c * kDungeonTileSize,
          r * kDungeonTileSize,
          kDungeonTileSize,
          kDungeonTileSize,
        );
        switch (tile) {
          case DungeonTileType.solidStone:
          case DungeonTileType.mossyStone:
          case DungeonTileType.secretWall:
            _drawRuleTiledStone(
              tCanvas,
              rect: rect,
              col: c,
              row: r,
              tile: tile,
              theme: theme,
              animTick: 0,
            );
            break;
          case DungeonTileType.oneWayBridge:
            _drawOneWayBridge(tCanvas, rect, theme);
            break;
          case DungeonTileType.ladderVine:
            _drawLadderVine(tCanvas, rect, theme);
            break;
          case DungeonTileType.spikes:
            _drawSpikesTile(tCanvas, rect, c, r);
            break;
          case DungeonTileType.dartTrapRight:
            _drawDartTurretBlock(tCanvas, rect, theme, firingRight: true);
            break;
          case DungeonTileType.dartTrapLeft:
            _drawDartTurretBlock(tCanvas, rect, theme, firingRight: false);
            break;
          default:
            break;
        }
      }
    }
    _cachedStaticTerrainPic = terrainRec.endRecording();

    // 2. Background & Foreground Era Scenery Props (`DungeonWorldPropSpec`)
    final bgRec = ui.PictureRecorder();
    final bgCanvas = Canvas(bgRec);
    final fgRec = ui.PictureRecorder();
    final fgCanvas = Canvas(fgRec);
    for (final prop in chamber.spec.worldProps) {
      final targetCanvas = prop.behindPlayer ? bgCanvas : fgCanvas;
      _paintWorldProp(targetCanvas, prop, theme);
    }
    _cachedBgPropsPic = bgRec.endRecording();
    _cachedFgPropsPic = fgRec.endRecording();
  }

  void _drawDartTurretBlock(
    Canvas canvas,
    Rect r,
    DungeonEraTheme theme, {
    required bool firingRight,
  }) {
    _drawFilledRect(canvas, r, SpriteCastPalette.ink);
    _drawFilledRect(canvas, r.deflate(1), theme.stoneDark);
    _drawFilledRect(canvas, r.deflate(2.5), theme.stoneMid);
    // Brass corner rivets
    _drawFilledRect(canvas, Rect.fromLTWH(r.left + 2, r.top + 2, 2, 2), SpriteCastPalette.endesga32[10]);
    _drawFilledRect(canvas, Rect.fromLTWH(r.right - 4, r.top + 2, 2, 2), SpriteCastPalette.endesga32[10]);
    _drawFilledRect(canvas, Rect.fromLTWH(r.left + 2, r.bottom - 4, 2, 2), SpriteCastPalette.endesga32[10]);
    _drawFilledRect(canvas, Rect.fromLTWH(r.right - 4, r.bottom - 4, 2, 2), SpriteCastPalette.endesga32[10]);
    // Recessed dark barrel slit on the firing edge
    final barrelX = firingRight ? r.right - 5.0 : r.left + 1.0;
    _drawFilledRect(canvas, Rect.fromLTWH(barrelX, r.top + 5, 4, 6), SpriteCastPalette.ink);
    _drawFilledRect(
      canvas,
      Rect.fromLTWH(firingRight ? r.right - 3.5 : r.left + 1.5, r.top + 6.5, 2, 3),
      SpriteCastPalette.endesga32[8],
    );
  }

  /// Renders all 5 active environmental trap systems with unmistakable colored telegraphs!
  void _paintActiveTraps(
    Canvas canvas,
    DungeonEraTheme theme,
    double liveTime,
    List<({Offset pos, Color color, double radius})> lightEmitters,
  ) {
    final cache = DungeonPixelfxSheetCache.instance;
    final p = SpriteCastPalette.endesga32;

    for (final trap in chamber.traps) {
      final bx = (trap.col * kDungeonTileSize).roundToDouble();
      final by = (trap.row * kDungeonTileSize).roundToDouble();

      switch (trap.kind) {
        case DungeonTileType.dartTrapRight:
        case DungeonTileType.dartTrapLeft:
          // Pre-fire crimson laser/ember warning glint on the turret barrel!
          final dartCycle = (trap.timer + trap.phaseOffset) % 2.6;
          if (dartCycle > 2.05) {
            final pulse = 0.55 + 0.45 * math.sin(liveTime * 36.0);
            final gx = trap.kind == DungeonTileType.dartTrapRight
                ? bx + kDungeonTileSize - 1.5
                : bx + 1.5;
            _drawFilledCircle(
              canvas,
              Offset(gx, by + kDungeonTileSize * 0.5),
              2.6,
              p[8].withValues(alpha: pulse),
            );
            _drawFilledCircle(
              canvas,
              Offset(gx, by + kDungeonTileSize * 0.5),
              1.2,
              p[19].withValues(alpha: pulse),
            );
          }
          break;

        case DungeonTileType.pendulumAnchor:
          final pivot = Offset(
            (bx + kDungeonTileSize * 0.5).roundToDouble(),
            (by + 2.0).roundToDouble(),
          );
          final blade = trap.pendulumBladeCenter(liveTime);
          final bSnap = Offset(blade.dx.roundToDouble(), blade.dy.roundToDouble());
          // Heavy iron ceiling anchor block
          _drawFilledRect(
            canvas,
            Rect.fromCenter(center: pivot, width: 8, height: 5),
            SpriteCastPalette.ink,
          );
          _drawFilledRect(
            canvas,
            Rect.fromCenter(center: pivot, width: 6, height: 3),
            p[22],
          );
          // Iron chain links from pivot to blade
          _stroke
            ..color = SpriteCastPalette.ink
            ..strokeWidth = 2.6;
          canvas.drawLine(pivot, bSnap, _stroke);
          _stroke
            ..color = p[21]
            ..strokeWidth = 1.2;
          canvas.drawLine(pivot, bSnap, _stroke);
          // Gleaming crescent axe/pendulum blade!
          _drawFilledCircle(canvas, bSnap, 9.2, SpriteCastPalette.ink);
          _drawFilledCircle(canvas, bSnap, 7.6, p[21]);
          _drawFilledCircle(canvas, bSnap, 5.2, p[23]);
          _drawFilledCircle(canvas, bSnap, 2.2, p[10]);
          // Crimson hazard edge rim
          _drawStrokedCircle(canvas, bSnap, 8.2, p[8].withValues(alpha: 0.72), 1.2);
          break;

        case DungeonTileType.fallingStalactite:
          if (trap.fallen) break;
          final isShaking = trap.triggered && trap.shakeTimer > 0.0;
          final shakeDx = isShaking ? math.sin(liveTime * 68.0) * 1.8 : 0.0;
          final sx = (bx + 2.0 + shakeDx).roundToDouble();
          final sy = trap.fallingY.roundToDouble();
          // Jagged 3-tier pixel limestone stalactite spire
          _drawFilledRect(canvas, Rect.fromLTWH(sx, sy, 12, 6), SpriteCastPalette.ink);
          _drawFilledRect(canvas, Rect.fromLTWH(sx + 1, sy + 1, 10, 4), theme.stoneMid);
          _drawFilledRect(canvas, Rect.fromLTWH(sx + 2, sy + 6, 8, 6), SpriteCastPalette.ink);
          _drawFilledRect(canvas, Rect.fromLTWH(sx + 3, sy + 6, 6, 5), theme.stoneLight);
          _drawFilledRect(canvas, Rect.fromLTWH(sx + 4, sy + 12, 4, 6), SpriteCastPalette.ink);
          _drawFilledRect(canvas, Rect.fromLTWH(sx + 5, sy + 12, 2, 5), p[20]);
          if (isShaking) {
            // Dust warning crumbles!
            _drawFilledRect(
              canvas,
              Rect.fromLTWH(sx + 5, sy + 18 + (liveTime * 30.0) % 6.0, 2, 2),
              p[11],
            );
          }
          break;

        case DungeonTileType.retractableSpikes:
          // Flush iron floor grate
          _drawFilledRect(canvas, Rect.fromLTWH(bx, by + 13, 16, 3), SpriteCastPalette.ink);
          _drawFilledRect(canvas, Rect.fromLTWH(bx + 1, by + 14, 14, 1.5), p[23]);
          final warn = trap.isSpikeWarning;
          final ext = trap.isSpikeExtended;
          if (warn || ext) {
            final h = ext ? 11.0 : 3.5;
            final tipCol = ext ? p[8] : p[11];
            for (var i = 0; i < 3; i++) {
              final px = bx + 1.5 + i * 5.0;
              _drawFilledRect(
                canvas,
                Rect.fromLTWH(px, by + 14 - h, 3, h),
                SpriteCastPalette.ink,
              );
              _drawFilledRect(
                canvas,
                Rect.fromLTWH(px + 0.8, by + 14 - h + 1, 1.4, math.max(1.0, h - 1)),
                p[20],
              );
              _drawFilledRect(
                canvas,
                Rect.fromLTWH(px + 0.8, by + 14 - h, 1.4, 2.2),
                tipCol,
              );
            }
          }
          break;

        case DungeonTileType.flameVent:
          // Cast-iron floor flame nozzle grate
          _drawFilledRect(canvas, Rect.fromLTWH(bx + 1, by + 12, 14, 4), SpriteCastPalette.ink);
          _drawFilledRect(canvas, Rect.fromLTWH(bx + 2, by + 13, 12, 2), p[24]);
          final warn = trap.isVentWarning;
          final erupt = trap.isVentErupting;
          if (warn) {
            final pulse = 0.55 + 0.45 * math.sin(liveTime * 32.0);
            _drawFilledRect(
              canvas,
              Rect.fromLTWH(bx + 3, by + 11, 10, 2.5),
              p[10].withValues(alpha: pulse),
            );
            lightEmitters.add((
              pos: Offset(bx + 8, by + 11),
              color: p[10],
              radius: 22.0,
            ));
          } else if (erupt) {
            final spec = cache.specFor('trap_flame_vent');
            final fIdx = spec != null
                ? ((liveTime * spec.fps).floor() % spec.frames)
                : 0;
            final drew = cache.drawSheetFrame(
              canvas: canvas,
              reusablePaint: _imgPaint,
              key: 'trap_flame_vent',
              worldX: bx + 8.0,
              worldY: by + 14.0,
              frameIndex: fIdx,
              scale: 0.25,
              blendMode: BlendMode.plus,
            );
            if (!drew) {
              // Crisp procedural fire column fallback
              final flick = (liveTime * 20.0).floor().isEven ? 1.0 : -1.0;
              _drawFilledRect(canvas, Rect.fromLTWH(bx + 3, by - 14, 10, 26), p[9]);
              _drawFilledRect(canvas, Rect.fromLTWH(bx + 5 + flick * 0.5, by - 11, 6, 22), p[11]);
              _drawFilledRect(canvas, Rect.fromLTWH(bx + 6.5, by - 6, 3, 16), p[19]);
            }
            lightEmitters.add((
              pos: Offset(bx + 8, by - 2),
              color: p[9],
              radius: 44.0,
            ));
          }
          break;

        default:
          break;
      }
    }
  }

  /// Hand-crafted pixel-art renderer for all **32 Era-themed non-moving world scenery props**
  /// (palm trees, broken cannons, Barasoain pews, Art-Deco gears, sandbags, marble obelisks, etc.).
  /// Baked once into `_cachedBgPropsPic` / `_cachedFgPropsPic` for zero per-frame FPS cost!
  void _paintWorldProp(
    Canvas canvas,
    DungeonWorldPropSpec prop,
    DungeonEraTheme theme,
  ) {
    final p = SpriteCastPalette.endesga32;
    final gx = ((prop.col + 0.5) * kDungeonTileSize).roundToDouble();
    final gy = ((prop.row + 1) * kDungeonTileSize).roundToDouble();

    canvas.save();
    canvas.translate(gx, gy);
    canvas.scale(prop.flipX ? -prop.scale : prop.scale, prop.scale);

    // Subtle grounded contact shadow under every prop
    _drawFilledRect(
      canvas,
      Rect.fromCenter(center: const Offset(0, -0.5), width: 18, height: 2.5),
      SpriteCastPalette.ink.withValues(alpha: 0.35),
    );

    switch (prop.kind) {
      // ── ACT I: PRE-1565 COASTAL BARANGAY ──
      case DungeonWorldPropKind.palmTree:
        const h = 38.0;
        for (var y = 0.0; y < h; y += 5.0) {
          final bend = math.sin(y * 0.08) * 3.0;
          _drawFilledRect(canvas, Rect.fromLTWH(bend - 2.5, -y - 5, 5, 5), SpriteCastPalette.ink);
          _drawFilledRect(canvas, Rect.fromLTWH(bend - 1.5, -y - 4.5, 3, 4), SpriteCastPalette.woodMid);
          _drawFilledRect(canvas, Rect.fromLTWH(bend - 1.5, -y - 4.5, 1.2, 4), SpriteCastPalette.woodLight);
        }
        final tx = math.sin(h * 0.08) * 3.0;
        _drawFilledRect(canvas, Rect.fromLTWH(tx - 15, -h - 4, 14, 4), p[14]);
        _drawFilledRect(canvas, Rect.fromLTWH(tx + 1, -h - 4, 14, 4), p[14]);
        _drawFilledRect(canvas, Rect.fromLTWH(tx - 12, -h - 8, 24, 4), p[13]);
        _drawFilledRect(canvas, Rect.fromLTWH(tx - 7, -h - 11, 14, 3), p[12]);
        _drawFilledRect(canvas, Rect.fromLTWH(tx - 16, -h, 4, 4), p[14]);
        _drawFilledRect(canvas, Rect.fromLTWH(tx + 12, -h, 4, 4), p[14]);
        _drawFilledCircle(canvas, Offset(tx - 2, -h + 1), 2.0, SpriteCastPalette.woodDark);
        _drawFilledCircle(canvas, Offset(tx + 2, -h + 1), 2.0, SpriteCastPalette.woodDark);
        break;

      case DungeonWorldPropKind.mangroveRoots:
        _drawFilledRect(canvas, Rect.fromLTWH(-10, -14, 20, 4), SpriteCastPalette.woodDark);
        _drawFilledRect(canvas, Rect.fromLTWH(-9, -12, 3, 12), SpriteCastPalette.woodMid);
        _drawFilledRect(canvas, Rect.fromLTWH(-2, -14, 4, 14), SpriteCastPalette.woodMid);
        _drawFilledRect(canvas, Rect.fromLTWH(6, -11, 3, 11), SpriteCastPalette.woodDark);
        _drawFilledRect(canvas, Rect.fromLTWH(-7, -18, 14, 5), p[14]);
        _drawFilledRect(canvas, Rect.fromLTWH(-5, -20, 10, 3), p[13]);
        break;

      case DungeonWorldPropKind.balangayHull:
        _drawFilledRect(canvas, Rect.fromLTWH(-14, -8, 28, 8), SpriteCastPalette.ink);
        _drawFilledRect(canvas, Rect.fromLTWH(-13, -7, 26, 6), SpriteCastPalette.woodMid);
        _drawFilledRect(canvas, Rect.fromLTWH(-12, -6, 24, 2), SpriteCastPalette.woodLight);
        _drawFilledRect(canvas, Rect.fromLTWH(10, -13, 4, 6), SpriteCastPalette.woodLight);
        _drawFilledRect(canvas, Rect.fromLTWH(-14, -10, 4, 3), SpriteCastPalette.woodDark);
        break;

      case DungeonWorldPropKind.woodenTotem:
        _drawFilledRect(canvas, Rect.fromLTWH(-5, -28, 10, 28), SpriteCastPalette.ink);
        _drawFilledRect(canvas, Rect.fromLTWH(-4, -27, 8, 26), SpriteCastPalette.woodMid);
        _drawFilledRect(canvas, Rect.fromLTWH(-4, -26, 8, 3), p[10]);
        _drawFilledRect(canvas, Rect.fromLTWH(-3, -21, 2, 2), p[11]);
        _drawFilledRect(canvas, Rect.fromLTWH(1, -21, 2, 2), p[11]);
        _drawFilledRect(canvas, Rect.fromLTWH(-3, -15, 6, 2), p[8]);
        _drawFilledRect(canvas, Rect.fromLTWH(-7, -23, 3, 7), SpriteCastPalette.woodLight);
        _drawFilledRect(canvas, Rect.fromLTWH(4, -23, 3, 7), SpriteCastPalette.woodLight);
        break;

      case DungeonWorldPropKind.mossyBoulder:
        _drawFilledRect(canvas, Rect.fromLTWH(-8, -7, 16, 7), SpriteCastPalette.ink);
        _drawFilledRect(canvas, Rect.fromLTWH(-7, -6, 14, 5), theme.stoneMid);
        _drawFilledRect(canvas, Rect.fromLTWH(-5, -10, 10, 4), theme.stoneLight);
        _drawFilledRect(canvas, Rect.fromLTWH(-6, -11, 11, 2.5), theme.mossOrTrim);
        break;

      // ── ACT II: INTRAMUROS SPANISH COLONIAL ──
      case DungeonWorldPropKind.brokenCannon:
      case DungeonWorldPropKind.destroyedArtillery:
        final isWw2 = prop.kind == DungeonWorldPropKind.destroyedArtillery;
        final metalDark = isWw2 ? p[14] : p[24];
        final metalMid = isWw2 ? p[15] : p[23];
        final metalHi = isWw2 ? p[22] : p[10];
        _drawFilledRect(canvas, Rect.fromLTWH(-11, -7, 18, 6), SpriteCastPalette.ink);
        _drawFilledRect(canvas, Rect.fromLTWH(-10, -6, 16, 4), isWw2 ? p[23] : SpriteCastPalette.woodDark);
        _drawFilledCircle(canvas, const Offset(-5, -4), 4.5, SpriteCastPalette.ink);
        _drawFilledCircle(canvas, const Offset(-5, -4), 3.2, isWw2 ? p[22] : SpriteCastPalette.woodMid);
        _drawFilledCircle(canvas, const Offset(-5, -4), 1.4, metalHi);
        canvas.save();
        canvas.translate(-2, -9);
        canvas.rotate(-0.24);
        _drawFilledRect(canvas, const Rect.fromLTWH(-8, -3.5, 22, 7), SpriteCastPalette.ink);
        _drawFilledRect(canvas, const Rect.fromLTWH(-7, -2.5, 20, 5), metalDark);
        _drawFilledRect(canvas, const Rect.fromLTWH(-6, -2.0, 18, 2), metalMid);
        _drawFilledRect(canvas, const Rect.fromLTWH(-2, -2.8, 2, 5.6), metalHi);
        _drawFilledRect(canvas, const Rect.fromLTWH(5, -2.8, 2, 5.6), metalHi);
        _drawFilledRect(canvas, const Rect.fromLTWH(12, -3.2, 2.5, 6.4), SpriteCastPalette.ink);
        canvas.restore();
        break;

      case DungeonWorldPropKind.cannonballStack:
        for (final o in const <Offset>[
          Offset(-5, -2.5), Offset(0, -2.5), Offset(5, -2.5),
          Offset(-2.5, -6.5), Offset(2.5, -6.5), Offset(0, -10.5),
        ]) {
          _drawFilledCircle(canvas, o, 2.8, SpriteCastPalette.ink);
          _drawFilledCircle(canvas, o, 2.0, p[23]);
          _drawFilledRect(canvas, Rect.fromLTWH(o.dx - 1, o.dy - 1.2, 1.2, 1.2), p[21]);
        }
        break;

      case DungeonWorldPropKind.colonialBanner:
      case DungeonWorldPropKind.sunBanner:
        final isSun = prop.kind == DungeonWorldPropKind.sunBanner;
        _drawFilledRect(canvas, Rect.fromLTWH(-1.5, -36, 3, 36), p[24]);
        _drawFilledRect(canvas, Rect.fromLTWH(-7, -34, 14, 2.5), p[10]);
        _drawFilledRect(canvas, Rect.fromLTWH(-5, -32, 10, 17), SpriteCastPalette.ink);
        _drawFilledRect(canvas, Rect.fromLTWH(-4, -31, 8, 15), isSun ? p[16] : p[8]);
        _drawFilledRect(canvas, Rect.fromLTWH(-2, -27, 4, 4), isSun ? p[11] : p[10]);
        break;

      case DungeonWorldPropKind.ironStreetLamp:
      case DungeonWorldPropKind.telegraphPole:
        final isPole = prop.kind == DungeonWorldPropKind.telegraphPole;
        _drawFilledRect(canvas, Rect.fromLTWH(-4, -4, 8, 4), SpriteCastPalette.ink);
        _drawFilledRect(canvas, Rect.fromLTWH(-1.5, -36, 3, 32), isPole ? SpriteCastPalette.woodDark : p[24]);
        if (isPole) {
          _drawFilledRect(canvas, Rect.fromLTWH(-9, -32, 18, 2), SpriteCastPalette.woodMid);
          _drawFilledRect(canvas, Rect.fromLTWH(-7, -34, 2, 2), p[18]);
          _drawFilledRect(canvas, Rect.fromLTWH(5, -34, 2, 2), p[18]);
        } else {
          _drawFilledRect(canvas, Rect.fromLTWH(-4, -40, 8, 5), SpriteCastPalette.ink);
          _drawFilledRect(canvas, Rect.fromLTWH(-3, -39, 6, 3.5), p[11]);
          _drawFilledRect(canvas, Rect.fromLTWH(-5, -42, 10, 2), p[24]);
        }
        break;

      case DungeonWorldPropKind.printingPress:
        _drawFilledRect(canvas, Rect.fromLTWH(-10, -12, 20, 12), SpriteCastPalette.ink);
        _drawFilledRect(canvas, Rect.fromLTWH(-9, -11, 18, 4), SpriteCastPalette.woodMid);
        _drawFilledRect(canvas, Rect.fromLTWH(-8, -7, 3, 7), SpriteCastPalette.woodDark);
        _drawFilledRect(canvas, Rect.fromLTWH(5, -7, 3, 7), SpriteCastPalette.woodDark);
        _drawFilledRect(canvas, Rect.fromLTWH(-6, -20, 12, 9), p[23]);
        _drawFilledRect(canvas, Rect.fromLTWH(-2, -24, 4, 4), p[10]);
        _drawFilledRect(canvas, Rect.fromLTWH(-4, -14, 8, 2), p[19]);
        break;

      // ── ACT III: MALOLOS BARASOAIN ──
      case DungeonWorldPropKind.churchPew:
        _drawFilledRect(canvas, Rect.fromLTWH(-12, -10, 24, 10), SpriteCastPalette.ink);
        _drawFilledRect(canvas, Rect.fromLTWH(-11, -9, 22, 4), SpriteCastPalette.woodMid);
        _drawFilledRect(canvas, Rect.fromLTWH(-11, -5, 22, 2), SpriteCastPalette.woodLight);
        _drawFilledRect(canvas, Rect.fromLTWH(-10, -3, 3, 3), SpriteCastPalette.woodDark);
        _drawFilledRect(canvas, Rect.fromLTWH(7, -3, 3, 3), SpriteCastPalette.woodDark);
        break;

      case DungeonWorldPropKind.brassCandelabra:
        _drawFilledRect(canvas, Rect.fromLTWH(-4, -3, 8, 3), p[10]);
        _drawFilledRect(canvas, Rect.fromLTWH(-1, -22, 2, 19), p[10]);
        _drawFilledRect(canvas, Rect.fromLTWH(-7, -20, 14, 2), p[10]);
        for (final cx in const <double>[-6, 0, 6]) {
          _drawFilledRect(canvas, Rect.fromLTWH(cx - 1, -25, 2, 5), p[19]);
          _drawFilledRect(canvas, Rect.fromLTWH(cx - 1, -28, 2, 3), p[11]);
        }
        break;

      case DungeonWorldPropKind.brokenColumn:
      case DungeonWorldPropKind.decoPillar:
        final deco = prop.kind == DungeonWorldPropKind.decoPillar;
        final colH = deco ? 34.0 : 20.0;
        _drawFilledRect(canvas, Rect.fromLTWH(-6, -colH, 12, colH), SpriteCastPalette.ink);
        _drawFilledRect(canvas, Rect.fromLTWH(-5, -colH + 1, 10, colH - 2), theme.stoneMid);
        _drawFilledRect(canvas, Rect.fromLTWH(-4, -colH + 2, 3, colH - 4), theme.stoneLight);
        _drawFilledRect(canvas, Rect.fromLTWH(-7, -4, 14, 4), theme.stoneDark);
        if (deco) {
          _drawFilledRect(canvas, Rect.fromLTWH(-7, -colH - 2, 14, 4), p[10]);
          _drawFilledRect(canvas, Rect.fromLTWH(-2, -28, 4, 20), p[10]);
        }
        break;

      case DungeonWorldPropKind.stainedGlassArch:
        _drawFilledRect(canvas, Rect.fromLTWH(-9, -32, 18, 32), SpriteCastPalette.ink);
        _drawFilledRect(canvas, Rect.fromLTWH(-8, -31, 16, 30), theme.stoneDark);
        _drawFilledRect(canvas, Rect.fromLTWH(-6, -28, 12, 24), p[16]);
        _drawFilledRect(canvas, Rect.fromLTWH(-4, -24, 8, 8), p[11]);
        _drawFilledRect(canvas, Rect.fromLTWH(-4, -14, 8, 8), p[8]);
        break;

      case DungeonWorldPropKind.scrollLectern:
        _drawFilledRect(canvas, Rect.fromLTWH(-6, -14, 12, 14), SpriteCastPalette.ink);
        _drawFilledRect(canvas, Rect.fromLTWH(-5, -13, 10, 12), SpriteCastPalette.woodMid);
        _drawFilledRect(canvas, Rect.fromLTWH(-7, -16, 14, 3), p[10]);
        _drawFilledRect(canvas, Rect.fromLTWH(-4, -20, 8, 4), p[19]);
        _drawFilledRect(canvas, Rect.fromLTWH(-3, -19, 6, 1), p[10]);
        break;

      // ── ACT IV: COMMONWEALTH ART-DECO ──
      case DungeonWorldPropKind.clockworkGear:
        _drawFilledCircle(canvas, const Offset(0, -12), 11.0, SpriteCastPalette.ink);
        _drawFilledCircle(canvas, const Offset(0, -12), 9.2, p[10]);
        _drawFilledCircle(canvas, const Offset(0, -12), 5.0, theme.stoneDark);
        _drawFilledCircle(canvas, const Offset(0, -12), 2.5, p[11]);
        break;

      case DungeonWorldPropKind.brassStanchion:
        _drawFilledRect(canvas, Rect.fromLTWH(-8, -14, 3, 14), p[10]);
        _drawFilledRect(canvas, Rect.fromLTWH(5, -14, 3, 14), p[10]);
        _drawFilledCircle(canvas, const Offset(-6.5, -15), 2.0, p[11]);
        _drawFilledCircle(canvas, const Offset(6.5, -15), 2.0, p[11]);
        _stroke
          ..color = p[8]
          ..strokeWidth = 2.0;
        canvas.drawLine(const Offset(-6, -12), const Offset(0, -9), _stroke);
        canvas.drawLine(const Offset(0, -9), const Offset(6, -12), _stroke);
        break;

      // ── ACT V: CORREGIDOR WWII ──
      case DungeonWorldPropKind.sandbagNest:
        for (var row = 0; row < 3; row++) {
          for (var i = 0; i < 4 - row; i++) {
            final sx = -10.0 + row * 2.5 + i * 5.2;
            final sy = -3.5 - row * 3.2;
            _drawFilledRect(canvas, Rect.fromLTWH(sx, sy, 5.5, 3.6), SpriteCastPalette.ink);
            _drawFilledRect(canvas, Rect.fromLTWH(sx + 0.6, sy + 0.6, 4.3, 2.4), p[30]);
          }
        }
        break;

      case DungeonWorldPropKind.ammoCratePile:
        _drawFilledRect(canvas, Rect.fromLTWH(-8, -10, 16, 10), SpriteCastPalette.ink);
        _drawFilledRect(canvas, Rect.fromLTWH(-7, -9, 14, 8), p[14]);
        _drawFilledRect(canvas, Rect.fromLTWH(-7, -6, 14, 1.5), p[15]);
        _drawFilledRect(canvas, Rect.fromLTWH(-3, -8, 6, 2), p[11]);
        break;

      case DungeonWorldPropKind.barbedWirePost:
        _drawFilledRect(canvas, Rect.fromLTWH(-9, -12, 2, 12), SpriteCastPalette.woodDark);
        _drawFilledRect(canvas, Rect.fromLTWH(7, -12, 2, 12), SpriteCastPalette.woodDark);
        _stroke
          ..color = p[21]
          ..strokeWidth = 1.0;
        canvas.drawLine(const Offset(-9, -10), const Offset(8, -4), _stroke);
        canvas.drawLine(const Offset(-9, -4), const Offset(8, -10), _stroke);
        break;

      case DungeonWorldPropKind.radioMast:
      case DungeonWorldPropKind.cctvMast:
        final isRadio = prop.kind == DungeonWorldPropKind.radioMast;
        _drawFilledRect(canvas, Rect.fromLTWH(-2, -32, 4, 32), p[24]);
        _drawFilledRect(canvas, Rect.fromLTWH(-1, -32, 1.5, 32), p[22]);
        if (isRadio) {
          _drawFilledRect(canvas, Rect.fromLTWH(-7, -28, 14, 2), p[22]);
          _drawFilledRect(canvas, Rect.fromLTWH(-5, -34, 10, 2), p[22]);
          _drawFilledCircle(canvas, const Offset(0, -37), 2.0, p[8]);
        } else {
          _drawFilledRect(canvas, Rect.fromLTWH(-4, -36, 10, 6), SpriteCastPalette.ink);
          _drawFilledRect(canvas, Rect.fromLTWH(-3, -35, 8, 4), p[23]);
          _drawFilledRect(canvas, Rect.fromLTWH(4, -34, 3, 2.5), p[8]);
        }
        break;

      // ── ACT VI: MARTIAL LAW OBSIDIAN VAULT ──
      case DungeonWorldPropKind.concreteBarricade:
        _drawFilledRect(canvas, Rect.fromLTWH(-11, -10, 22, 10), SpriteCastPalette.ink);
        _drawFilledRect(canvas, Rect.fromLTWH(-10, -9, 20, 8), p[22]);
        _drawFilledRect(canvas, Rect.fromLTWH(-8, -8, 4, 3), p[10]);
        _drawFilledRect(canvas, Rect.fromLTWH(0, -8, 4, 3), p[10]);
        _drawFilledRect(canvas, Rect.fromLTWH(6, -8, 3, 3), p[10]);
        break;

      case DungeonWorldPropKind.newspaperStack:
        _drawFilledRect(canvas, Rect.fromLTWH(-7, -8, 14, 8), SpriteCastPalette.ink);
        _drawFilledRect(canvas, Rect.fromLTWH(-6, -7, 12, 2.5), p[19]);
        _drawFilledRect(canvas, Rect.fromLTWH(-6, -4, 12, 2.5), p[20]);
        _drawFilledRect(canvas, Rect.fromLTWH(-3, -6, 6, 1), p[24]);
        break;

      case DungeonWorldPropKind.steelDrum:
        _drawFilledRect(canvas, Rect.fromLTWH(-6, -13, 12, 13), SpriteCastPalette.ink);
        _drawFilledRect(canvas, Rect.fromLTWH(-5, -12, 10, 11), p[23]);
        _drawFilledRect(canvas, Rect.fromLTWH(-5, -9, 10, 2), p[8]);
        _drawFilledRect(canvas, Rect.fromLTWH(-5, -4, 10, 1.5), p[22]);
        break;

      // ── ACT VII: GOLDEN ALTAR OF THE 1987 CHARTER ──
      case DungeonWorldPropKind.marbleObelisk:
        _drawFilledRect(canvas, Rect.fromLTWH(-6, -34, 12, 34), SpriteCastPalette.ink);
        _drawFilledRect(canvas, Rect.fromLTWH(-5, -33, 10, 32), p[20]);
        _drawFilledRect(canvas, Rect.fromLTWH(-4, -32, 4, 30), p[19]);
        _drawFilledRect(canvas, Rect.fromLTWH(-4, -38, 8, 5), p[10]);
        _drawFilledRect(canvas, Rect.fromLTWH(-2, -41, 4, 3), p[11]);
        _drawFilledRect(canvas, Rect.fromLTWH(-1.5, -26, 3, 16), p[10]);
        break;

      case DungeonWorldPropKind.goldenBrazier:
        _drawFilledRect(canvas, Rect.fromLTWH(-5, -10, 10, 10), SpriteCastPalette.ink);
        _drawFilledRect(canvas, Rect.fromLTWH(-3, -9, 6, 8), p[10]);
        _drawFilledRect(canvas, Rect.fromLTWH(-7, -14, 14, 5), SpriteCastPalette.ink);
        _drawFilledRect(canvas, Rect.fromLTWH(-6, -13, 12, 3), p[11]);
        _drawFilledRect(canvas, Rect.fromLTWH(-4, -18, 8, 5), p[9]);
        _drawFilledRect(canvas, Rect.fromLTWH(-2, -20, 4, 4), p[11]);
        break;

      case DungeonWorldPropKind.flowerArch:
        _drawFilledRect(canvas, Rect.fromLTWH(-12, -28, 3, 28), p[14]);
        _drawFilledRect(canvas, Rect.fromLTWH(9, -28, 3, 28), p[14]);
        _drawFilledRect(canvas, Rect.fromLTWH(-13, -32, 26, 5), p[13]);
        for (final fx in const <double>[-9, -3, 3, 9]) {
          _drawFilledRect(canvas, Rect.fromLTWH(fx, -31, 2.5, 2.5), p[11]);
          _drawFilledRect(canvas, Rect.fromLTWH(fx + 1, -29, 2, 2), p[19]);
        }
        break;
    }

    canvas.restore();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  PASS 2: 16-NEIGHBOR RULE-TILE STONE & ALL 26 DUNGEON TILE SPRITES
  // ═══════════════════════════════════════════════════════════════════════════

  void _drawRuleTiledStone(
    Canvas canvas, {
    required Rect rect,
    required int col,
    required int row,
    required DungeonTileType tile,
    required DungeonEraTheme theme,
    required int animTick,
  }) {
    final mask = chamber.autoTileMaskAt(col, row);
    final openN = (mask & 1) == 0;
    final openE = (mask & 2) == 0;
    final openS = (mask & 4) == 0;
    final openW = (mask & 8) == 0;

    // Base fill with subtle per-tile depth tinting so large 3x walls feel hand-crafted
    final h = SpriteCastEngine.hash01(col * 17 + 3, row * 31 + 7);
    final h2 = SpriteCastEngine.hash01(col * 29 + 11, row * 13 + 5);
    _drawFilledRect(canvas, rect, h < 0.22 ? theme.stoneDark : theme.stoneMid);

    // Deterministic ashlar masonry seams + recessed bevel highlights
    final mortarCol = theme.stoneDark.withValues(alpha: 0.78);
    _drawFilledRect(canvas, Rect.fromLTWH(rect.left, rect.top + 7, 16, 1), mortarCol);
    final seamX = (row.isEven ? 7.0 : 12.0);
    _drawFilledRect(canvas, Rect.fromLTWH(rect.left + seamX, rect.top, 1, 7), mortarCol);
    _drawFilledRect(
      canvas,
      Rect.fromLTWH(rect.left + ((seamX + 6) % 14), rect.top + 8, 1, 8),
      mortarCol,
    );
    // Top-left brick bevel catchlight
    _drawFilledRect(
      canvas,
      Rect.fromLTWH(rect.left + 1, rect.top + 8, 5, 1),
      theme.stoneLight.withValues(alpha: 0.22),
    );
    if (h > 0.66) {
      _drawFilledRect(
        canvas,
        Rect.fromLTWH(rect.left + 3, rect.top + 3, 4, 2),
        theme.stoneLight.withValues(alpha: 0.34),
      );
    }
    // Fine weathering cracks / mortar pits on older stone
    if (h2 > 0.80) {
      _drawFilledRect(
        canvas,
        Rect.fromLTWH(rect.left + 10, rect.top + 10, 2, 1),
        SpriteCastPalette.ink.withValues(alpha: 0.40),
      );
      _drawFilledRect(
        canvas,
        Rect.fromLTWH(rect.left + 11, rect.top + 11, 2, 2),
        SpriteCastPalette.ink.withValues(alpha: 0.35),
      );
    }

    // Secret Wall subtle fracture hint (glows softly when Tarsier Lantern Sight charm is equipped!)
    if (tile == DungeonTileType.secretWall) {
      final hasSight = progress.hasCharmEquipped('tarsier_lantern');
      final crackColor = hasSight
          ? SpriteCastPalette.endesga32[11].withValues(alpha: 0.72)
          : SpriteCastPalette.ink.withValues(alpha: 0.58);
      _drawFilledRect(canvas, Rect.fromLTWH(rect.left + 4, rect.top + 3, 2, 5), crackColor);
      _drawFilledRect(canvas, Rect.fromLTWH(rect.left + 6, rect.top + 7, 4, 2), crackColor);
      _drawFilledRect(canvas, Rect.fromLTWH(rect.left + 9, rect.top + 9, 2, 4), crackColor);
    }

    // Exposed Cardinal Edges (Rule-Tile Auto-Tiling with Era-specific trims!)
    if (openN) {
      if (tile == DungeonTileType.mossyStone) {
        final sway = SpriteCastEngine.windSwayPx(animTick, col * 11 + row, px: 0.8);
        _drawFilledRect(canvas, Rect.fromLTWH(rect.left, rect.top, 16, 3), theme.mossOrTrim);
        _drawFilledRect(
          canvas,
          Rect.fromLTWH(rect.left + 1, rect.top + 1, 14, 1),
          theme.accentHighlight.withValues(alpha: 0.35),
        );
        _drawFilledRect(canvas, Rect.fromLTWH(rect.left + 2 + sway, rect.top + 3, 3, 2), theme.mossOrTrim);
        _drawFilledRect(canvas, Rect.fromLTWH(rect.left + 10, rect.top + 3, 4, 2), theme.mossOrTrim);
        // Occasional glowing grass tuft or tiny coastal bloom
        if (h > 0.74) {
          _drawFilledRect(
            canvas,
            Rect.fromLTWH(rect.left + 6 + sway, rect.top - 2, 2, 2),
            theme.mossOrTrim,
          );
          if (h2 > 0.65) {
            _drawFilledRect(
              canvas,
              Rect.fromLTWH(rect.left + 6.5 + sway, rect.top - 3, 1.5, 1.5),
              theme.accentHighlight,
            );
          }
        }
      } else {
        _drawFilledRect(canvas, Rect.fromLTWH(rect.left, rect.top + 1, 16, 2), theme.stoneLight);
        // Era architectural trim rivets / gold inlays on top stone edges
        if (theme.actNumber == 2 || theme.actNumber == 4 || theme.actNumber == 7) {
          _drawFilledRect(
            canvas,
            Rect.fromLTWH(rect.left + 2, rect.top + 3, 12, 1),
            theme.mossOrTrim.withValues(alpha: 0.55),
          );
        } else if (theme.actNumber == 5 || theme.actNumber == 6) {
          _drawFilledRect(
            canvas,
            Rect.fromLTWH(rect.left + 3, rect.top + 2, 2, 1),
            SpriteCastPalette.endesga32[22],
          );
          _drawFilledRect(
            canvas,
            Rect.fromLTWH(rect.left + 11, rect.top + 2, 2, 1),
            SpriteCastPalette.endesga32[22],
          );
        }
      }
      _drawFilledRect(canvas, Rect.fromLTWH(rect.left, rect.top, 16, 1), SpriteCastPalette.ink);
    }

    if (openS) {
      _drawFilledRect(canvas, Rect.fromLTWH(rect.left, rect.bottom - 3, 16, 2), theme.stoneDark);
      _drawFilledRect(canvas, Rect.fromLTWH(rect.left, rect.bottom - 1, 16, 1), SpriteCastPalette.ink);
      if (h > 0.75) {
        _drawFilledRect(canvas, Rect.fromLTWH(rect.left + 6, rect.bottom, 4, 3), theme.stoneDark);
        _drawFilledRect(canvas, Rect.fromLTWH(rect.left + 7, rect.bottom + 3, 2, 2), SpriteCastPalette.ink);
      } else if ((theme.actNumber == 1 || theme.actNumber == 3) && h2 > 0.82) {
        // Hanging organic cavern vines swaying gently
        final sway = SpriteCastEngine.windSwayPx(animTick, col * 7, px: 1.0);
        _drawFilledRect(canvas, Rect.fromLTWH(rect.left + 4, rect.bottom, 1.5, 5), theme.mossOrTrim);
        _drawFilledRect(canvas, Rect.fromLTWH(rect.left + 4 + sway, rect.bottom + 5, 1.5, 4), theme.mossOrTrim);
      }
    }

    if (openW) {
      _drawFilledRect(canvas, Rect.fromLTWH(rect.left, rect.top, 1, 16), SpriteCastPalette.ink);
      _drawFilledRect(
        canvas,
        Rect.fromLTWH(rect.left + 1, rect.top + 1, 1, 14),
        theme.stoneLight.withValues(alpha: 0.45),
      );
    }

    if (openE) {
      _drawFilledRect(canvas, Rect.fromLTWH(rect.right - 1, rect.top, 1, 16), SpriteCastPalette.ink);
      _drawFilledRect(canvas, Rect.fromLTWH(rect.right - 2, rect.top + 1, 1, 14), theme.stoneDark);
    }
  }

  void _drawOneWayBridge(Canvas canvas, Rect r, DungeonEraTheme theme) {
    _drawFilledRect(canvas, Rect.fromLTWH(r.left, r.top, 16, 5), SpriteCastPalette.ink);
    _drawFilledRect(canvas, Rect.fromLTWH(r.left, r.top + 1, 16, 2), SpriteCastPalette.woodLight);
    _drawFilledRect(canvas, Rect.fromLTWH(r.left, r.top + 3, 16, 1), SpriteCastPalette.woodDark);
    // Plank joints & under-brace
    _drawFilledRect(canvas, Rect.fromLTWH(r.left + 7.5, r.top + 1, 1, 3), SpriteCastPalette.ink);
    _drawFilledRect(canvas, Rect.fromLTWH(r.left + 2, r.top + 5, 2, 3), SpriteCastPalette.woodEdge);
    _drawFilledRect(canvas, Rect.fromLTWH(r.right - 4, r.top + 5, 2, 3), SpriteCastPalette.woodEdge);
    _drawFilledRect(canvas, Rect.fromLTWH(r.left + 2, r.top + 1.5, 1.5, 1.5), theme.accentHighlight);
    _drawFilledRect(canvas, Rect.fromLTWH(r.right - 3.5, r.top + 1.5, 1.5, 1.5), theme.accentHighlight);
  }

  void _drawLadderVine(Canvas canvas, Rect r, DungeonEraTheme theme) {
    _drawFilledRect(canvas, Rect.fromLTWH(r.left + 3, r.top, 2, 16), SpriteCastPalette.woodDark);
    _drawFilledRect(canvas, Rect.fromLTWH(r.right - 5, r.top, 2, 16), SpriteCastPalette.woodDark);
    _drawFilledRect(canvas, Rect.fromLTWH(r.left + 3.5, r.top, 1, 16), SpriteCastPalette.woodLight);
    _drawFilledRect(canvas, Rect.fromLTWH(r.right - 4.5, r.top, 1, 16), SpriteCastPalette.woodLight);
    for (var y = 2.0; y < 16.0; y += 5.0) {
      _drawFilledRect(canvas, Rect.fromLTWH(r.left + 4, r.top + y, 8, 2), SpriteCastPalette.woodMid);
    }
  }

  void _drawSpikesTile(Canvas canvas, Rect r, int col, int row) {
    for (var i = 0; i < 3; i++) {
      final bx = r.left + 1.0 + i * 5.0;
      _drawFilledRect(canvas, Rect.fromLTWH(bx, r.bottom - 4, 4, 4), SpriteCastPalette.ink);
      _drawFilledRect(canvas, Rect.fromLTWH(bx + 1, r.bottom - 8, 2, 6), SpriteCastPalette.endesga32[22]);
      _drawFilledRect(canvas, Rect.fromLTWH(bx + 1.5, r.bottom - 11, 1, 4), SpriteCastPalette.endesga32[20]);
      _drawFilledRect(canvas, Rect.fromLTWH(bx + 1.5, r.bottom - 12, 1, 1.5), SpriteCastPalette.endesga32[19]);
    }
  }

  void _drawCrumbleBlock(
    Canvas canvas,
    Rect r,
    int col,
    int row,
    DungeonEraTheme theme,
    double liveTime,
  ) {
    final st = chamber.crumbleBlocks['${col}_$row'];
    final jitterX = (st != null && st.shakeTimer > 0.0)
        ? math.sin(liveTime * 68.0) * 1.6
        : 0.0;
    final shifted = r.shift(Offset(jitterX, 0));
    _drawFilledRect(canvas, shifted, SpriteCastPalette.ink);
    _drawFilledRect(canvas, shifted.deflate(1), SpriteCastPalette.woodMid);
    _drawFilledRect(canvas, Rect.fromLTWH(shifted.left + 1, shifted.top + 1, 14, 2), SpriteCastPalette.cream);
    _drawFilledRect(canvas, Rect.fromLTWH(shifted.left + 4, shifted.top + 4, 2, 6), SpriteCastPalette.ink);
    _drawFilledRect(canvas, Rect.fromLTWH(shifted.left + 9, shifted.top + 6, 3, 5), SpriteCastPalette.ink);
  }

  void _drawPogoLantern(
    Canvas canvas,
    Rect r,
    DungeonEraTheme theme,
    int animTick,
    double liveTime,
  ) {
    final bob = math.sin(liveTime * 3.2 + r.left) * 1.2;
    final cy = r.center.dy + bob;
    _drawFilledRect(canvas, Rect.fromLTWH(r.center.dx - 0.5, r.top, 1.5, 4), SpriteCastPalette.endesga32[22]);
    _drawFilledRect(canvas, Rect.fromCenter(center: Offset(r.center.dx, cy), width: 10, height: 10), SpriteCastPalette.ink);
    _drawFilledRect(canvas, Rect.fromCenter(center: Offset(r.center.dx, cy), width: 8, height: 8), SpriteCastPalette.endesga32[10]);
    _drawFilledRect(canvas, Rect.fromCenter(center: Offset(r.center.dx, cy), width: 5, height: 5), SpriteCastPalette.endesga32[11]);
    _drawFilledRect(canvas, Rect.fromCenter(center: Offset(r.center.dx, cy), width: 2.5, height: 2.5), SpriteCastPalette.endesga32[19]);
  }

  void _drawGrappleRing(Canvas canvas, Rect r, int animTick, double liveTime) {
    final anchor = _liveGrappleAnchor;
    final isHighlighted = anchor != null && (anchor - r.center).distance < 10.0;
    final ringCol = isHighlighted
        ? SpriteCastPalette.endesga32[18]
        : SpriteCastPalette.endesga32[10];
    _drawFilledCircle(canvas, r.center, 5.5, SpriteCastPalette.ink);
    _drawStrokedCircle(canvas, r.center, 4.2, ringCol, 2.0);
    if (isHighlighted) {
      final pulse = 6.5 + math.sin(liveTime * 8.0) * 1.8;
      _drawStrokedCircle(
        canvas,
        r.center,
        pulse,
        SpriteCastPalette.endesga32[18].withValues(alpha: 0.65),
        1.0,
      );
    }
  }

  void _drawBreakableCrate(Canvas canvas, Rect r, int col, int row) {
    final br = chamber.breakables['${col}_$row'];
    final flash = br != null && br.hitFlashTimer > 0.0;
    final box = Rect.fromLTWH(r.left + 1, r.top + 2, 14, 14);
    _drawFilledRect(canvas, box, SpriteCastPalette.ink);
    _drawFilledRect(
      canvas,
      box.deflate(1),
      flash ? SpriteCastPalette.endesga32[19] : SpriteCastPalette.woodMid,
    );
    if (!flash) {
      _drawFilledRect(canvas, Rect.fromLTWH(box.left + 1, box.top + 1, 12, 2), SpriteCastPalette.woodLight);
      _drawFilledRect(canvas, Rect.fromLTWH(box.left + 2, box.top + 6, 10, 2), SpriteCastPalette.woodDark);
      _drawFilledRect(canvas, Rect.fromLTWH(box.left + 6, box.top + 2, 2, 10), SpriteCastPalette.woodDark);
    }
  }

  void _drawCrystalVein(
    Canvas canvas,
    Rect r,
    int col,
    int row,
    DungeonEraTheme theme,
    int animTick,
  ) {
    final br = chamber.breakables['${col}_$row'];
    final hp = br?.hp ?? 3;
    final shimmer = (animTick ~/ 8).isEven;
    final colMain = shimmer
        ? SpriteCastPalette.endesga32[18]
        : SpriteCastPalette.endesga32[17];
    if (hp >= 1) {
      _drawFilledRect(canvas, Rect.fromLTWH(r.left + 5, r.bottom - 11, 5, 11), SpriteCastPalette.ink);
      _drawFilledRect(canvas, Rect.fromLTWH(r.left + 6, r.bottom - 10, 3, 9), colMain);
      _drawFilledRect(canvas, Rect.fromLTWH(r.left + 6.5, r.bottom - 9, 1, 4), SpriteCastPalette.endesga32[19]);
    }
    if (hp >= 2) {
      _drawFilledRect(canvas, Rect.fromLTWH(r.left + 1, r.bottom - 7, 4, 7), SpriteCastPalette.ink);
      _drawFilledRect(canvas, Rect.fromLTWH(r.left + 2, r.bottom - 6, 2, 5), SpriteCastPalette.endesga32[17]);
    }
    if (hp >= 3) {
      _drawFilledRect(canvas, Rect.fromLTWH(r.left + 10, r.bottom - 8, 5, 8), SpriteCastPalette.ink);
      _drawFilledRect(canvas, Rect.fromLTWH(r.left + 11, r.bottom - 7, 3, 6), colMain);
    }
  }

  void _drawSwitchPedestal(Canvas canvas, Rect r, int col, int row, int animTick) {
    final br = chamber.breakables['${col}_$row'];
    final active = (br?.brokenOrTriggered ?? false) || chamber.roomGateUnlocked;
    _drawFilledRect(canvas, Rect.fromLTWH(r.left + 3, r.bottom - 12, 10, 12), SpriteCastPalette.ink);
    _drawFilledRect(canvas, Rect.fromLTWH(r.left + 4, r.bottom - 11, 8, 10), SpriteCastPalette.endesga32[22]);
    _drawFilledRect(
      canvas,
      Rect.fromLTWH(r.left + 5, r.top + 1, 6, 5),
      active ? SpriteCastPalette.endesga32[18] : SpriteCastPalette.endesga32[8],
    );
  }

  void _drawLockedGate(Canvas canvas, Rect r, DungeonEraTheme theme) {
    _drawFilledRect(canvas, Rect.fromLTWH(r.left + 1, r.top, 14, 16), SpriteCastPalette.ink);
    for (var bx = 3.0; bx <= 11.0; bx += 4.0) {
      _drawFilledRect(canvas, Rect.fromLTWH(r.left + bx, r.top, 2, 16), SpriteCastPalette.endesga32[21]);
    }
    _drawFilledRect(canvas, Rect.fromLTWH(r.left + 2, r.top + 6, 12, 3), SpriteCastPalette.endesga32[10]);
  }

  void _drawCampfireBench(Canvas canvas, Rect r, int animTick, double liveTime) {
    _drawFilledRect(canvas, Rect.fromLTWH(r.left - 4, r.bottom - 8, 15, 8), SpriteCastPalette.ink);
    _drawFilledRect(canvas, Rect.fromLTWH(r.left - 3, r.bottom - 7, 13, 2), SpriteCastPalette.woodLight);
    _drawFilledRect(canvas, Rect.fromLTWH(r.left - 3, r.bottom - 4, 13, 2), SpriteCastPalette.woodMid);
    _drawFilledRect(canvas, Rect.fromLTWH(r.right - 4, r.bottom - 3, 7, 3), SpriteCastPalette.woodDark);

    final cache = DungeonPixelfxSheetCache.instance;
    final spec = cache.specFor('torch_flame');
    final fIdx = spec != null ? ((liveTime * spec.fps).floor() % spec.frames) : 0;
    final drew = cache.drawSheetFrame(
      canvas: canvas,
      reusablePaint: _imgPaint,
      key: 'torch_flame',
      worldX: r.right - 0.5,
      worldY: r.bottom - 1.5,
      frameIndex: fIdx,
      scale: 0.24,
      blendMode: BlendMode.plus,
    );
    if (!drew) {
      final flick = (animTick ~/ 4) % 3;
      _drawFilledRect(
        canvas,
        Rect.fromLTWH(r.right - 3, r.bottom - 8 - flick * 0.8, 5, 6),
        SpriteCastPalette.endesga32[9],
      );
      _drawFilledRect(
        canvas,
        Rect.fromLTWH(r.right - 2, r.bottom - 6 - flick * 0.5, 3, 4),
        SpriteCastPalette.endesga32[11],
      );
    }
  }

  void _drawLoreTablet(
    Canvas canvas,
    Rect r,
    DungeonEraTheme theme,
    int animTick,
    double liveTime,
  ) {
    final pulse = 0.65 + 0.35 * math.sin(liveTime * 3.5);
    _drawFilledRect(canvas, Rect.fromLTWH(r.left + 2, r.top + 1, 12, 15), SpriteCastPalette.ink);
    _drawFilledRect(canvas, Rect.fromLTWH(r.left + 3, r.top + 2, 10, 13), SpriteCastPalette.endesga32[23]);
    final runeCol = SpriteCastPalette.endesga32[18].withValues(alpha: pulse);
    _drawFilledRect(canvas, Rect.fromLTWH(r.left + 5, r.top + 4, 6, 1.5), runeCol);
    _drawFilledRect(canvas, Rect.fromLTWH(r.left + 5, r.top + 7, 5, 1.5), runeCol);
    _drawFilledRect(canvas, Rect.fromLTWH(r.left + 5, r.top + 10, 6, 1.5), runeCol);
  }

  void _drawTreasureChest(Canvas canvas, Rect r, int col, int row) {
    final chestKey = '${chamber.spec.id}:${col}_$row';
    final opened = progress.openedChestIds.contains(chestKey);
    _drawFilledRect(canvas, Rect.fromLTWH(r.left + 1, r.bottom - 11, 14, 11), SpriteCastPalette.ink);
    _drawFilledRect(canvas, Rect.fromLTWH(r.left + 2, r.bottom - 10, 12, 9), SpriteCastPalette.woodMid);
    _drawFilledRect(
      canvas,
      Rect.fromLTWH(r.left + 2, r.bottom - 10, 12, 2),
      opened ? SpriteCastPalette.woodDark : SpriteCastPalette.endesga32[10],
    );
    _drawFilledRect(
      canvas,
      Rect.fromLTWH(r.left + 6.5, r.bottom - 7, 3, 3),
      opened ? SpriteCastPalette.endesga32[22] : SpriteCastPalette.endesga32[11],
    );
  }

  void _drawRoomPortal(
    Canvas canvas,
    Rect r,
    DungeonEraTheme theme,
    int animTick,
    double liveTime,
  ) {
    final glow = 0.55 + 0.45 * math.sin(liveTime * 4.0);
    _drawFilledRect(canvas, Rect.fromLTWH(r.left + 1, r.top - 4, 14, 20), SpriteCastPalette.ink);
    _drawFilledRect(
      canvas,
      Rect.fromLTWH(r.left + 3, r.top - 2, 10, 18),
      theme.accentHighlight.withValues(alpha: 0.35 + 0.30 * glow),
    );
    _drawFilledRect(
      canvas,
      Rect.fromLTWH(r.left + 5, r.top + 1, 6, 15),
      SpriteCastPalette.endesga32[19].withValues(alpha: 0.45 * glow),
    );
  }

  void _drawWallTorch(
    Canvas canvas,
    Rect r,
    DungeonEraTheme theme,
    int animTick,
    double liveTime,
  ) {
    _drawFilledRect(canvas, Rect.fromLTWH(r.center.dx - 1.5, r.top + 6, 3, 7), SpriteCastPalette.woodDark);
    final cache = DungeonPixelfxSheetCache.instance;
    final spec = cache.specFor('torch_flame');
    final phaseShift = (r.left * 0.13).floor();
    final fIdx = spec != null
        ? (((liveTime * spec.fps).floor() + phaseShift) % spec.frames)
        : 0;
    final drew = cache.drawSheetFrame(
      canvas: canvas,
      reusablePaint: _imgPaint,
      key: 'torch_flame',
      worldX: r.center.dx,
      worldY: r.top + 8.0,
      frameIndex: fIdx,
      scale: 0.19,
      blendMode: BlendMode.plus,
    );
    if (!drew) {
      final flick = (animTick ~/ 5) % 2;
      _drawFilledRect(canvas, Rect.fromLTWH(r.center.dx - 2.5, r.top + 2 - flick, 5, 5), theme.torchGlow);
      _drawFilledRect(
        canvas,
        Rect.fromLTWH(r.center.dx - 1.2, r.top + 3.5 - flick * 0.5, 2.4, 2.8),
        SpriteCastPalette.endesga32[19],
      );
    }
  }

  void _drawTimedSwitchBell(
    Canvas canvas,
    Rect r,
    int animTick,
    double liveTime,
  ) {
    final active = chamber.timedGateTimer > 0.0;
    final swing = active ? math.sin(liveTime * 18.0) * 1.6 : 0.0;
    // Iron arch hanger
    _drawFilledRect(canvas, Rect.fromLTWH(r.left + 2, r.top + 1, 12, 2), SpriteCastPalette.ink);
    _drawFilledRect(canvas, Rect.fromLTWH(r.left + 2, r.top + 1, 2, 14), SpriteCastPalette.endesga32[22]);
    _drawFilledRect(canvas, Rect.fromLTWH(r.right - 4, r.top + 1, 2, 14), SpriteCastPalette.endesga32[22]);
    // Brass bell body
    final bellCol = active ? SpriteCastPalette.endesga32[11] : SpriteCastPalette.endesga32[10];
    _drawFilledRect(canvas, Rect.fromLTWH(r.left + 4 + swing, r.top + 4, 8, 8), SpriteCastPalette.ink);
    _drawFilledRect(canvas, Rect.fromLTWH(r.left + 5 + swing, r.top + 5, 6, 6), bellCol);
    _drawFilledRect(canvas, Rect.fromLTWH(r.left + 6.5 + swing, r.top + 11, 3, 2), SpriteCastPalette.endesga32[19]);
    if (active) {
      final frac = (chamber.timedGateTimer / 11.0).clamp(0.0, 1.0);
      _stroke
        ..color = SpriteCastPalette.endesga32[11]
        ..strokeWidth = 1.6;
      canvas.drawArc(
        Rect.fromCenter(center: r.center, width: 16, height: 16),
        -math.pi * 0.5,
        math.pi * 2.0 * frac,
        false,
        _stroke,
      );
    }
  }

  void _drawTimedGate(
    Canvas canvas,
    Rect r,
    DungeonEraTheme theme,
    double liveTime,
  ) {
    final pulse = 0.6 + 0.4 * math.sin(liveTime * 6.0);
    _drawFilledRect(canvas, Rect.fromLTWH(r.left + 1, r.top, 14, 16), SpriteCastPalette.ink);
    for (var bx = 3.0; bx <= 11.0; bx += 4.0) {
      _drawFilledRect(canvas, Rect.fromLTWH(r.left + bx, r.top, 2, 16), SpriteCastPalette.endesga32[10]);
    }
    _drawFilledRect(
      canvas,
      Rect.fromLTWH(r.left + 2, r.top + 6, 12, 3),
      SpriteCastPalette.endesga32[11].withValues(alpha: pulse),
    );
  }

  void _drawPressurePlate(Canvas canvas, Rect r, DungeonEraTheme theme) {
    final pressed = chamber.plateGateUnlocked;
    final plateH = pressed ? 2.0 : 4.0;
    _drawFilledRect(
      canvas,
      Rect.fromLTWH(r.left + 1, r.bottom - plateH - 1, 14, plateH + 1),
      SpriteCastPalette.ink,
    );
    _drawFilledRect(
      canvas,
      Rect.fromLTWH(r.left + 2, r.bottom - plateH, 12, plateH - 1),
      pressed ? SpriteCastPalette.endesga32[18] : SpriteCastPalette.endesga32[10],
    );
  }

  void _drawPlateGate(
    Canvas canvas,
    Rect r,
    DungeonEraTheme theme,
    double liveTime,
  ) {
    final pulse = 0.65 + 0.35 * math.sin(liveTime * 4.5);
    _drawFilledRect(canvas, Rect.fromLTWH(r.left + 1, r.top, 14, 16), SpriteCastPalette.ink);
    for (var bx = 3.0; bx <= 11.0; bx += 4.0) {
      _drawFilledRect(canvas, Rect.fromLTWH(r.left + bx, r.top, 2, 16), SpriteCastPalette.endesga32[17]);
    }
    _drawFilledRect(
      canvas,
      Rect.fromLTWH(r.left + 2, r.top + 6, 12, 3),
      SpriteCastPalette.endesga32[18].withValues(alpha: pulse),
    );
  }

  void _drawWaystone(
    Canvas canvas,
    Rect r,
    DungeonEraTheme theme,
    bool lit,
    double liveTime,
  ) {
    final pulse = 0.70 + 0.30 * math.sin(liveTime * 5.0);
    // Carved stone obelisk pedestal
    _drawFilledRect(canvas, Rect.fromLTWH(r.left + 3, r.top - 4, 10, 20), SpriteCastPalette.ink);
    _drawFilledRect(canvas, Rect.fromLTWH(r.left + 4, r.top - 3, 8, 18), theme.stoneMid);
    _drawFilledRect(canvas, Rect.fromLTWH(r.left + 2, r.bottom - 3, 12, 3), theme.stoneDark);
    // Glowing diamond beacon crystal
    final gemCol = lit
        ? SpriteCastPalette.endesga32[18].withValues(alpha: pulse)
        : SpriteCastPalette.endesga32[22];
    _drawFilledRect(canvas, Rect.fromLTWH(r.left + 6, r.top + 1, 4, 6), gemCol);
    if (lit) {
      _drawFilledRect(canvas, Rect.fromLTWH(r.left + 7, r.top + 2, 2, 3), SpriteCastPalette.endesga32[19]);
    }
  }

  void _drawAmbushSigil(Canvas canvas, Rect r, double liveTime) {
    final col = chamber.ambushActive
        ? SpriteCastPalette.endesga32[8].withValues(alpha: 0.7 + 0.3 * math.sin(liveTime * 10.0))
        : (chamber.ambushCleared
            ? SpriteCastPalette.endesga32[13].withValues(alpha: 0.55)
            : SpriteCastPalette.endesga32[10].withValues(alpha: 0.65));
    _drawFilledRect(canvas, Rect.fromLTWH(r.left + 1, r.bottom - 3, 14, 3), SpriteCastPalette.ink);
    _drawFilledRect(canvas, Rect.fromLTWH(r.left + 2, r.bottom - 2, 12, 1.5), col);
  }

  void _maybeDrawDiscoveryGlint(
    Canvas canvas,
    Offset topCenter, {
    required bool isActionable,
    required Color color,
    required double liveTime,
  }) {
    if (!isActionable) return;
    final dist = (Offset(player.centerX, player.centerY) - topCenter).distance;
    if (dist > 130.0) return;
    final bob = math.sin(liveTime * 5.2 + topCenter.dx * 0.08) * 1.8;
    final pos = Offset(topCenter.dx, topCenter.dy - 7.0 + bob);
    _drawFilledRect(canvas, Rect.fromCenter(center: pos, width: 5, height: 5), SpriteCastPalette.ink);
    _drawFilledRect(canvas, Rect.fromCenter(center: pos, width: 3, height: 3), color);
    _drawFilledRect(canvas, Rect.fromCenter(center: pos, width: 1.4, height: 1.4), SpriteCastPalette.endesga32[19]);
  }

  void _paintMovingPlatforms(
    Canvas canvas,
    DungeonEraTheme theme,
    double liveTime,
  ) {
    for (final mp in chamber.movingPlatforms) {
      // Subtle guide rail track line between start & end waypoints
      final sx = mp.spec.startCol * kDungeonTileSize + mp.width * 0.5;
      final sy = mp.spec.startRow * kDungeonTileSize + mp.height * 0.5;
      final ex = mp.spec.endCol * kDungeonTileSize + mp.width * 0.5;
      final ey = mp.spec.endRow * kDungeonTileSize + mp.height * 0.5;
      _stroke
        ..color = SpriteCastPalette.endesga32[22].withValues(alpha: 0.45)
        ..strokeWidth = 1.5;
      canvas.drawLine(Offset(sx, sy), Offset(ex, ey), _stroke);
      _drawFilledCircle(canvas, Offset(sx, sy), 2.2, SpriteCastPalette.endesga32[23]);
      _drawFilledCircle(canvas, Offset(ex, ey), 2.2, SpriteCastPalette.endesga32[23]);

      // Platform timber & brass clockwork body
      final r = mp.rect;
      _drawFilledRect(canvas, r, SpriteCastPalette.ink);
      _drawFilledRect(canvas, r.deflate(1), SpriteCastPalette.woodMid);
      _drawFilledRect(
        canvas,
        Rect.fromLTWH(r.left + 1, r.top + 1, r.width - 2, 2),
        SpriteCastPalette.woodLight,
      );
      _drawFilledRect(
        canvas,
        Rect.fromLTWH(r.left + 2, r.bottom - 2, r.width - 4, 1.5),
        theme.accentHighlight,
      );
      // Rotating brass end-gears
      final gearBlink = ((liveTime * 8.0).floor().isEven)
          ? SpriteCastPalette.endesga32[11]
          : SpriteCastPalette.endesga32[10];
      _drawFilledRect(canvas, Rect.fromLTWH(r.left + 2, r.top + 2.5, 3, 3), gearBlink);
      _drawFilledRect(canvas, Rect.fromLTWH(r.right - 5, r.top + 2.5, 3, 3), gearBlink);
    }
  }

  void _paintPushBlocks(
    Canvas canvas,
    DungeonEraTheme theme,
    double liveTime,
  ) {
    final glow = 0.65 + 0.35 * math.sin(liveTime * 4.0);
    for (final blk in chamber.pushBlocks) {
      final r = blk.rect;
      SpriteCastEngine.drawSteppedContactShadow(
        canvas,
        Rect.fromLTWH(r.left + 1, r.bottom - 1, r.width - 2, 3),
        castDx: 1.0,
        castDy: 0.5,
        strength: 0.65,
      );
      _drawFilledRect(canvas, r, SpriteCastPalette.ink);
      _drawFilledRect(canvas, r.deflate(1), theme.stoneLight);
      _drawFilledRect(canvas, r.deflate(2.5), theme.stoneMid);
      // Corner brass rivets
      _drawFilledRect(canvas, Rect.fromLTWH(r.left + 2, r.top + 2, 2, 2), SpriteCastPalette.endesga32[10]);
      _drawFilledRect(canvas, Rect.fromLTWH(r.right - 4, r.top + 2, 2, 2), SpriteCastPalette.endesga32[10]);
      _drawFilledRect(canvas, Rect.fromLTWH(r.left + 2, r.bottom - 4, 2, 2), SpriteCastPalette.endesga32[10]);
      _drawFilledRect(canvas, Rect.fromLTWH(r.right - 4, r.bottom - 4, 2, 2), SpriteCastPalette.endesga32[10]);
      // Center luminous counterweight rune
      final runeCol = chamber.plateGateUnlocked
          ? SpriteCastPalette.endesga32[18]
          : SpriteCastPalette.endesga32[11].withValues(alpha: glow);
      _drawFilledRect(canvas, Rect.fromCenter(center: r.center, width: 4.5, height: 4.5), runeCol);
    }
  }

  void _paintAmbushBarriers(Canvas canvas, double liveTime) {
    final pulse = 0.55 + 0.35 * math.sin(liveTime * 10.0);
    final barrierCol = SpriteCastPalette.endesga32[8].withValues(alpha: pulse);
    for (final col in const <int>[65, 121]) {
      final x = col * kDungeonTileSize + 5.0;
      final topY = 12 * kDungeonTileSize;
      final h = 16 * kDungeonTileSize;
      _drawFilledRect(canvas, Rect.fromLTWH(x - 1, topY, 6, h), SpriteCastPalette.ink.withValues(alpha: 0.65));
      _drawFilledRect(canvas, Rect.fromLTWH(x, topY, 4, h), barrierCol);
      _drawFilledRect(canvas, Rect.fromLTWH(x + 1.2, topY, 1.5, h), SpriteCastPalette.endesga32[19].withValues(alpha: pulse));
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  PASS 3–7: LOOT, ENTITIES, ALON HERO, UMALO, SLASHES, SKILLS & PARTICLES
  // ═══════════════════════════════════════════════════════════════════════════

  void _paintLootDrops(Canvas canvas, int animTick, double liveTime) {
    for (final drop in chamber.lootDrops) {
      if (drop.collected) continue;
      final bob = math.sin(liveTime * 6.0 + drop.x) * 1.2;
      final pos = Offset(drop.x, drop.y + bob);
      Color col;
      switch (drop.kind) {
        case DungeonLootKind.archipelagoShard:
          col = SpriteCastPalette.endesga32[11];
          break;
        case DungeonLootKind.resolveOrb:
          col = SpriteCastPalette.endesga32[8];
          break;
        case DungeonLootKind.silkMote:
          col = SpriteCastPalette.endesga32[18];
          break;
        case DungeonLootKind.relicFragment:
          col = SpriteCastPalette.endesga32[29];
          break;
      }
      _drawFilledRect(canvas, Rect.fromCenter(center: pos, width: 5.5, height: 5.5), SpriteCastPalette.ink);
      _drawFilledRect(canvas, Rect.fromCenter(center: pos, width: 3.5, height: 3.5), col);
      _drawFilledRect(canvas, Rect.fromLTWH(pos.dx - 1, pos.dy - 1, 1.2, 1.2), SpriteCastPalette.endesga32[19]);
    }
  }

  void _drawDungeonEntity(
    Canvas canvas,
    DungeonEntityRenderSpec e,
    int animTick,
    double liveTime,
  ) {
    DungeonEnemySpritePainter.paintEntity(
      canvas: canvas,
      e: e,
      worldTimeSec: liveTime,
      animTick: animTick,
    );
  }

  void _paintSilkGrappleLine(Canvas canvas) {
    if (!player.grappleActive) return;
    _stroke
      ..color = SpriteCastPalette.endesga32[18]
      ..strokeWidth = 1.6;
    canvas.drawLine(
      Offset(player.centerX, player.centerY),
      Offset(player.grappleTargetX, player.grappleTargetY),
      _stroke,
    );
    _drawFilledCircle(
      canvas,
      Offset(player.grappleTargetX, player.grappleTargetY),
      3.0,
      SpriteCastPalette.endesga32[19],
    );
  }

  void _paintDashAfterimages(Canvas canvas) {
    final sheet = playerAvatarSheet;
    for (final ghost in player.afterimages) {
      final a = (ghost.alpha * 0.55).clamp(0.0, 0.55);
      if (sheet != null && sheet.width >= kCharFrameWidth * 48) {
        final frameIdx = computeCharacterFrameIndex(
          facing: ghost.facing >= 0 ? AvatarFacing.right : AvatarFacing.left,
          isWalking: true,
          stepFrame: 2,
        );
        final src = Rect.fromLTWH(
          frameIdx * kCharFrameWidth,
          0,
          kCharFrameWidth,
          kCharFrameHeight,
        );
        const drawH = 26.0;
        const drawW = drawH * (kCharFrameWidth / kCharFrameHeight);
        final dst = Rect.fromLTWH(
          ghost.x + player.width * 0.5 - drawW * 0.5,
          ghost.y + player.height - drawH + 1.5,
          drawW,
          drawH,
        );
        _imgPaint
          ..colorFilter = ColorFilter.mode(
            SpriteCastPalette.endesga32[18].withValues(alpha: a),
            BlendMode.srcATop,
          )
          ..color = Color.fromRGBO(255, 255, 255, a);
        canvas.drawImageRect(sheet, src, dst, _imgPaint);
        _imgPaint
          ..colorFilter = null
          ..color = Colors.white;
      } else {
        _drawFilledRect(
          canvas,
          Rect.fromLTWH(ghost.x, ghost.y, player.width, player.height),
          SpriteCastPalette.endesga32[18].withValues(alpha: a),
        );
      }
    }
  }

  void _paintUmaloLanternFamiliar(
    Canvas canvas,
    DungeonEraTheme theme,
    int animTick,
    double liveTime,
    List<({Offset pos, Color color, double radius})> lightEmitters,
  ) {
    final ux = player.centerX - player.facing * 11.0;
    final uy = player.y - 5.0 + math.sin(liveTime * 4.4) * 2.2;
    final pos = Offset(ux, uy);

    _drawFilledRect(canvas, Rect.fromCenter(center: pos, width: 6.5, height: 6.5), SpriteCastPalette.ink);
    _drawFilledRect(canvas, Rect.fromCenter(center: pos, width: 4.5, height: 4.5), SpriteCastPalette.woodLight);
    _drawFilledRect(
      canvas,
      Rect.fromLTWH(pos.dx + (player.facing > 0 ? 0.5 : -2.0), pos.dy - 1.0, 1.5, 1.5),
      SpriteCastPalette.endesga32[11],
    );

    final lanternRadius =
        progress.hasCharmEquipped('tarsier_lantern') ? 82.0 : 56.0;
    lightEmitters.add((
      pos: pos,
      color: SpriteCastPalette.endesga32[11],
      radius: lanternRadius,
    ));
  }

  void _paintAlonHero(
    Canvas canvas,
    DungeonEraTheme theme,
    int animTick,
    double liveTime,
  ) {
    if (player.invulnTimer > 0.0 && !player.isDashing && (animTick % 4 < 2)) {
      return;
    }

    final cx = player.centerX.roundToDouble();
    final bottomY = player.bottom.roundToDouble();

    if (player.isGrounded) {
      SpriteCastEngine.drawSteppedContactShadow(
        canvas,
        Rect.fromCenter(center: Offset(cx, bottomY), width: 10, height: 3),
        castDx: 1.5,
        castDy: 1.0,
        strength: 0.72,
        oval: true,
      );
    }

    // Blazing Meteor Dive aura when diving (`Jump Meteor Landing` Skill Lv 5!)
    if (player.meteorDiveActive) {
      _drawFilledCircle(
        canvas,
        Offset(cx, player.centerY),
        13.5,
        SpriteCastPalette.endesga32[9].withValues(alpha: 0.36),
      );
      _drawStrokedCircle(
        canvas,
        Offset(cx, player.centerY),
        12.0,
        SpriteCastPalette.endesga32[11],
        2.0,
      );
      // Upward fire streaks behind diving Alon
      _stroke
        ..color = SpriteCastPalette.endesga32[11]
        ..strokeWidth = 2.0;
      canvas.drawLine(Offset(cx - 4, player.y), Offset(cx - 5, player.y - 14), _stroke);
      canvas.drawLine(Offset(cx + 4, player.y), Offset(cx + 5, player.y - 14), _stroke);
      canvas.drawLine(Offset(cx, player.y - 2), Offset(cx, player.y - 18), _stroke);
    }

    // Brief 110ms pickup scale-pop (`craft-game-floors` micro-juice!)
    final popScale = player.pickupPopTimer > 0.0
        ? 1.0 + (player.pickupPopTimer / 0.14) * 0.14
        : 1.0;

    canvas.save();
    canvas.translate(cx, bottomY);
    canvas.scale(player.squashX * popScale, player.squashY * popScale);

    final w = player.width;
    final h = player.height;
    final f = player.facing.toDouble();
    final breathY = player.isGrounded && player.vx.abs() < 10.0
        ? math.sin(liveTime * 3.1) * 0.5
        : 0.0;
    final stride = player.isGrounded && player.vx.abs() > 15.0
        ? math.sin(player.runAnimTime) * 2.2
        : 0.0;

    // 1. Dungeon-Only Flowing Silksong Cape trailing opposite velocity
    final capeSway = math.sin(liveTime * 9.0) * 1.4 - (player.vx * 0.015).clamp(-3.5, 3.5);
    final capePath = Path()
      ..moveTo(-f * 2.0, -h + 4.5 + breathY)
      ..lineTo(-f * 9.0 + capeSway, -3.0)
      ..lineTo(-f * 3.5 + capeSway * 0.5, -1.8)
      ..lineTo(f * 1.0, -h + 6.5 + breathY)
      ..close();
    _fill.color = SpriteCastPalette.endesga32[8];
    canvas.drawPath(capePath, _fill);
    _stroke
      ..color = SpriteCastPalette.ink
      ..strokeWidth = 1.0;
    canvas.drawPath(capePath, _stroke);

    // 2. Playable Hero Sprite: Student's Custom School Lobby Character when loaded,
    //    or crisp SpriteCast fallback silhouette while loading / in headless tests.
    final sheet = playerAvatarSheet;
    if (sheet != null && sheet.width >= kCharFrameWidth * 48) {
      final frameIdx = computeDungeonHeroAvatarFrameIndex(player, liveTime);
      final src = Rect.fromLTWH(
        frameIdx * kCharFrameWidth,
        0,
        kCharFrameWidth,
        kCharFrameHeight,
      );
      const drawH = 26.0;
      const drawW = drawH * (kCharFrameWidth / kCharFrameHeight);
      final dst = Rect.fromLTWH(
        -drawW * 0.5,
        -drawH + 1.5 + breathY * 0.5,
        drawW,
        drawH,
      );
      _imgPaint
        ..colorFilter = null
        ..color = Colors.white;
      canvas.drawImageRect(sheet, src, dst, _imgPaint);
    } else {
      _drawFilledRect(canvas, Rect.fromLTWH(-w * 0.5 - 0.5, -h + breathY, w + 1.0, h - 1.0), SpriteCastPalette.ink);
      _drawFilledRect(canvas, Rect.fromLTWH(-w * 0.42, -h + 5.5 + breathY, w * 0.84, 5.5), SpriteCastPalette.endesga32[2]);
      _drawFilledRect(canvas, Rect.fromLTWH(-3.2 + stride * 0.5, -3.5, 2.4, 3.5), SpriteCastPalette.endesga32[24]);
      _drawFilledRect(canvas, Rect.fromLTWH(0.8 - stride * 0.5, -3.5, 2.4, 3.5), SpriteCastPalette.endesga32[24]);
      _drawFilledRect(canvas, Rect.fromLTWH(-4.0, -h + 0.8 + breathY, 8.0, 5.0), SpriteCastPalette.endesga32[30]);
      _drawFilledRect(canvas, Rect.fromLTWH(-4.4, -h - 0.4 + breathY, 8.8, 2.4), SpriteCastPalette.endesga32[25]);
      _drawFilledRect(canvas, Rect.fromLTWH(-4.0, -h + 1.4 + breathY, 8.0, 1.0), theme.accentHighlight);
      _drawFilledRect(canvas, Rect.fromLTWH(f > 0 ? 1.2 : -3.0, -h + 3.0 + breathY, 1.5, 1.5), SpriteCastPalette.ink);
    }

    // 3. Dungeon-Only Shoulder Armor Pauldron & Constitutional Crest (never shown in School Lobby!)
    if (!player.isOnLadder) {
      final hasUpgradedArmor =
          progress.bladeTier.index >= 1 || progress.hasCharmEquipped('sovereign_heart');
      final pauldronColor = progress.bladeTier.index >= 3
          ? SpriteCastPalette.endesga32[10]
          : (hasUpgradedArmor
              ? SpriteCastPalette.endesga32[20]
              : SpriteCastPalette.woodLight);
      final px = f > 0 ? -3.8 : 0.6;
      _drawFilledRect(canvas, Rect.fromLTWH(px - 0.5, -9.8 + breathY, 3.8, 2.8), SpriteCastPalette.ink);
      _drawFilledRect(canvas, Rect.fromLTWH(px, -9.3 + breathY, 2.8, 1.8), pauldronColor);

      // 4. Dungeon-Only Equipped Filipino Historical Weapon (6 purchasable silhouettes!)
      final weapon = progress.equippedWeapon;
      final weaponCol = weapon.accentColor;
      final tierBoost = progress.bladeTier.index * 0.85;
      switch (weapon.id) {
        case 'balisong_daggers':
          // Twin compact butterfly daggers (main + offhand glint)
          final bx = f > 0 ? 3.2 : -8.2;
          _drawFilledRect(canvas, Rect.fromLTWH(bx, -7.2 + breathY, 5.0, 2.2), SpriteCastPalette.ink);
          _drawFilledRect(canvas, Rect.fromLTWH(bx + 0.5, -6.8 + breathY, 4.0, 1.3), weaponCol);
          final obx = f > 0 ? -7.2 : 3.2;
          _drawFilledRect(canvas, Rect.fromLTWH(obx, -5.8 + breathY, 4.4, 1.8), weaponCol);
          break;
        case 'sibat_spear':
          // Long bronze-tipped war spear extending far forward
          final len = 12.5 + tierBoost;
          final bx = f > 0 ? 2.5 : -2.5 - len;
          _drawFilledRect(canvas, Rect.fromLTWH(bx, -7.4 + breathY, len, 2.2), SpriteCastPalette.ink);
          _drawFilledRect(canvas, Rect.fromLTWH(bx + 0.5, -7.0 + breathY, len - 4.0, 1.3), SpriteCastPalette.woodLight);
          final tipX = f > 0 ? bx + len - 4.0 : bx + 0.5;
          _drawFilledRect(canvas, Rect.fromLTWH(tipX, -7.6 + breathY, 4.0, 2.6), weaponCol);
          break;
        case 'yantok_arnis':
          // Twin rattan arnis escrima staves
          final bx = f > 0 ? 3.0 : -10.0;
          _drawFilledRect(canvas, Rect.fromLTWH(bx, -7.6 + breathY, 7.0, 2.2), SpriteCastPalette.ink);
          _drawFilledRect(canvas, Rect.fromLTWH(bx + 0.5, -7.2 + breathY, 6.0, 1.4), weaponCol);
          _drawFilledRect(canvas, Rect.fromLTWH(bx, -5.0 + breathY, 6.2, 1.5), SpriteCastPalette.woodLight);
          break;
        case 'kampilan_greatsword':
          // Broad split-tip Kampilan heavy greatsword!
          final len = 10.5 + tierBoost;
          final bx = f > 0 ? 3.0 : -3.0 - len;
          _drawFilledRect(canvas, Rect.fromLTWH(bx - 0.5, -8.5 + breathY, len + 1.0, 4.2), SpriteCastPalette.ink);
          _drawFilledRect(canvas, Rect.fromLTWH(bx, -8.0 + breathY, len, 3.0), weaponCol);
          _drawFilledRect(canvas, Rect.fromLTWH(bx, -8.0 + breathY, len, 1.0), SpriteCastPalette.endesga32[19]);
          _drawFilledRect(canvas, Rect.fromLTWH(f > 0 ? 2.4 : -4.2, -9.2 + breathY, 1.8, 5.2), SpriteCastPalette.endesga32[10]);
          break;
        case 'pana_war_bow':
          // Curved bamboo recurve war bow + glowing nocked arrow
          final bowX = f > 0 ? 4.2 : -6.2;
          _stroke
            ..color = SpriteCastPalette.ink
            ..strokeWidth = 2.6;
          canvas.drawArc(
            Rect.fromLTWH(bowX - 2.0, -11.5 + breathY, 5.5, 9.5),
            f > 0 ? -math.pi * 0.45 : math.pi * 0.55,
            math.pi * 0.9,
            false,
            _stroke,
          );
          _stroke
            ..color = weaponCol
            ..strokeWidth = 1.4;
          canvas.drawArc(
            Rect.fromLTWH(bowX - 2.0, -11.5 + breathY, 5.5, 9.5),
            f > 0 ? -math.pi * 0.45 : math.pi * 0.55,
            math.pi * 0.9,
            false,
            _stroke,
          );
          break;
        default:
          // Kris-Needle classic forged blade
          final bladeLen = 6.5 + tierBoost;
          final bladeX = f > 0 ? 3.2 : -3.2 - bladeLen;
          _drawFilledRect(canvas, Rect.fromLTWH(bladeX - 0.5, -7.5 + breathY, bladeLen + 1.0, 2.6), SpriteCastPalette.ink);
          _drawFilledRect(canvas, Rect.fromLTWH(bladeX, -7.0 + breathY, bladeLen, 1.6), progress.bladeTier.slashArcColor);
          _drawFilledRect(canvas, Rect.fromLTWH(f > 0 ? 2.6 : -4.0, -8.0 + breathY, 1.4, 3.6), SpriteCastPalette.endesga32[10]);
          break;
      }
    }

    canvas.restore();

    // 5. Active Silk Bind golden healing thread cocoon
    if (combat.isChannelingBind) {
      final p = combat.bindProgress;
      _drawStrokedCircle(
        canvas,
        Offset(cx, player.centerY),
        10.0 + (1.0 - p) * 6.0,
        SpriteCastPalette.endesga32[12].withValues(alpha: 0.78),
        1.8,
      );
    }

    // 6. Active Habeas Aegis Parry Dome!
    if (combat.isParryActive) {
      _drawFilledCircle(
        canvas,
        Offset(cx, player.centerY),
        13.0,
        SpriteCastPalette.endesga32[12].withValues(alpha: 0.28),
      );
      _drawStrokedCircle(
        canvas,
        Offset(cx, player.centerY),
        13.0,
        SpriteCastPalette.endesga32[11],
        1.6,
      );
    }
  }

  void _paintActiveSlashes(Canvas canvas) {
    final cache = DungeonPixelfxSheetCache.instance;
    final p = SpriteCastPalette.endesga32;

    for (final slash in combat.activeSlashes) {
      final hb = slash.worldHitbox(player);
      final alpha = (1.0 - slash.progress * 0.82).clamp(0.18, 1.0);
      final isHeroWhiteFrame = slash.elapsedSec < 0.045;

      double startAngle;
      double sheetRot = 0.0;
      bool sheetFlipX = false;
      const sweepAngle = math.pi * 0.86;
      switch (slash.direction) {
        case DungeonSlashDirection.right:
          startAngle = -math.pi * 0.43;
          sheetFlipX = false;
          break;
        case DungeonSlashDirection.left:
          startAngle = math.pi - math.pi * 0.43;
          sheetFlipX = true;
          break;
        case DungeonSlashDirection.up:
          startAngle = -math.pi * 0.93;
          sheetRot = -math.pi * 0.5;
          break;
        case DungeonSlashDirection.down:
          startAngle = math.pi * 0.07;
          sheetRot = math.pi * 0.5;
          break;
      }

      // Layer 1: Authentic `patch-gg/pixelfx` melee sprite sheet per combo move!
      final sheetKey = slash.pixelfxSheetKey;
      int frameIdx;
      double scale;
      switch (slash.style) {
        case DungeonSlashComboStyle.heavyCleaveFinisher:
          frameIdx = (4 + slash.progress * 11.0).floor().clamp(4, 15);
          scale = 0.34;
          break;
        case DungeonSlashComboStyle.scissorCrossSlash:
          frameIdx = (1 + slash.progress * 7.0).floor().clamp(1, 8);
          scale = 0.31;
          break;
        case DungeonSlashComboStyle.aerialSpinWheel:
          frameIdx = (1 + slash.progress * 7.0).floor().clamp(1, 8);
          scale = 0.29;
          break;
        case DungeonSlashComboStyle.dashThrustLance:
          frameIdx = (1 + slash.progress * 5.0).floor().clamp(1, 6);
          scale = 0.31;
          break;
        case DungeonSlashComboStyle.forehandCut:
          frameIdx = (slash.progress * 7.0).floor().clamp(0, 6);
          scale = 0.28;
          break;
      }

      cache.drawSheetFrame(
        canvas: canvas,
        reusablePaint: _imgPaint,
        key: sheetKey,
        worldX: slash.style == DungeonSlashComboStyle.aerialSpinWheel
            ? player.centerX
            : hb.center.dx,
        worldY: slash.style == DungeonSlashComboStyle.aerialSpinWheel
            ? player.centerY
            : hb.center.dy,
        frameIndex: frameIdx,
        scale: scale,
        flipX: sheetFlipX,
        rotationRad: sheetRot,
        opacity: alpha,
        whiteFlash: isHeroWhiteFrame,
        blendMode: BlendMode.plus,
      );

      // Layer 2: Choreographed geometric blade-energy silhouette per combo move!
      final primaryCol = isHeroWhiteFrame ? p[19] : slash.arcColor;
      switch (slash.style) {
        case DungeonSlashComboStyle.scissorCrossSlash:
          // Scissoring twin X-blades + central crossing star burst!
          _stroke
            ..color = primaryCol.withValues(alpha: alpha)
            ..strokeWidth = 3.0;
          canvas.drawLine(
            Offset(hb.left + 2.0, hb.top + 2.0),
            Offset(hb.right - 2.0, hb.bottom - 2.0),
            _stroke,
          );
          canvas.drawLine(
            Offset(hb.left + 2.0, hb.bottom - 2.0),
            Offset(hb.right - 2.0, hb.top + 2.0),
            _stroke,
          );
          _stroke
            ..color = p[19].withValues(alpha: alpha)
            ..strokeWidth = 1.2;
          canvas.drawLine(
            Offset(hb.left + 3.0, hb.top + 3.0),
            Offset(hb.right - 3.0, hb.bottom - 3.0),
            _stroke,
          );
          canvas.drawLine(
            Offset(hb.left + 3.0, hb.bottom - 3.0),
            Offset(hb.right - 3.0, hb.top + 3.0),
            _stroke,
          );
          _drawFilledCircle(canvas, hb.center, 3.2, p[19].withValues(alpha: alpha));
          break;

        case DungeonSlashComboStyle.dashThrustLance:
          // Piercing multi-streak spear lance + 4-point tip flare!
          final tipX = sheetFlipX ? hb.left : hb.right;
          final baseX = sheetFlipX ? hb.right : hb.left;
          _stroke
            ..color = primaryCol.withValues(alpha: alpha)
            ..strokeWidth = 3.2;
          canvas.drawLine(Offset(baseX, hb.center.dy), Offset(tipX, hb.center.dy), _stroke);
          _stroke
            ..color = p[19].withValues(alpha: alpha)
            ..strokeWidth = 1.3;
          canvas.drawLine(Offset(baseX, hb.center.dy), Offset(tipX, hb.center.dy), _stroke);
          canvas.drawLine(
            Offset(baseX + 4.0, hb.center.dy - 3.5),
            Offset((baseX + tipX) * 0.5, hb.center.dy - 3.5),
            _stroke,
          );
          canvas.drawLine(
            Offset(baseX + 4.0, hb.center.dy + 3.5),
            Offset((baseX + tipX) * 0.5, hb.center.dy + 3.5),
            _stroke,
          );
          _drawFilledRect(
            canvas,
            Rect.fromCenter(center: Offset(tipX, hb.center.dy), width: 7.0, height: 1.8),
            p[19].withValues(alpha: alpha),
          );
          _drawFilledRect(
            canvas,
            Rect.fromCenter(center: Offset(tipX, hb.center.dy), width: 1.8, height: 7.0),
            p[19].withValues(alpha: alpha),
          );
          break;

        case DungeonSlashComboStyle.aerialSpinWheel:
          // 360° tilted cyclone ring around Alon!
          final spinRect = Rect.fromCenter(
            center: Offset(player.centerX, player.centerY - 2.0),
            width: hb.width * 1.25,
            height: hb.height * 0.72,
          );
          _stroke
            ..color = p[18].withValues(alpha: alpha)
            ..strokeWidth = 3.0;
          canvas.drawOval(spinRect, _stroke);
          _stroke
            ..color = p[19].withValues(alpha: alpha)
            ..strokeWidth = 1.2;
          canvas.drawOval(spinRect.deflate(1.6), _stroke);
          break;

        case DungeonSlashComboStyle.heavyCleaveFinisher:
          // Massive molten-gold heavy finisher crescent + ember core!
          _stroke
            ..color = p[9].withValues(alpha: alpha * 0.85)
            ..strokeWidth = 5.4;
          canvas.drawArc(hb.inflate(1.5), startAngle, sweepAngle * 1.08, false, _stroke);
          _stroke
            ..color = primaryCol.withValues(alpha: alpha)
            ..strokeWidth = 3.4;
          canvas.drawArc(hb, startAngle, sweepAngle * 1.05, false, _stroke);
          _stroke
            ..color = p[19].withValues(alpha: alpha)
            ..strokeWidth = 1.5;
          canvas.drawArc(hb.deflate(2.0), startAngle, sweepAngle, false, _stroke);
          break;

        case DungeonSlashComboStyle.forehandCut:
          _stroke
            ..color = primaryCol.withValues(alpha: alpha)
            ..strokeWidth = 3.0;
          canvas.drawArc(hb, startAngle, sweepAngle, false, _stroke);
          _stroke
            ..color = p[19].withValues(alpha: alpha)
            ..strokeWidth = 1.4;
          canvas.drawArc(hb.deflate(2.0), startAngle, sweepAngle, false, _stroke);
          break;
      }
    }
  }

  void _paintActiveSkillEffects(Canvas canvas) {
    final cache = DungeonPixelfxSheetCache.instance;
    for (final fx in combat.activeSkills) {
      final hb = fx.worldHitbox(player);
      final alpha = (1.0 - fx.progress * 0.75).clamp(0.15, 1.0);
      if (fx.skillId == DungeonSilkSkillId.scalesTempest ||
          fx.skillId == DungeonSilkSkillId.habeasAegis) {
        final r = fx.radiusOrLength * (0.65 + 0.35 * fx.progress);
        _drawFilledCircle(canvas, hb.center, r, fx.color.withValues(alpha: alpha * 0.25));
        _drawStrokedCircle(canvas, hb.center, r, fx.color.withValues(alpha: alpha), 2.6);
        _drawStrokedCircle(
          canvas,
          hb.center,
          r * 0.72,
          SpriteCastPalette.endesga32[19].withValues(alpha: alpha * 0.8),
          1.2,
        );
      } else if (fx.skillId == DungeonSilkSkillId.sovereignSunburst) {
        _drawFilledRect(canvas, hb, fx.color.withValues(alpha: alpha * 0.85));
        _drawFilledRect(
          canvas,
          Rect.fromLTWH(hb.left, hb.center.dy - 5.0, hb.width, 10.0),
          SpriteCastPalette.endesga32[19].withValues(alpha: alpha),
        );
        cache.drawSheetFrame(
          canvas: canvas,
          reusablePaint: _imgPaint,
          key: 'sunburst',
          worldX: player.centerX,
          worldY: player.centerY,
          frameIndex: (fx.progress * 24.0).floor(),
          scale: 0.42,
          opacity: alpha,
          blendMode: BlendMode.plus,
        );
      } else {
        _drawFilledRect(canvas, hb, fx.color.withValues(alpha: alpha * 0.75));
        _drawFilledRect(
          canvas,
          Rect.fromLTWH(hb.left, hb.center.dy - 2.5, hb.width, 5.0),
          SpriteCastPalette.endesga32[11].withValues(alpha: alpha),
        );
      }
    }
  }

  void _paintProjectiles(Canvas canvas, double liveTime) {
    final cache = DungeonPixelfxSheetCache.instance;
    for (final p in combat.projectiles) {
      if (p.expired) continue;
      final center = Offset(p.x.roundToDouble(), p.y.roundToDouble());
      if (p.id.startsWith('blade_wave_')) {
        // Traveling golden Sovereign Blade Wave launched by Combo 3 Heavy Cleave!
        final waveRect = Rect.fromCenter(center: center, width: 10.0, height: 18.0);
        final startA = p.vx >= 0 ? -math.pi * 0.42 : math.pi - math.pi * 0.42;
        _stroke
          ..color = SpriteCastPalette.endesga32[9]
          ..strokeWidth = 3.4;
        canvas.drawArc(waveRect, startA, math.pi * 0.84, false, _stroke);
        _stroke
          ..color = p.color
          ..strokeWidth = 2.0;
        canvas.drawArc(waveRect, startA, math.pi * 0.84, false, _stroke);
        _stroke
          ..color = SpriteCastPalette.endesga32[19]
          ..strokeWidth = 1.0;
        canvas.drawArc(waveRect.deflate(1.2), startA, math.pi * 0.78, false, _stroke);
        continue;
      }
      if (p.id.startsWith('war_arrow_') || p.id.startsWith('trap_dart_')) {
        final angle = math.atan2(p.vy, p.vx);
        final spec = cache.specFor('arrow_burst');
        final fIdx = spec != null ? ((liveTime * spec.fps).floor() % spec.frames) : 0;
        final drew = cache.drawSheetFrame(
          canvas: canvas,
          reusablePaint: _imgPaint,
          key: 'arrow_burst',
          worldX: center.dx,
          worldY: center.dy,
          frameIndex: fIdx,
          scale: 0.24,
          rotationRad: angle,
          blendMode: BlendMode.plus,
        );
        // Crisp outlined arrow shaft & head on top (doubles as headless fallback!)
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.rotate(angle);
        _drawFilledRect(canvas, const Rect.fromLTWH(-7, -1.5, 14, 3), SpriteCastPalette.ink);
        _drawFilledRect(
          canvas,
          const Rect.fromLTWH(-6, -0.8, 11, 1.6),
          drew ? SpriteCastPalette.endesga32[19] : p.color,
        );
        _drawFilledRect(canvas, const Rect.fromLTWH(4, -1.8, 3.5, 3.6), p.color);
        canvas.restore();
        continue;
      }
      _drawFilledCircle(canvas, center, p.radius + 1.0, SpriteCastPalette.ink);
      _drawFilledCircle(canvas, center, p.radius, p.color);
      _drawFilledCircle(canvas, center, p.radius * 0.45, SpriteCastPalette.endesga32[19]);
    }
  }

  void _paintParticles(Canvas canvas) {
    for (final pt in particles) {
      if (pt.isExpired) continue;
      _drawFilledRect(
        canvas,
        Rect.fromCenter(center: Offset(pt.x, pt.y), width: pt.size, height: pt.size),
        pt.color.withValues(alpha: pt.alpha),
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  PASS 8–9: TERRARIA DYNAMIC CAVERN LIGHTING & FLOATING COMBAT NUMBERS
  // ═══════════════════════════════════════════════════════════════════════════

  void _paintCavernLightingPass(
    Canvas canvas,
    Offset cam,
    DungeonEraTheme theme,
    List<({Offset pos, Color color, double radius})> emitters,
    int animTick,
    double liveTime,
  ) {
    // Subtle personal Sovereign aura around Alon so dark corridors remain readable
    emitters.add((
      pos: Offset(player.centerX, player.centerY),
      color: theme.accentHighlight,
      radius: 36.0,
    ));

    final darkness = (theme.cavernDarknessAlpha +
            (chamber.spec.isDarkCavern ? 0.18 : 0.0))
        .clamp(0.0, 0.72);
    final viewRect = Rect.fromLTWH(
      cam.dx - 4.0,
      cam.dy - 4.0,
      kDungeonRefWidth + 8.0,
      kDungeonRefHeight + 8.0,
    );
    final flicker = 0.93 + 0.07 * math.sin(liveTime * 13.5);

    // 1. Subtractive Cavern Darkness Lightmap
    // High-glow mode uses authentic dstOut radial cutouts; low-glow skips saveLayer for mobile FPS!
    if (darkness > 0.04) {
      if (highGlowQuality) {
        canvas.saveLayer(viewRect, _layerPaint);
        _drawFilledRect(
          canvas,
          viewRect,
          SpriteCastPalette.ink.withValues(alpha: darkness * 0.78),
        );
        for (final em in emitters) {
          final cutR = (em.radius * 1.28 * flicker).clamp(12.0, 180.0);
          _cutoutPaint.shader = ui.Gradient.radial(
            em.pos,
            cutR,
            <Color>[
              Colors.black,
              Colors.black.withValues(alpha: 0.56),
              Colors.transparent,
            ],
            const <double>[0.0, 0.52, 1.0],
          );
          canvas.drawCircle(em.pos, cutR, _cutoutPaint);
        }
        _cutoutPaint.shader = null;
        canvas.restore();
      } else {
        // Lightweight radial vignette centered on player (zero offscreen saveLayer!)
        _fill.shader = ui.Gradient.radial(
          Offset(player.centerX, player.centerY),
          kDungeonRefWidth * 0.62,
          <Color>[
            Colors.transparent,
            SpriteCastPalette.ink.withValues(alpha: darkness * 0.55),
          ],
          const <double>[0.28, 1.0],
        );
        canvas.drawRect(viewRect, _fill);
        _fill.shader = null;
      }
    }

    // 2. True Additive Volumetric Bloom Halos (`BlendMode.plus`) + Rising Torch Motes
    final bloomIntensity = highGlowQuality ? 0.86 : 0.48;
    for (var i = 0; i < emitters.length; i++) {
      final em = emitters[i];
      final localFlicker = 0.92 + 0.08 * math.sin(liveTime * 12.0 + i * 1.7);
      SpriteCastEngine.drawSteppedPixelLightPool(
        canvas,
        em.pos,
        color: em.color,
        radius: em.radius * localFlicker,
        px: 2.0,
        intensity: bloomIntensity,
      );

      // Warm rising ember/sparks on torches & campfires when high glow quality is active
      if (highGlowQuality && em.radius >= 44.0) {
        for (var m = 0; m < 2; m++) {
          final cycle = ((liveTime * 0.75 + i * 0.31 + m * 0.5) % 1.0);
          final mx = em.pos.dx + math.sin(liveTime * 3.8 + i + m * 2.4) * 5.0;
          final my = em.pos.dy - cycle * 16.0;
          final ma = ((1.0 - cycle) * 0.65).clamp(0.0, 0.65);
          _drawFilledRect(
            canvas,
            Rect.fromLTWH(mx, my, 1.3, 1.3),
            SpriteCastPalette.endesga32[19].withValues(alpha: ma),
          );
        }
      }
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  PASS 10: BIOME-SPECIFIC WEATHER & 1.22x FOREGROUND PARALLAX SILHOUETTES
  // ═══════════════════════════════════════════════════════════════════════════

  void _paintBiomeWeatherLayer(
    Canvas canvas,
    DungeonEraTheme theme,
    Offset cam,
    double liveTime,
  ) {
    final act = theme.actNumber;
    final count = highGlowQuality ? 22 : 12;
    for (var i = 0; i < count; i++) {
      final seed = SpriteCastEngine.hash01(i * 19 + act * 7, act * 31 + 3);
      final seed2 = SpriteCastEngine.hash01(i * 43 + 5, act * 13 + 9);
      switch (act) {
        case 1:
          // Coastal fireflies & sea mist motes drifting softly
          final x = ((seed * kDungeonRefWidth - cam.dx * 0.35 + math.sin(liveTime * 1.4 + i) * 14.0) %
              kDungeonRefWidth);
          final y = ((seed2 * kDungeonRefHeight + math.cos(liveTime * 1.8 + i * 1.7) * 9.0) %
              kDungeonRefHeight);
          final pulse = 0.35 + 0.55 * (0.5 + 0.5 * math.sin(liveTime * 4.0 + i * 2.1));
          _drawFilledRect(
            canvas,
            Rect.fromLTWH(x, y, 1.6, 1.6),
            SpriteCastPalette.endesga32[11].withValues(alpha: pulse),
          );
          break;
        case 2:
          // Intramuros diagonal rain streaks
          final x = ((seed * kDungeonRefWidth + liveTime * -48.0 - cam.dx * 0.25) %
              kDungeonRefWidth);
          final y = ((seed2 * kDungeonRefHeight + liveTime * 120.0) %
              kDungeonRefHeight);
          _stroke
            ..color = SpriteCastPalette.endesga32[19].withValues(alpha: 0.22)
            ..strokeWidth = 0.9;
          canvas.drawLine(Offset(x, y), Offset(x - 2.5, y + 6.0), _stroke);
          break;
        case 3:
          // Barasoain rising candle embers & incense motes
          final x = ((seed * kDungeonRefWidth - cam.dx * 0.3 + math.sin(liveTime * 2.0 + i) * 6.0) %
              kDungeonRefWidth);
          final y = ((seed2 * kDungeonRefHeight - liveTime * (14.0 + seed * 10.0)) %
              kDungeonRefHeight);
          _drawFilledRect(
            canvas,
            Rect.fromLTWH(x, y, 1.5, 1.5),
            SpriteCastPalette.endesga32[10].withValues(alpha: 0.55),
          );
          break;
        case 4:
          // High-altitude Commonwealth wind ribbons
          final x = ((seed * kDungeonRefWidth - liveTime * (55.0 + seed2 * 35.0)) %
              kDungeonRefWidth);
          final y = seed2 * kDungeonRefHeight * 0.85;
          _drawFilledRect(
            canvas,
            Rect.fromLTWH(x, y, 8.0 + seed * 6.0, 0.9),
            SpriteCastPalette.endesga32[19].withValues(alpha: 0.16),
          );
          break;
        case 5:
          // Malinta drifting battlefield ash & glowing cinders
          final x = ((seed * kDungeonRefWidth - liveTime * 18.0 - cam.dx * 0.4) %
              kDungeonRefWidth);
          final y = ((seed2 * kDungeonRefHeight + liveTime * (12.0 + seed * 12.0)) %
              kDungeonRefHeight);
          final col = i % 3 == 0
              ? SpriteCastPalette.endesga32[9].withValues(alpha: 0.65)
              : SpriteCastPalette.endesga32[22].withValues(alpha: 0.42);
          _drawFilledRect(canvas, Rect.fromLTWH(x, y, 1.8, 1.4), col);
          break;
        case 6:
          // Martial Law cold surveillance scan-motes & rain specks
          final x = ((seed * kDungeonRefWidth - cam.dx * 0.25) % kDungeonRefWidth);
          final y = ((seed2 * kDungeonRefHeight + liveTime * 70.0) % kDungeonRefHeight);
          _drawFilledRect(
            canvas,
            Rect.fromLTWH(x, y, 1.2, 3.0),
            SpriteCastPalette.endesga32[18].withValues(alpha: 0.26),
          );
          break;
        default:
          // Act VII People Power rising golden confetti ribbons
          final x = ((seed * kDungeonRefWidth + math.sin(liveTime * 2.6 + i) * 10.0) %
              kDungeonRefWidth);
          final y = ((seed2 * kDungeonRefHeight - liveTime * (18.0 + seed * 14.0)) %
              kDungeonRefHeight);
          final col = i.isEven
              ? SpriteCastPalette.endesga32[11].withValues(alpha: 0.68)
              : SpriteCastPalette.endesga32[10].withValues(alpha: 0.58);
          _drawFilledRect(canvas, Rect.fromLTWH(x, y, 2.2, 1.3), col);
          break;
      }
    }
  }

  void _paintForegroundParallax(
    Canvas canvas,
    DungeonEraTheme theme,
    Offset cam,
    double liveTime,
  ) {
    // 1.22x foreground silhouette framing at bottom corners for deep Hollow Knight parallax
    const spacing = 118.0;
    final scrollX = (cam.dx * 1.22) % spacing;
    final silColor = SpriteCastPalette.ink.withValues(alpha: 0.72);
    final accentSil = theme.stoneDark.withValues(alpha: 0.55);
    final bottomY = kDungeonRefHeight;

    for (var x = -scrollX - 20.0; x < kDungeonRefWidth + 40.0; x += spacing) {
      final sway = math.sin(liveTime * 1.8 + x * 0.05) * 1.5;
      switch (theme.actNumber) {
        case 1:
          // Coastal reed tufts & mangrove fronds
          _drawFilledRect(canvas, Rect.fromLTWH(x, bottomY - 12, 4, 12), silColor);
          _drawFilledRect(canvas, Rect.fromLTWH(x + 4 + sway, bottomY - 17, 3, 17), silColor);
          _drawFilledRect(canvas, Rect.fromLTWH(x + 9, bottomY - 9, 4, 9), accentSil);
          break;
        case 2:
        case 3:
          // Stone parapet / wrought-iron finial posts
          _drawFilledRect(canvas, Rect.fromLTWH(x, bottomY - 14, 5, 14), silColor);
          _drawFilledRect(canvas, Rect.fromLTWH(x - 2, bottomY - 16, 9, 3), accentSil);
          break;
        case 4:
          // Art-Deco vertical steel rivet struts
          _drawFilledRect(canvas, Rect.fromLTWH(x, bottomY - 15, 6, 15), silColor);
          _drawFilledRect(canvas, Rect.fromLTWH(x + 2, bottomY - 18, 2, 18), accentSil);
          break;
        case 5:
        case 6:
          // Bunker concrete bollards & dark cables
          _drawFilledRect(canvas, Rect.fromLTWH(x, bottomY - 11, 10, 11), silColor);
          _drawFilledRect(canvas, Rect.fromLTWH(x + 2, bottomY - 13, 6, 2), accentSil);
          break;
        default:
          // Ceremonial golden banner posts
          _drawFilledRect(canvas, Rect.fromLTWH(x, bottomY - 16, 4, 16), silColor);
          _drawFilledRect(
            canvas,
            Rect.fromLTWH(x + 4, bottomY - 14, 7 + sway * 0.4, 5),
            theme.accentHighlight.withValues(alpha: 0.25),
          );
          break;
      }
    }
  }

  void _paintFloatingCombatNumbers(Canvas canvas) {
    if (_textCache.length > 64) {
      _textCache.clear();
    }
    for (final numItem in combat.floatingNumbers) {
      if (numItem.isExpired) continue;
      final alphaStep = (numItem.opacity * 5.0).round().clamp(1, 5);
      final cacheKey =
          '${numItem.text}|${numItem.isCritical}|${numItem.color.hashCode}|$alphaStep';
      final tp = _textCache.putIfAbsent(cacheKey, () {
        return TextPainter(
          text: TextSpan(
            text: numItem.text,
            style: TextStyle(
              color: numItem.color.withValues(alpha: alphaStep / 5.0),
              fontSize: numItem.isCritical ? 8.5 : 7.0,
              fontWeight: FontWeight.w900,
              shadows: const [
                Shadow(color: SpriteCastPalette.ink, offset: Offset(1, 1)),
              ],
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
      });
      tp.paint(canvas, Offset(numItem.x - tp.width * 0.5, numItem.y - tp.height * 0.5));
    }
  }

  @override
  bool shouldRepaint(covariant DungeonWorldPainter oldDelegate) => true;
}
