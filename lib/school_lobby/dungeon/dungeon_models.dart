import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';

import '../spritecast_engine.dart';

/// Base pixel tile dimension in world units (`16×16` classic Metroidvania tile grid).
/// Paired with the `352×198` pixel-perfect reference viewport (`22 × 12.375` visible tiles),
/// giving Silksong / Terraria cavern scale with crisp readability & early sightlines on mobile.
const double kDungeonTileSize = 16.0;

/// Pixel-perfect reference viewport dimensions (16:9 slightly wider sightline so players
/// never miss NPCs, lore tablets, puzzle switches, or secret alcoves).
const double kDungeonRefWidth = 352.0;
const double kDungeonRefHeight = 198.0;

/// All 26 architectural, traversal, puzzle, hazard, and interactive dungeon tile types.
enum DungeonTileType {
  empty, // '.' — open walkable air
  solidStone, // '#' — auto-tiled solid cavern stone / brickwork
  mossyStone, // 'M' — solid stone with lush era foliage/moss top cap
  oneWayBridge, // '=' — semi-solid wooden platform (jump up through, press Down+Jump to drop)
  ladderVine, // 'H' — climbable bamboo ladder / hanging vine / iron chain
  spikes, // '^' — sharp thorns/bayonets/spikes (pogo-bounceable with downward slash!)
  crumbleBlock, // 'C' — fragile ledge that shakes and collapses 0.45s after stepping on it
  pogoLantern, // 'O' — suspended iron lantern/ring that resets air-dash when pogo-slashed
  grappleRing, // 'G' — brass silk-needle grapple anchor point across wide chasms
  breakableCrate, // 'X' — wooden supply crate/urn that shatters for Shards & Health Orbs
  crystalVein, // '*' — Terraria-style glowing shard crystal vein (3 hits to mine Shards!)
  switchPedestal, // 'S' — constitutional chime switch that opens a Locked Charter Gate
  lockedGate, // 'D' — heavy iron Charter Gate blocking passage until room switch is struck
  campfireBench, // 'B' — Bahay-Pulungan Sanctuary Bench (save, heal, equip Charms, craft)
  loreTablet, // 'L' — glowing Saligang Tala stone inscription unlocking Codex knowledge
  treasureChest, // 'K' — ornate dungeon chest holding Relic Shards or new Charms
  roomPortal, // 'P' — doorway/archway transitioning to an adjacent chamber
  wallTorch, // 'T' — flickering wall sconce casting SpriteCast stepped pixel light
  secretWall, // '?' — cracked hidden wall (looks solid until slashed 2x, revealing secrets!)
  timedSwitch, // '!' — Timed Brass Bell that opens Timed Gates ('%') for 11 seconds!
  timedGate, // '%' — Heavy portcullis open only while chamber's timed bell countdown is active
  pushBlock, // '@' — Movable stone relic block pushed/slashed onto Pressure Plates ('_')
  pressurePlate, // '_' — Recessed floor weight switch that opens Plate Gates ('&')
  plateGate, // '&' — Heavy vault gate unlocked while a Pressure Plate is held down
  waystone, // 'W' — Mid-chamber Waystone Lantern checkpoint for 3x expanded maps
  ambushTrigger, // 'A' — Invisible Trial of Resolve arena trigger locking exits until waves clear
  dartTrapRight, // '>' — Wall dart / rifle-slit turret shooting right periodically
  dartTrapLeft, // '<' — Wall dart / rifle-slit turret shooting left periodically
  pendulumAnchor, // 'V' — Ceiling anchor for swinging iron pendulum blade
  fallingStalactite, // 'Y' — Loose ceiling stalactite / masonry falling when player passes beneath
  retractableSpikes, // 'R' — Cycling brass floor spike grate (Safe -> Warn -> Impale)
  flameVent, // 'E' — Cycling floor flame / poison gas vent column
}

extension DungeonTileTypeX on DungeonTileType {
  /// Returns `true` if this tile blocks full 4-sided AABB movement.
  bool get isFullSolid =>
      this == DungeonTileType.solidStone ||
      this == DungeonTileType.mossyStone ||
      this == DungeonTileType.crumbleBlock ||
      this == DungeonTileType.lockedGate ||
      this == DungeonTileType.timedGate ||
      this == DungeonTileType.plateGate ||
      this == DungeonTileType.secretWall;

  /// Returns `true` if this tile is a semi-solid one-way platform.
  bool get isOneWay => this == DungeonTileType.oneWayBridge;

  /// Returns `true` if the player can climb vertically on this tile.
  bool get isClimbable => this == DungeonTileType.ladderVine;

  /// Returns `true` if touching this tile without i-frames inflicts hazard damage.
  bool get isHazard => this == DungeonTileType.spikes;

  /// Returns `true` if a downward slash bounces the player upward (Silksong pogo!).
  bool get isPogoTarget =>
      this == DungeonTileType.spikes || this == DungeonTileType.pogoLantern;

  /// Returns `true` if this tile can be struck by melee attacks to break or trigger.
  bool get isStrikeable =>
      this == DungeonTileType.breakableCrate ||
      this == DungeonTileType.crystalVein ||
      this == DungeonTileType.switchPedestal ||
      this == DungeonTileType.timedSwitch ||
      this == DungeonTileType.secretWall ||
      this == DungeonTileType.pogoLantern;

  /// Returns `true` if this tile emits dynamic warm/cool cavern light.
  bool get isLightSource =>
      this == DungeonTileType.wallTorch ||
      this == DungeonTileType.campfireBench ||
      this == DungeonTileType.pogoLantern ||
      this == DungeonTileType.crystalVein ||
      this == DungeonTileType.loreTablet ||
      this == DungeonTileType.waystone ||
      this == DungeonTileType.timedSwitch;
}

/// Parses an ASCII map character into a [DungeonTileType].
DungeonTileType dungeonTileFromChar(String ch) {
  switch (ch) {
    case '#':
      return DungeonTileType.solidStone;
    case 'M':
      return DungeonTileType.mossyStone;
    case '=':
      return DungeonTileType.oneWayBridge;
    case 'H':
      return DungeonTileType.ladderVine;
    case '^':
      return DungeonTileType.spikes;
    case 'C':
      return DungeonTileType.crumbleBlock;
    case 'O':
      return DungeonTileType.pogoLantern;
    case 'G':
      return DungeonTileType.grappleRing;
    case 'X':
      return DungeonTileType.breakableCrate;
    case '*':
      return DungeonTileType.crystalVein;
    case 'S':
      return DungeonTileType.switchPedestal;
    case 'D':
      return DungeonTileType.lockedGate;
    case 'B':
      return DungeonTileType.campfireBench;
    case 'L':
      return DungeonTileType.loreTablet;
    case 'K':
      return DungeonTileType.treasureChest;
    case 'P':
      return DungeonTileType.roomPortal;
    case 'T':
      return DungeonTileType.wallTorch;
    case '?':
      return DungeonTileType.secretWall;
    case '!':
      return DungeonTileType.timedSwitch;
    case '%':
      return DungeonTileType.timedGate;
    case '@':
      return DungeonTileType.pushBlock;
    case '_':
      return DungeonTileType.pressurePlate;
    case '&':
      return DungeonTileType.plateGate;
    case 'W':
      return DungeonTileType.waystone;
    case 'A':
      return DungeonTileType.ambushTrigger;
    case '>':
      return DungeonTileType.dartTrapRight;
    case '<':
      return DungeonTileType.dartTrapLeft;
    case 'V':
      return DungeonTileType.pendulumAnchor;
    case 'Y':
      return DungeonTileType.fallingStalactite;
    case 'R':
      return DungeonTileType.retractableSpikes;
    case 'E':
      return DungeonTileType.flameVent;
    default:
      return DungeonTileType.empty;
  }
}

/// Era-specific visual theme strictly derived from SpriteCast `ENDESGA-32` / `Sweetie-16`
/// palettes (`craft-game-floors` Art Direction Floor).
class DungeonEraTheme {
  final int actNumber;
  final String eraTitle;
  final String yearSpan;
  final Color skyTop;
  final Color skyBottom;
  final Color parallaxFar;
  final Color parallaxMid;
  final Color stoneLight;
  final Color stoneMid;
  final Color stoneDark;
  final Color mossOrTrim;
  final Color torchGlow;
  final Color accentHighlight;
  final double cavernDarknessAlpha;

  const DungeonEraTheme({
    required this.actNumber,
    required this.eraTitle,
    required this.yearSpan,
    required this.skyTop,
    required this.skyBottom,
    required this.parallaxFar,
    required this.parallaxMid,
    required this.stoneLight,
    required this.stoneMid,
    required this.stoneDark,
    required this.mossOrTrim,
    required this.torchGlow,
    required this.accentHighlight,
    this.cavernDarknessAlpha = 0.42,
  });
}

/// Curated 7-Era Dungeon Palettes rooted in SpriteCast `ENDESGA-32` & `Sweetie-16`.
final List<DungeonEraTheme> kDungeonEraThemes = <DungeonEraTheme>[
  // Act I: Pre-Colonial Balangay Sea-Caves (Emerald / Torch Amber)
  DungeonEraTheme(
    actNumber: 1,
    eraTitle: 'Balangay Sea-Caverns',
    yearSpan: 'c. 1500 • Pre-Colonial Barangay',
    skyTop: SpriteCastPalette.endesga32[15],
    skyBottom: SpriteCastPalette.endesga32[14],
    parallaxFar: const Color(0xFF132D30),
    parallaxMid: const Color(0xFF1B433E),
    stoneLight: SpriteCastPalette.endesga32[3],
    stoneMid: SpriteCastPalette.endesga32[4],
    stoneDark: SpriteCastPalette.endesga32[5],
    mossOrTrim: SpriteCastPalette.endesga32[12],
    torchGlow: SpriteCastPalette.endesga32[10],
    accentHighlight: SpriteCastPalette.endesga32[11],
    cavernDarknessAlpha: 0.34,
  ),
  // Act II: Intramuros Belltower Bastion (Terracotta / Midnight Slate)
  DungeonEraTheme(
    actNumber: 2,
    eraTitle: 'Intramuros Belltower Bastion',
    yearSpan: '1571–1896 • Spanish Centralization',
    skyTop: SpriteCastPalette.endesga32[25],
    skyBottom: SpriteCastPalette.endesga32[24],
    parallaxFar: const Color(0xFF1F2238),
    parallaxMid: const Color(0xFF312A3E),
    stoneLight: SpriteCastPalette.endesga32[21],
    stoneMid: SpriteCastPalette.endesga32[22],
    stoneDark: SpriteCastPalette.endesga32[23],
    mossOrTrim: SpriteCastPalette.endesga32[0],
    torchGlow: SpriteCastPalette.endesga32[9],
    accentHighlight: SpriteCastPalette.endesga32[10],
    cavernDarknessAlpha: 0.46,
  ),
  // Act III: Barasoain Charter Catacombs (Candle Gold / Parchment Stone)
  DungeonEraTheme(
    actNumber: 3,
    eraTitle: 'Barasoain Charter Catacombs',
    yearSpan: '1898–1899 • Malolos Republic',
    skyTop: const Color(0xFF231826),
    skyBottom: SpriteCastPalette.endesga32[6],
    parallaxFar: const Color(0xFF33212C),
    parallaxMid: const Color(0xFF4B2D33),
    stoneLight: SpriteCastPalette.endesga32[2],
    stoneMid: SpriteCastPalette.endesga32[31],
    stoneDark: SpriteCastPalette.endesga32[5],
    mossOrTrim: SpriteCastPalette.endesga32[10],
    torchGlow: SpriteCastPalette.endesga32[11],
    accentHighlight: SpriteCastPalette.endesga32[8],
    cavernDarknessAlpha: 0.40,
  ),
  // Act IV: Jones Bridge Sky-Citadel (Azure Steel / Art Deco Brass)
  DungeonEraTheme(
    actNumber: 4,
    eraTitle: 'Commonwealth Sky-Citadel',
    yearSpan: '1902–1941 • American & Commonwealth Era',
    skyTop: SpriteCastPalette.endesga32[24],
    skyBottom: SpriteCastPalette.endesga32[16],
    parallaxFar: const Color(0xFF1A3A63),
    parallaxMid: const Color(0xFF2C4D75),
    stoneLight: SpriteCastPalette.endesga32[20],
    stoneMid: SpriteCastPalette.endesga32[21],
    stoneDark: SpriteCastPalette.endesga32[23],
    mossOrTrim: SpriteCastPalette.endesga32[17],
    torchGlow: SpriteCastPalette.endesga32[18],
    accentHighlight: SpriteCastPalette.endesga32[11],
    cavernDarknessAlpha: 0.28,
  ),
  // Act V: Corregidor Malinta Tunnels (Ash Concrete / Crimson Alert)
  DungeonEraTheme(
    actNumber: 5,
    eraTitle: 'Malinta War Tunnels',
    yearSpan: '1942–1945 • Wartime Occupation',
    skyTop: SpriteCastPalette.endesga32[25],
    skyBottom: const Color(0xFF281F26),
    parallaxFar: const Color(0xFF2B242B),
    parallaxMid: const Color(0xFF3B3238),
    stoneLight: SpriteCastPalette.endesga32[21],
    stoneMid: SpriteCastPalette.endesga32[22],
    stoneDark: SpriteCastPalette.endesga32[24],
    mossOrTrim: SpriteCastPalette.endesga32[7],
    torchGlow: SpriteCastPalette.endesga32[8],
    accentHighlight: SpriteCastPalette.endesga32[9],
    cavernDarknessAlpha: 0.56,
  ),
  // Act VI: Obsidian Censor Vault (Deep Plum / Neon Cyan Searchlights)
  DungeonEraTheme(
    actNumber: 6,
    eraTitle: 'Obsidian Censor Vault',
    yearSpan: '1972–1986 • Martial Law & Resistance',
    skyTop: SpriteCastPalette.endesga32[25],
    skyBottom: SpriteCastPalette.endesga32[27],
    parallaxFar: const Color(0xFF251A36),
    parallaxMid: const Color(0xFF39234D),
    stoneLight: SpriteCastPalette.endesga32[22],
    stoneMid: SpriteCastPalette.endesga32[23],
    stoneDark: SpriteCastPalette.endesga32[25],
    mossOrTrim: SpriteCastPalette.endesga32[28],
    torchGlow: SpriteCastPalette.endesga32[18],
    accentHighlight: SpriteCastPalette.endesga32[26],
    cavernDarknessAlpha: 0.54,
  ),
  // Act VII: Altar of the 1987 Sovereign Sun (Radiant Gold / Royal Indigo)
  DungeonEraTheme(
    actNumber: 7,
    eraTitle: 'Spire of the Sovereign Sun',
    yearSpan: '1987–Present • People Power Constitution',
    skyTop: SpriteCastPalette.endesga32[24],
    skyBottom: SpriteCastPalette.endesga32[16],
    parallaxFar: const Color(0xFF273668),
    parallaxMid: const Color(0xFF423D70),
    stoneLight: SpriteCastPalette.endesga32[2],
    stoneMid: SpriteCastPalette.endesga32[3],
    stoneDark: SpriteCastPalette.endesga32[5],
    mossOrTrim: SpriteCastPalette.endesga32[10],
    torchGlow: SpriteCastPalette.endesga32[11],
    accentHighlight: SpriteCastPalette.endesga32[11],
    cavernDarknessAlpha: 0.22,
  ),
];

DungeonEraTheme dungeonThemeForAct(int actNumber) {
  final idx = (actNumber - 1).clamp(0, kDungeonEraThemes.length - 1);
  return kDungeonEraThemes[idx];
}

/// Doorway connecting two chambers in a multi-room Metroidvania dungeon.
class DungeonRoomExit {
  final int col;
  final int row;
  final String targetRoomId;
  final int targetSpawnCol;
  final int targetSpawnRow;
  final String label;
  final bool requiresBossDefeat;

  const DungeonRoomExit({
    required this.col,
    required this.row,
    required this.targetRoomId,
    required this.targetSpawnCol,
    required this.targetSpawnRow,
    required this.label,
    this.requiresBossDefeat = false,
  });
}

/// Enemy placement descriptor inside a chamber.
class DungeonEnemySpawnSpec {
  final String spawnId;
  final String archetypeId;
  final int col;
  final int row;
  final int patrolRadiusTiles;

  const DungeonEnemySpawnSpec({
    required this.spawnId,
    required this.archetypeId,
    required this.col,
    required this.row,
    this.patrolRadiusTiles = 4,
  });
}

/// Moving wooden/clockwork platform traversing horizontally or vertically across a chamber.
class DungeonMovingPlatformSpec {
  final String id;
  final double startCol;
  final double startRow;
  final double endCol;
  final double endRow;
  final int widthTiles;
  final double speedPxPerSec;

  const DungeonMovingPlatformSpec({
    required this.id,
    required this.startCol,
    required this.startRow,
    required this.endCol,
    required this.endRow,
    this.widthTiles = 3,
    this.speedPxPerSec = 36.0,
  });
}

/// Live runtime position/velocity of a moving platform.
class DungeonMovingPlatformState {
  final DungeonMovingPlatformSpec spec;
  double x;
  double y;
  double vx = 0.0;
  double vy = 0.0;
  double phase = 0.0; // 0..1 forward, 1..2 reverse

  DungeonMovingPlatformState(this.spec)
      : x = spec.startCol * kDungeonTileSize,
        y = spec.startRow * kDungeonTileSize;

  double get width => spec.widthTiles * kDungeonTileSize;
  double get height => 6.0;
  Rect get rect => Rect.fromLTWH(x, y, width, height);
}

/// Live runtime state of a movable carved relic block (`@`) that activates pressure plates (`_`).
class DungeonPushBlockState {
  final String id;
  double x;
  double y;
  double vx = 0.0;
  double vy = 0.0;
  final double width;
  final double height;

  DungeonPushBlockState({
    required this.id,
    required this.x,
    required this.y,
    this.width = 14.0,
    this.height = 14.0,
  });

  Rect get rect => Rect.fromLTWH(x, y, width, height);
  double get centerX => x + width * 0.5;
  double get bottom => y + height;
}

/// Wave definition for a Lock-In "Trial of Resolve" Ambush Arena inside a chamber.
/// Era-specific non-moving midground scenery props baked into the static chamber cache.
enum DungeonWorldPropKind {
  // Act I — Pre-1565 Coastal Barangay
  palmTree,
  mangroveRoots,
  balangayHull,
  woodenTotem,
  mossyBoulder,
  // Act II — Spanish Intramuros Siege
  brokenCannon,
  cannonballStack,
  colonialBanner,
  ironStreetLamp,
  printingPress,
  // Act III — Barasoain & Malolos Republic
  churchPew,
  brassCandelabra,
  brokenColumn,
  stainedGlassArch,
  scrollLectern,
  // Act IV — Commonwealth Art-Deco Sky-Bridges
  decoPillar,
  clockworkGear,
  telegraphPole,
  brassStanchion,
  // Act V — WWII Corregidor Malinta Bunkers
  destroyedArtillery,
  sandbagNest,
  ammoCratePile,
  radioMast,
  barbedWirePost,
  // Act VI — Martial Law Obsidian Vault
  concreteBarricade,
  cctvMast,
  newspaperStack,
  steelDrum,
  // Act VII — 1987 Sovereign Golden Altar
  marbleObelisk,
  goldenBrazier,
  flowerArch,
  sunBanner,
}

/// Static placement descriptor for a non-moving environmental scenery prop.
class DungeonWorldPropSpec {
  final DungeonWorldPropKind kind;
  final int col;
  final int row; // Standing floor tile row (bottom rests at `(row + 1) * 16`)
  final bool flipX;
  final bool behindPlayer;
  final double scale;

  const DungeonWorldPropSpec({
    required this.kind,
    required this.col,
    required this.row,
    this.flipX = false,
    this.behindPlayer = true,
    this.scale = 1.0,
  });
}

/// Live runtime state for an environmental dungeon trap (`>`, `<`, `V`, `Y`, `R`, `E`).
class DungeonTrapState {
  final String id;
  final DungeonTileType kind;
  final int col;
  final int row;
  double timer;
  double phaseOffset;
  bool triggered;
  bool fallen;
  double fallingY;
  double fallingVy;
  double shakeTimer;
  double respawnTimer;

  DungeonTrapState({
    required this.id,
    required this.kind,
    required this.col,
    required this.row,
    this.timer = 0.0,
    this.phaseOffset = 0.0,
    this.triggered = false,
    this.fallen = false,
    double? initialY,
    this.fallingVy = 0.0,
    this.shakeTimer = 0.0,
    this.respawnTimer = 0.0,
  }) : fallingY = initialY ?? row * kDungeonTileSize;

  double get anchorX => (col + 0.5) * kDungeonTileSize;
  double get anchorY => row * kDungeonTileSize;

  /// Cycle fraction (`0..3.75s`) for retractable floor spikes (`R`):
  /// `0.0..2.0` safe, `2.0..2.55` warning telegraph, `2.55..3.75` extended spikes!
  double get _spikeCycle => (timer + phaseOffset) % 3.75;
  bool get isSpikeWarning =>
      kind == DungeonTileType.retractableSpikes &&
      _spikeCycle >= 2.0 &&
      _spikeCycle < 2.55;
  bool get isSpikeExtended =>
      kind == DungeonTileType.retractableSpikes && _spikeCycle >= 2.55;

  /// Cycle fraction (`0..4.15s`) for flame/poison vents (`E`):
  /// `0.0..2.2` dormant, `2.2..2.8` hiss warning, `2.8..4.15` erupting column!
  double get _ventCycle => (timer + phaseOffset) % 4.15;
  bool get isVentWarning =>
      kind == DungeonTileType.flameVent &&
      _ventCycle >= 2.2 &&
      _ventCycle < 2.8;
  bool get isVentErupting =>
      kind == DungeonTileType.flameVent && _ventCycle >= 2.8;

  /// Pendulum blade center in world pixels (harmonic arc `46px` chain length).
  Offset pendulumBladeCenter(double worldTimeSec) {
    const chainLen = 46.0;
    final theta = math.sin(worldTimeSec * 2.15 + phaseOffset) * 1.05;
    return Offset(
      anchorX + math.sin(theta) * chainLen,
      anchorY + math.cos(theta) * chainLen,
    );
  }

  /// Active damaging hitbox (or `null` when currently safe/telegraphing/shattered).
  Rect? activeHazardRect(double worldTimeSec) {
    switch (kind) {
      case DungeonTileType.pendulumAnchor:
        final c = pendulumBladeCenter(worldTimeSec);
        return Rect.fromCenter(center: c, width: 14.0, height: 12.0);
      case DungeonTileType.fallingStalactite:
        if (!triggered || fallen || shakeTimer > 0.0) return null;
        return Rect.fromLTWH(col * kDungeonTileSize + 3.0, fallingY, 10.0, 14.0);
      case DungeonTileType.retractableSpikes:
        if (!isSpikeExtended) return null;
        return Rect.fromLTWH(
          col * kDungeonTileSize + 2.0,
          row * kDungeonTileSize + 4.0,
          12.0,
          12.0,
        );
      case DungeonTileType.flameVent:
        if (!isVentErupting) return null;
        return Rect.fromLTWH(
          col * kDungeonTileSize + 2.0,
          (row - 2) * kDungeonTileSize + 4.0,
          12.0,
          44.0,
        );
      default:
        return null;
    }
  }
}

class DungeonAmbushWaveSpec {
  final List<DungeonEnemySpawnSpec> spawns;
  const DungeonAmbushWaveSpec({required this.spawns});
}

/// Static blueprint for one interconnected Metroidvania dungeon chamber.
class DungeonChamberSpec {
  final String id;
  final int actNumber;
  final String title;
  final String subtitle;
  final List<String> asciiGrid; // rows of equal-length tile characters
  final int defaultSpawnCol;
  final int defaultSpawnRow;
  final List<DungeonRoomExit> exits;
  final List<DungeonEnemySpawnSpec> enemySpawns;
  final String? bossId;
  final int bossSpawnCol;
  final int bossSpawnRow;
  final List<String> loreTabletIds;
  final List<String> chestRewardIds;
  final Map<String, String> loreTabletsByTile; // 'col_row' -> loreId
  final Map<String, String> chestRewardsByTile; // 'col_row' -> rewardId
  final List<DungeonMovingPlatformSpec> movingPlatforms;
  final List<DungeonAmbushWaveSpec> ambushWaves;
  final List<DungeonWorldPropSpec> worldProps;
  final String? entryStorySceneId;
  final bool isDarkCavern;
  final bool isBossArena;
  final bool isBenchSanctuary;
  final int minimapCol;
  final int minimapRow;

  const DungeonChamberSpec({
    required this.id,
    required this.actNumber,
    required this.title,
    required this.subtitle,
    required this.asciiGrid,
    required this.defaultSpawnCol,
    required this.defaultSpawnRow,
    this.exits = const <DungeonRoomExit>[],
    this.enemySpawns = const <DungeonEnemySpawnSpec>[],
    this.bossId,
    this.bossSpawnCol = 0,
    this.bossSpawnRow = 0,
    this.loreTabletIds = const <String>[],
    this.chestRewardIds = const <String>[],
    this.loreTabletsByTile = const <String, String>{},
    this.chestRewardsByTile = const <String, String>{},
    this.movingPlatforms = const <DungeonMovingPlatformSpec>[],
    this.ambushWaves = const <DungeonAmbushWaveSpec>[],
    this.worldProps = const <DungeonWorldPropSpec>[],
    this.entryStorySceneId,
    this.isDarkCavern = false,
    this.isBossArena = false,
    this.isBenchSanctuary = false,
    this.minimapCol = 0,
    this.minimapRow = 0,
  });

  /// Resolves the specific lore tablet ID at `(col, row)`, falling back to `loreTabletIds.first`.
  String? loreIdAt(int col, int row) {
    final mapped = loreTabletsByTile['${col}_$row'];
    if (mapped != null) return mapped;
    return loreTabletIds.isNotEmpty ? loreTabletIds.first : null;
  }

  /// Resolves the specific chest reward ID at `(col, row)`, falling back to `chestRewardIds.first`.
  String? chestRewardIdAt(int col, int row) {
    final mapped = chestRewardsByTile['${col}_$row'];
    if (mapped != null) return mapped;
    return chestRewardIds.isNotEmpty ? chestRewardIds.first : null;
  }

  int get rows => asciiGrid.length;
  int get cols => asciiGrid.isEmpty ? 0 : asciiGrid.first.length;
  double get worldWidth => cols * kDungeonTileSize;
  double get worldHeight => rows * kDungeonTileSize;

  DungeonTileType tileAt(int col, int row) {
    if (row < 0 || row >= rows) return DungeonTileType.solidStone;
    final line = asciiGrid[row];
    if (col < 0 || col >= line.length) return DungeonTileType.solidStone;
    return dungeonTileFromChar(line[col]);
  }
}

/// Runtime state of a fragile crumble tile (`C`) in the active chamber.
class CrumbleTileState {
  final int col;
  final int row;
  double shakeTimer; // > 0 while trembling before collapse
  double respawnTimer; // > 0 while collapsed and awaiting respawn
  bool collapsed;

  CrumbleTileState({
    required this.col,
    required this.row,
    this.shakeTimer = 0.0,
    this.respawnTimer = 0.0,
    this.collapsed = false,
  });

  String get key => '${col}_$row';
}

/// Runtime state of a breakable crate (`X`), crystal vein (`*`), switch (`S`),
/// or secret wall (`?`) inside the active chamber.
class BreakableTileState {
  final int col;
  final int row;
  final DungeonTileType kind;
  int hp;
  bool brokenOrTriggered;
  double hitFlashTimer;

  BreakableTileState({
    required this.col,
    required this.row,
    required this.kind,
    required this.hp,
    this.brokenOrTriggered = false,
    this.hitFlashTimer = 0.0,
  });

  String get key => '${col}_$row';
}

/// Terraria-style physical loot pickup dropped by crates, crystal veins, and enemies.
enum DungeonLootKind {
  archipelagoShard, // Currency for Blade upgrades & Charm crafting
  resolveOrb, // Restores 1 Resolve Mask HP
  silkMote, // Restores +18 Civic Silk
  relicFragment, // Rare bonus shards (+15)
}

class DungeonLootDrop {
  final String id;
  final DungeonLootKind kind;
  final int amount;
  double x;
  double y;
  double vx;
  double vy;
  double ageSec;
  bool collected;

  DungeonLootDrop({
    required this.id,
    required this.kind,
    required this.amount,
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    this.ageSec = 0.0,
    this.collected = false,
  });
}

/// Mutable runtime tile overlay layer for the currently loaded chamber
/// (tracks collapsed crumble blocks, opened gates, timed/plate puzzles, push blocks,
/// moving platforms, ambush arenas, broken secret walls & crates, and auto-tile cache).
class DungeonChamberRuntime {
  final DungeonChamberSpec spec;
  final Map<String, CrumbleTileState> crumbleBlocks = <String, CrumbleTileState>{};
  final Map<String, BreakableTileState> breakables = <String, BreakableTileState>{};
  final List<DungeonLootDrop> lootDrops = <DungeonLootDrop>[];
  final List<DungeonMovingPlatformState> movingPlatforms =
      <DungeonMovingPlatformState>[];
  final List<DungeonPushBlockState> pushBlocks = <DungeonPushBlockState>[];
  final List<DungeonTrapState> traps = <DungeonTrapState>[];
  final Set<String> activatedWaystones = <String>{};

  bool roomGateUnlocked;
  bool bossDefeatedInRoom;
  double timedGateTimer = 0.0;
  double timedGateMaxDuration = 11.0;
  bool plateGateUnlocked = false;
  bool ambushActive = false;
  bool ambushCleared;
  int ambushWaveIndex = 0;
  int terrainCacheVersion = 0;

  late Uint8List _autoTileMasks;

  DungeonChamberRuntime(
    this.spec, {
    Set<String> alreadyBrokenKeys = const <String>{},
    this.roomGateUnlocked = false,
    this.bossDefeatedInRoom = false,
    this.ambushCleared = false,
  }) {
    for (final mp in spec.movingPlatforms) {
      movingPlatforms.add(DungeonMovingPlatformState(mp));
    }

    var pushSeq = 0;
    var trapSeq = 0;
    for (var r = 0; r < spec.rows; r++) {
      for (var c = 0; c < spec.cols; c++) {
        final t = spec.tileAt(c, r);
        final key = '${c}_$r';
        if (t == DungeonTileType.crumbleBlock) {
          crumbleBlocks[key] = CrumbleTileState(col: c, row: r);
        } else if (t == DungeonTileType.breakableCrate) {
          breakables[key] = BreakableTileState(
            col: c,
            row: r,
            kind: t,
            hp: 1,
            brokenOrTriggered: alreadyBrokenKeys.contains('${spec.id}:$key'),
          );
        } else if (t == DungeonTileType.crystalVein) {
          breakables[key] = BreakableTileState(
            col: c,
            row: r,
            kind: t,
            hp: 3,
            brokenOrTriggered: alreadyBrokenKeys.contains('${spec.id}:$key'),
          );
        } else if (t == DungeonTileType.secretWall) {
          breakables[key] = BreakableTileState(
            col: c,
            row: r,
            kind: t,
            hp: 2,
            brokenOrTriggered: alreadyBrokenKeys.contains('${spec.id}:$key'),
          );
        } else if (t == DungeonTileType.switchPedestal) {
          breakables[key] = BreakableTileState(
            col: c,
            row: r,
            kind: t,
            hp: 1,
            brokenOrTriggered: roomGateUnlocked,
          );
        } else if (t == DungeonTileType.timedSwitch) {
          breakables[key] = BreakableTileState(
            col: c,
            row: r,
            kind: t,
            hp: 1,
            brokenOrTriggered: false,
          );
        } else if (t == DungeonTileType.pushBlock) {
          pushBlocks.add(
            DungeonPushBlockState(
              id: 'pb_${spec.id}_${pushSeq++}',
              x: c * kDungeonTileSize + 1.0,
              y: (r + 1) * kDungeonTileSize - 14.0,
            ),
          );
        } else if (t == DungeonTileType.dartTrapRight ||
            t == DungeonTileType.dartTrapLeft ||
            t == DungeonTileType.pendulumAnchor ||
            t == DungeonTileType.fallingStalactite ||
            t == DungeonTileType.retractableSpikes ||
            t == DungeonTileType.flameVent) {
          traps.add(
            DungeonTrapState(
              id: 'trap_${spec.id}_${trapSeq++}',
              kind: t,
              col: c,
              row: r,
              phaseOffset: ((c * 0.43 + r * 0.27) % 2.4),
            ),
          );
        }
      }
    }
    _autoTileMasks = Uint8List(math.max(1, spec.rows * spec.cols));
    rebuildAutoTileMasks();
  }

  bool get isTimedGateOpen => timedGateTimer > 0.0;

  /// Precomputes 4-bit cardinal neighbor masks so 3x expanded chambers (`216x32`)
  /// render at locked 60 FPS without 4x repeated tile lookups per tile per frame.
  void rebuildAutoTileMasks() {
    terrainCacheVersion++;
    final rows = spec.rows;
    final cols = spec.cols;
    if (rows <= 0 || cols <= 0) return;
    if (_autoTileMasks.length != rows * cols) {
      _autoTileMasks = Uint8List(rows * cols);
    }
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        var mask = 0;
        if (_isConnectorTile(c, r - 1)) mask |= 1;
        if (_isConnectorTile(c + 1, r)) mask |= 2;
        if (_isConnectorTile(c, r + 1)) mask |= 4;
        if (_isConnectorTile(c - 1, r)) mask |= 8;
        _autoTileMasks[r * cols + c] = mask;
      }
    }
  }

  bool _isConnectorTile(int col, int row) {
    final t = effectiveTileAt(col, row);
    return t == DungeonTileType.solidStone ||
        t == DungeonTileType.mossyStone ||
        t == DungeonTileType.secretWall;
  }

  int autoTileMaskAt(int col, int row) {
    if (row < 0 || row >= spec.rows || col < 0 || col >= spec.cols) return 15;
    return _autoTileMasks[row * spec.cols + col];
  }

  /// Resolves the live effective [DungeonTileType] at `(col, row)`, accounting
  /// for collapsed crumble blocks, unlocked/timed/plate gates, push blocks, and broken walls/crates.
  DungeonTileType effectiveTileAt(int col, int row) {
    final base = spec.tileAt(col, row);
    final key = '${col}_$row';
    if (base == DungeonTileType.pushBlock) {
      // Dynamic push blocks are simulated in `pushBlocks`, so their spawn tile is air
      return DungeonTileType.empty;
    }
    if (base == DungeonTileType.crumbleBlock) {
      final st = crumbleBlocks[key];
      if (st != null && st.collapsed) return DungeonTileType.empty;
    } else if (base == DungeonTileType.lockedGate) {
      if (roomGateUnlocked) return DungeonTileType.empty;
    } else if (base == DungeonTileType.timedGate) {
      if (isTimedGateOpen) return DungeonTileType.empty;
    } else if (base == DungeonTileType.plateGate) {
      if (plateGateUnlocked) return DungeonTileType.empty;
    } else if (base == DungeonTileType.secretWall ||
        base == DungeonTileType.breakableCrate ||
        base == DungeonTileType.crystalVein) {
      final st = breakables[key];
      if (st != null && st.brokenOrTriggered) return DungeonTileType.empty;
    }
    return base;
  }

  bool isSolidAt(int col, int row) => effectiveTileAt(col, row).isFullSolid;
}

/// Upgradeable Blade / Needle Tiers forged at Bahay-Pulungan Benches.
enum DungeonBladeTier {
  bambooSpear, // Tier 0 — Starter (10 dmg)
  kampilanEdge, // Tier 1 — Forged (15 dmg, 45 Shards)
  malolosSteel, // Tier 2 — Forged (22 dmg, 110 Shards)
  sovereignGold, // Tier 3 — Masterwork (32 dmg, 210 Shards)
}

extension DungeonBladeTierX on DungeonBladeTier {
  String get displayName {
    switch (this) {
      case DungeonBladeTier.bambooSpear:
        return 'Balangay Needle';
      case DungeonBladeTier.kampilanEdge:
        return 'Kampilan Silk-Blade';
      case DungeonBladeTier.malolosSteel:
        return 'Malolos Tempered Steel';
      case DungeonBladeTier.sovereignGold:
        return 'Sovereign Sun-Needle';
    }
  }

  int get baseDamage {
    switch (this) {
      case DungeonBladeTier.bambooSpear:
        return 10;
      case DungeonBladeTier.kampilanEdge:
        return 15;
      case DungeonBladeTier.malolosSteel:
        return 22;
      case DungeonBladeTier.sovereignGold:
        return 32;
    }
  }

  double get reachBonusPx {
    switch (this) {
      case DungeonBladeTier.bambooSpear:
        return 0.0;
      case DungeonBladeTier.kampilanEdge:
        return 3.0;
      case DungeonBladeTier.malolosSteel:
        return 6.0;
      case DungeonBladeTier.sovereignGold:
        return 10.0;
    }
  }

  int get upgradeShardCost {
    switch (this) {
      case DungeonBladeTier.bambooSpear:
        return 0;
      case DungeonBladeTier.kampilanEdge:
        return 45;
      case DungeonBladeTier.malolosSteel:
        return 110;
      case DungeonBladeTier.sovereignGold:
        return 210;
    }
  }

  Color get slashArcColor {
    switch (this) {
      case DungeonBladeTier.bambooSpear:
        return SpriteCastPalette.endesga32[2]; // warm ivory silk
      case DungeonBladeTier.kampilanEdge:
        return SpriteCastPalette.endesga32[18]; // bright cyan steel
      case DungeonBladeTier.malolosSteel:
        return SpriteCastPalette.endesga32[10]; // amber steel
      case DungeonBladeTier.sovereignGold:
        return SpriteCastPalette.endesga32[11]; // radiant gold
    }
  }
}

/// The 5 Unlockable Constitutional Silk Skills (cast using the Civic Silk Spool).
enum DungeonSilkSkillId {
  sanduguanThread, // Blazing dash-pierce through enemies
  silkBind, // Focused golden heal restoring 35% Resolve HP
  scalesTempest, // Spinning AoE whirlwind deflecting projectiles
  habeasAegis, // Timed 0.25s Parry Shield triggering golden counter-freeze
  sovereignSunburst, // Screen-wide ultimate constitutional beam
}

class DungeonSilkSkillSpec {
  final DungeonSilkSkillId id;
  final String name;
  final String constitutionalSubtitle;
  final String description;
  final int silkCost;
  final double cooldownSec;
  final double damageMultiplier;
  final int unlockAct;
  final Color fxColor;

  const DungeonSilkSkillSpec({
    required this.id,
    required this.name,
    required this.constitutionalSubtitle,
    required this.description,
    required this.silkCost,
    required this.cooldownSec,
    required this.damageMultiplier,
    required this.unlockAct,
    required this.fxColor,
  });
}

const List<DungeonSilkSkillSpec> kDungeonSilkSkills = <DungeonSilkSkillSpec>[
  DungeonSilkSkillSpec(
    id: DungeonSilkSkillId.sanduguanThread,
    name: 'Sanduguan Thread',
    constitutionalSubtitle: 'Pre-Colonial Blood Pact Lunge',
    description:
        'Unleash a blazing crimson needle-lunge that pierces armored foes with brief invulnerability.',
    silkCost: 24,
    cooldownSec: 0.75,
    damageMultiplier: 2.1,
    unlockAct: 1,
    fxColor: Color(0xFFF77622),
  ),
  DungeonSilkSkillSpec(
    id: DungeonSilkSkillId.silkBind,
    name: 'Silk Bind',
    constitutionalSubtitle: 'Babaylan Focus & Restoration',
    description:
        'Weave golden silk threads around Alon to restore 2 Resolve Masks (works grounded or mid-air!).',
    silkCost: 33,
    cooldownSec: 1.0,
    damageMultiplier: 0.0,
    unlockAct: 1,
    fxColor: Color(0xFF63C74D),
  ),
  DungeonSilkSkillSpec(
    id: DungeonSilkSkillId.scalesTempest,
    name: 'Scales Tempest',
    constitutionalSubtitle: 'Checks & Balances Cyclone',
    description:
        'Spin twin azure silk arcs around Alon, shredding nearby foes and deflecting enemy projectiles.',
    silkCost: 30,
    cooldownSec: 1.15,
    damageMultiplier: 2.4,
    unlockAct: 2,
    fxColor: Color(0xFF2CE8F5),
  ),
  DungeonSilkSkillSpec(
    id: DungeonSilkSkillId.habeasAegis,
    name: 'Habeas Aegis',
    constitutionalSubtitle: 'Art. III Due Process Parry',
    description:
        'Raise a 0.25s emerald counter-ward. Blocking an attack triggers a Golden Parry Freeze and massive blast!',
    silkCost: 20,
    cooldownSec: 0.9,
    damageMultiplier: 3.0,
    unlockAct: 3,
    fxColor: Color(0xFF38B764),
  ),
  DungeonSilkSkillSpec(
    id: DungeonSilkSkillId.sovereignSunburst,
    name: 'Sovereign Sunburst',
    constitutionalSubtitle: 'Art. II Sec. 1 • Ultimate Art',
    description:
        'Channel all seven Charter Seals into a blazing horizontal beam of constitutional radiance!',
    silkCost: 55,
    cooldownSec: 2.2,
    damageMultiplier: 4.2,
    unlockAct: 6,
    fxColor: Color(0xFFFEE761),
  ),
];

DungeonSilkSkillSpec silkSkillSpecFor(DungeonSilkSkillId id) {
  return kDungeonSilkSkills.firstWhere((s) => s.id == id);
}

/// Purchasable Filipino historical weapon equipped at Sanctuary Benches.
class DungeonWeaponSpec {
  final String id;
  final String name;
  final String shortLabel;
  final String description;
  final int shardCost;
  final double damageMultiplier;
  final double cooldownMultiplier;
  final double reachMultiplier;
  final double staggerMultiplier;
  final double knockbackMultiplier;
  final double silkGainMultiplier;
  final bool isRangedBow;
  final bool triggersQuakeOnFinisher;
  final Color accentColor;
  final String? slashSheetOverride;

  const DungeonWeaponSpec({
    required this.id,
    required this.name,
    required this.shortLabel,
    required this.description,
    required this.shardCost,
    this.damageMultiplier = 1.0,
    this.cooldownMultiplier = 1.0,
    this.reachMultiplier = 1.0,
    this.staggerMultiplier = 1.0,
    this.knockbackMultiplier = 1.0,
    this.silkGainMultiplier = 1.0,
    this.isRangedBow = false,
    this.triggersQuakeOnFinisher = false,
    required this.accentColor,
    this.slashSheetOverride,
  });
}

const List<DungeonWeaponSpec> kDungeonWeaponCatalog = <DungeonWeaponSpec>[
  DungeonWeaponSpec(
    id: 'kris_needle',
    name: 'Kris-Needle',
    shortLabel: 'KRIS',
    description: 'Balanced sovereign blade with crisp 3-hit combos & Combo 3 Blade Wave.',
    shardCost: 0,
    accentColor: Color(0xFF2CE8F5),
  ),
  DungeonWeaponSpec(
    id: 'balisong_daggers',
    name: 'Balisong Twin Daggers',
    shortLabel: 'BALISONG',
    description: 'Ultra-fast twin blades (-32% cooldown, +35% Civic Silk gain, shorter reach).',
    shardCost: 90,
    damageMultiplier: 0.78,
    cooldownMultiplier: 0.68,
    reachMultiplier: 0.84,
    staggerMultiplier: 0.85,
    knockbackMultiplier: 0.72,
    silkGainMultiplier: 1.35,
    accentColor: Color(0xFFFF0044),
    slashSheetOverride: 'double_slash',
  ),
  DungeonWeaponSpec(
    id: 'sibat_spear',
    name: 'Sibat War Spear',
    shortLabel: 'SIBAT',
    description: 'Extended piercing war spear (+55% reach, +10% damage, safe anti-shield spacing).',
    shardCost: 130,
    damageMultiplier: 1.10,
    cooldownMultiplier: 1.12,
    reachMultiplier: 1.55,
    staggerMultiplier: 1.15,
    knockbackMultiplier: 1.18,
    accentColor: Color(0xFFFEAE34),
    slashSheetOverride: 'thrust',
  ),
  DungeonWeaponSpec(
    id: 'yantok_arnis',
    name: 'Yantok Arnis Staves',
    shortLabel: 'ARNIS',
    description: 'Rapid hardwood twin staves (+50% Boss Stagger break & wide projectile deflects).',
    shardCost: 150,
    damageMultiplier: 0.95,
    cooldownMultiplier: 0.84,
    reachMultiplier: 1.05,
    staggerMultiplier: 1.50,
    knockbackMultiplier: 1.32,
    silkGainMultiplier: 1.12,
    accentColor: Color(0xFF63C74D),
    slashSheetOverride: 'spin_slash',
  ),
  DungeonWeaponSpec(
    id: 'kampilan_greatsword',
    name: 'Kampilan Greatsword',
    shortLabel: 'KAMPILAN',
    description: 'Massive heavy cleaver (+48% damage, +45% stagger, ground-quake Combo 3 finisher).',
    shardCost: 175,
    damageMultiplier: 1.48,
    cooldownMultiplier: 1.35,
    reachMultiplier: 1.35,
    staggerMultiplier: 1.45,
    knockbackMultiplier: 1.55,
    triggersQuakeOnFinisher: true,
    accentColor: Color(0xFFF77622),
    slashSheetOverride: 'heavy_cleave',
  ),
  DungeonWeaponSpec(
    id: 'pana_war_bow',
    name: 'Pana Recurve War Bow',
    shortLabel: 'WAR BOW',
    description: 'Fires fast piercing war arrows across rooms plus a crisp close-range pommel slash.',
    shardCost: 210,
    damageMultiplier: 1.05,
    cooldownMultiplier: 1.08,
    reachMultiplier: 1.0,
    staggerMultiplier: 0.95,
    knockbackMultiplier: 0.90,
    isRangedBow: true,
    accentColor: Color(0xFFFEE761),
  ),
];

DungeonWeaponSpec weaponSpecById(String id) {
  for (final w in kDungeonWeaponCatalog) {
    if (w.id == id) return w;
  }
  return kDungeonWeaponCatalog.first;
}

/// Progressive character mobility & combat skills unlocked automatically as Hero Level rises!
enum DungeonCharacterSkillId {
  doubleJump, // Level 2
  jumpDash, // Level 3
  hookAttack, // Level 4
  jumpMeteorLanding, // Level 5
}

class DungeonCharacterSkillSpec {
  final DungeonCharacterSkillId id;
  final String name;
  final int unlockLevel;
  final String controlsHint;
  final String description;
  final Color badgeColor;

  const DungeonCharacterSkillSpec({
    required this.id,
    required this.name,
    required this.unlockLevel,
    required this.controlsHint,
    required this.description,
    required this.badgeColor,
  });
}

const List<DungeonCharacterSkillSpec> kDungeonCharacterSkills =
    <DungeonCharacterSkillSpec>[
  DungeonCharacterSkillSpec(
    id: DungeonCharacterSkillId.doubleJump,
    name: 'Double Jump',
    unlockLevel: 2,
    controlsHint: 'JUMP mid-air',
    description: 'Channel a crisp second wind-leap in mid-air to reach high ledges & dodge traps.',
    badgeColor: Color(0xFF2CE8F5),
  ),
  DungeonCharacterSkillSpec(
    id: DungeonCharacterSkillId.jumpDash,
    name: 'Jump Dash',
    unlockLevel: 3,
    controlsHint: 'DASH mid-air',
    description: 'Unlocks full Mid-Air Silk Dash to cross wide chasms & evade aerial ambushes.',
    badgeColor: Color(0xFFFEAE34),
  ),
  DungeonCharacterSkillSpec(
    id: DungeonCharacterSkillId.hookAttack,
    name: 'Hook Attack',
    unlockLevel: 4,
    controlsHint: 'HOOK near enemy',
    description: 'Latch onto nearby enemies with Silk Thread, zipping straight into a 1.4× Hook Strike!',
    badgeColor: Color(0xFFE43B44),
  ),
  DungeonCharacterSkillSpec(
    id: DungeonCharacterSkillId.jumpMeteorLanding,
    name: 'Jump Meteor Landing',
    unlockLevel: 5,
    controlsHint: 'DOWN + DASH mid-air',
    description: 'Dive vertically into a blazing Meteor Slam that erupts on impact for 1.8× AoE damage!',
    badgeColor: Color(0xFFF77622),
  ),
];

DungeonCharacterSkillSpec characterSkillSpecFor(DungeonCharacterSkillId id) {
  for (final s in kDungeonCharacterSkills) {
    if (s.id == id) return s;
  }
  return kDungeonCharacterSkills.first;
}

/// Story Mode Hero XP required to advance from [level] to `level + 1`.
int heroXpRequiredForNextLevel(int level) {
  if (level <= 1) return 90;
  if (level == 2) return 150;
  if (level == 3) return 220;
  if (level == 4) return 300;
  return 360 + (level - 5) * 60;
}

/// Hollow Knight / Silksong-style Charm / Talisman equipped at Bahay-Pulungan Benches.
class DungeonCharmSpec {
  final String id;
  final String name;
  final String description;
  final int notchCost;
  final int craftShardCost;
  final Color badgeColor;

  const DungeonCharmSpec({
    required this.id,
    required this.name,
    required this.description,
    required this.notchCost,
    required this.craftShardCost,
    required this.badgeColor,
  });
}

const List<DungeonCharmSpec> kDungeonCharmCatalog = <DungeonCharmSpec>[
  DungeonCharmSpec(
    id: 'quick_slash_bolo',
    name: 'Quick-Slash Bolo',
    description: 'Reduces melee slash cooldown by 28% for rapid combo chains.',
    notchCost: 2,
    craftShardCost: 35,
    badgeColor: Color(0xFFE43B44),
  ),
  DungeonCharmSpec(
    id: 'long_needle',
    name: 'Long-Needle Reach',
    description: 'Extends sword & pogo-slash reach by +30% for safer spacing.',
    notchCost: 2,
    craftShardCost: 40,
    badgeColor: Color(0xFF0099DB),
  ),
  DungeonCharmSpec(
    id: 'babaylan_bind',
    name: 'Babaylan Fast-Bind',
    description: 'Silk Bind weaves 35% faster and restores +1 bonus Resolve Mask.',
    notchCost: 2,
    craftShardCost: 50,
    badgeColor: Color(0xFF63C74D),
  ),
  DungeonCharmSpec(
    id: 'tarsier_lantern',
    name: 'Tarsier Lantern Sight',
    description: 'Expands Umalo\'s cavern light radius by +45% & reveals nearby secret walls.',
    notchCost: 1,
    craftShardCost: 25,
    badgeColor: Color(0xFFFEE761),
  ),
  DungeonCharmSpec(
    id: 'magnet_shard',
    name: 'Archipelago Magnet',
    description: 'Pulls dropped Shards and Silk Motes toward Alon from across the room.',
    notchCost: 1,
    craftShardCost: 20,
    badgeColor: Color(0xFFFEAE34),
  ),
  DungeonCharmSpec(
    id: 'iron_parry_crest',
    name: 'Iron Parry Crest',
    description: 'Widens Habeas Aegis parry window to 0.36s and boosts counter blast by +35%.',
    notchCost: 2,
    craftShardCost: 55,
    badgeColor: Color(0xFF38B764),
  ),
  DungeonCharmSpec(
    id: 'double_pogo_boots',
    name: 'Wind-Step Anklets',
    description: 'Grants an extra mid-air Double Jump and +12% movement agility.',
    notchCost: 3,
    craftShardCost: 75,
    badgeColor: Color(0xFF2CE8F5),
  ),
  DungeonCharmSpec(
    id: 'scholars_silk',
    name: "Scholar's Silk Spool",
    description: 'Every melee strike generates +40% extra Civic Silk.',
    notchCost: 2,
    craftShardCost: 45,
    badgeColor: Color(0xFFB55088),
  ),
  DungeonCharmSpec(
    id: 'charter_ward',
    name: 'Charter Stalwart Ward',
    description: 'Extends post-damage invulnerability by +0.55s and dampens knockback.',
    notchCost: 1,
    craftShardCost: 30,
    badgeColor: Color(0xFF8B9BB4),
  ),
  DungeonCharmSpec(
    id: 'sovereign_heart',
    name: 'Sovereign Heart',
    description: 'Grants +2 bonus Maximum Resolve Masks while equipped.',
    notchCost: 3,
    craftShardCost: 90,
    badgeColor: Color(0xFFFF0044),
  ),
];

/// Frame-by-frame control input snapshot (shared by Mobile Touch Controls & Keyboard).
class DungeonPlayerInput {
  final double moveX; // -1.0 .. +1.0
  final double moveY; // -1.0 (up) .. +1.0 (down)
  final bool jumpHeld;
  final bool jumpJustPressed;
  final bool jumpJustReleased;
  final bool dashJustPressed;
  final bool slashJustPressed;
  final bool skillJustPressed;
  final bool grappleJustPressed;
  final bool healHeld;
  final bool interactJustPressed;

  const DungeonPlayerInput({
    this.moveX = 0.0,
    this.moveY = 0.0,
    this.jumpHeld = false,
    this.jumpJustPressed = false,
    this.jumpJustReleased = false,
    this.dashJustPressed = false,
    this.slashJustPressed = false,
    this.skillJustPressed = false,
    this.grappleJustPressed = false,
    this.healHeld = false,
    this.interactJustPressed = false,
  });

  bool get dropThroughRequested => moveY > 0.55 && jumpJustPressed;
}

/// Ghost trail sample captured during Silk Dash for Silksong-style afterimages.
class DashAfterimage {
  final double x;
  final double y;
  final int facing;
  double alpha;

  DashAfterimage({
    required this.x,
    required this.y,
    required this.facing,
    this.alpha = 0.65,
  });
}

/// Complete live kinematics, combat resource, & game-feel animation state for Alon.
class DungeonPlayerPhysicsState {
  // Position (top-left of Alon's AABB collider in world pixels)
  double x;
  double y;
  final double width;
  final double height;

  // Velocity (world px/sec)
  double vx;
  double vy;
  int facing; // +1 right, -1 left

  // Ground / Wall / Climb contact flags
  bool isGrounded;
  bool isOnOneWayPlatform;
  bool isTouchingWallLeft;
  bool isTouchingWallRight;
  bool isWallSliding;
  bool isOnLadder;

  // Silksong platforming forgiveness & maneuver timers
  double coyoteTimer;
  double jumpBufferTimer;
  double dropThroughTimer;
  double wallCoyoteTimer;
  int wallCoyoteDir; // -1 wall on left, +1 wall on right
  double wallJumpLockTimer;

  // Dash & air-maneuver state
  double dashTimer;
  double dashCooldownTimer;
  int dashDir;
  bool airDashAvailable;
  bool doubleJumpAvailable;

  // Grapple silk-needle hook & progressive character skill state
  bool grappleActive;
  double grappleTargetX;
  double grappleTargetY;
  double grappleTimer;
  double grappleCooldownTimer;
  bool hookAttackActive;
  String? hookAttackTargetId;
  bool meteorDiveActive;
  double meteorDiveStartY;

  // Combat / survivability stats
  int resolveHp; // Current Resolve Masks (e.g. 6..10)
  int maxResolveHp;
  double civicSilk; // 0..maxCivicSilk
  double maxCivicSilk;
  double invulnTimer;
  double knockbackLockTimer;
  double pogoBounceTimer;

  // Game-feel visual squash/stretch, pickup pop, hard landing, footsteps & dash ghosts
  double squashX;
  double squashY;
  double runAnimTime;
  double idleTime;
  double pickupPopTimer;
  double hardLandingTimer;
  double footstepDustAccum;
  final List<DashAfterimage> afterimages = <DashAfterimage>[];

  // Last safe non-hazard ground position for spike respawn recovery
  double lastSafeGroundX;
  double lastSafeGroundY;

  DungeonPlayerPhysicsState({
    required this.x,
    required this.y,
    this.width = 10.0,
    this.height = 14.0,
    this.vx = 0.0,
    this.vy = 0.0,
    this.facing = 1,
    this.isGrounded = false,
    this.isOnOneWayPlatform = false,
    this.isTouchingWallLeft = false,
    this.isTouchingWallRight = false,
    this.isWallSliding = false,
    this.isOnLadder = false,
    this.coyoteTimer = 0.0,
    this.jumpBufferTimer = 0.0,
    this.dropThroughTimer = 0.0,
    this.wallCoyoteTimer = 0.0,
    this.wallCoyoteDir = 0,
    this.wallJumpLockTimer = 0.0,
    this.dashTimer = 0.0,
    this.dashCooldownTimer = 0.0,
    this.dashDir = 1,
    this.airDashAvailable = true,
    this.doubleJumpAvailable = false,
    this.grappleActive = false,
    this.grappleTargetX = 0.0,
    this.grappleTargetY = 0.0,
    this.grappleTimer = 0.0,
    this.grappleCooldownTimer = 0.0,
    this.hookAttackActive = false,
    this.hookAttackTargetId,
    this.meteorDiveActive = false,
    this.meteorDiveStartY = 0.0,
    this.resolveHp = 6,
    this.maxResolveHp = 6,
    this.civicSilk = 50.0,
    this.maxCivicSilk = 100.0,
    this.invulnTimer = 0.0,
    this.knockbackLockTimer = 0.0,
    this.pogoBounceTimer = 0.0,
    this.squashX = 1.0,
    this.squashY = 1.0,
    this.runAnimTime = 0.0,
    this.idleTime = 0.0,
    this.pickupPopTimer = 0.0,
    this.hardLandingTimer = 0.0,
    this.footstepDustAccum = 0.0,
  })  : lastSafeGroundX = x,
        lastSafeGroundY = y;

  double get centerX => x + width * 0.5;
  double get centerY => y + height * 0.5;
  double get bottom => y + height;
  double get right => x + width;
  Rect get hitbox => Rect.fromLTWH(x, y, width, height);
  bool get isDashing => dashTimer > 0.0;
  bool get isInvulnerable => invulnTimer > 0.0 || isDashing;

  void addSilk(double amount) {
    civicSilk = (civicSilk + amount).clamp(0.0, maxCivicSilk);
  }

  bool spendSilk(double cost) {
    if (civicSilk + 0.001 < cost) return false;
    civicSilk = math.max(0.0, civicSilk - cost);
    return true;
  }
}

/// Persistent Metroidvania Dungeon progression bundled into the student's cloud save!
class DungeonProgressSave {
  final int archipelagoShards;
  final DungeonBladeTier bladeTier;
  final int bonusMaxResolveMasks; // Earned via Bench Mastery Trials & Chests (0..4)
  final int bonusMaxSilk; // 0..60
  final int maxCharmNotches; // Starts at 4, upgradable up to 8
  final Set<String> unlockedCharmIds;
  final List<String> equippedCharmIds;
  final Set<DungeonSilkSkillId> unlockedSkills;
  final DungeonSilkSkillId activeSkill;
  final Set<String> discoveredChamberIds;
  final Set<String> openedChestIds;
  final Set<String> brokenSecretKeys;
  final Set<String> unlockedGateChamberIds;
  final Set<String> defeatedBossIds;
  final Set<String> completedMissionIds;
  final Set<String> rescuedNpcIds;
  // v3.0 Anti-exploit, puzzle, lore & story persistence fields:
  final Set<String> completedMasteryTrialIds;
  final Set<String> clearedBreakableKeys;
  final Set<String> clearedEnemySpawnKeys;
  final Set<String> completedStoryBeatIds;
  final Set<String> discoveredLoreIds;
  final Set<String> clearedAmbushChamberIds;
  final Set<String> counterBreakXpClaimedBossIds;
  final Map<int, int> actMissionKills;
  // v4.0 Progressive Hero Level (unlocks Double Jump, Jump Dash, Hook Attack, Meteor Landing) & Weapon Armory:
  final int heroLevel;
  final int heroXp;
  final Set<String> unlockedWeaponIds;
  final String equippedWeaponId;
  final String checkpointChamberId;
  final int checkpointCol;
  final int checkpointRow;
  final int elixirCount;

  const DungeonProgressSave({
    this.archipelagoShards = 0,
    this.bladeTier = DungeonBladeTier.bambooSpear,
    this.bonusMaxResolveMasks = 0,
    this.bonusMaxSilk = 0,
    this.maxCharmNotches = 4,
    this.unlockedCharmIds = const <String>{'tarsier_lantern'},
    this.equippedCharmIds = const <String>['tarsier_lantern'],
    this.unlockedSkills = const <DungeonSilkSkillId>{
      DungeonSilkSkillId.sanduguanThread,
      DungeonSilkSkillId.silkBind,
    },
    this.activeSkill = DungeonSilkSkillId.sanduguanThread,
    this.discoveredChamberIds = const <String>{'act1_c1_shore'},
    this.openedChestIds = const <String>{},
    this.brokenSecretKeys = const <String>{},
    this.unlockedGateChamberIds = const <String>{},
    this.defeatedBossIds = const <String>{},
    this.completedMissionIds = const <String>{},
    this.rescuedNpcIds = const <String>{},
    this.completedMasteryTrialIds = const <String>{},
    this.clearedBreakableKeys = const <String>{},
    this.clearedEnemySpawnKeys = const <String>{},
    this.completedStoryBeatIds = const <String>{},
    this.discoveredLoreIds = const <String>{},
    this.clearedAmbushChamberIds = const <String>{},
    this.counterBreakXpClaimedBossIds = const <String>{},
    this.actMissionKills = const <int, int>{},
    this.heroLevel = 1,
    this.heroXp = 0,
    this.unlockedWeaponIds = const <String>{'kris_needle'},
    this.equippedWeaponId = 'kris_needle',
    this.checkpointChamberId = 'act1_c1_shore',
    this.checkpointCol = 4,
    this.checkpointRow = 25,
    this.elixirCount = 1,
  });

  bool hasCharmEquipped(String charmId) => equippedCharmIds.contains(charmId);

  DungeonWeaponSpec get equippedWeapon => weaponSpecById(equippedWeaponId);

  bool hasCharacterSkill(DungeonCharacterSkillId id) =>
      heroLevel >= characterSkillSpecFor(id).unlockLevel;

  int get xpToNextHeroLevel => heroXpRequiredForNextLevel(heroLevel);

  /// Awards Story Mode Hero XP, automatically advancing [heroLevel] and reporting
  /// any newly unlocked progressive Character Skills!
  ({
    DungeonProgressSave progress,
    bool leveledUp,
    List<DungeonCharacterSkillSpec> newlyUnlockedSkills,
  }) grantHeroXp(int amount) {
    if (amount <= 0) {
      return (
        progress: this,
        leveledUp: false,
        newlyUnlockedSkills: const <DungeonCharacterSkillSpec>[],
      );
    }
    var lvl = heroLevel.clamp(1, 30);
    var xp = heroXp + amount;
    final unlocked = <DungeonCharacterSkillSpec>[];
    while (lvl < 30 && xp >= heroXpRequiredForNextLevel(lvl)) {
      xp -= heroXpRequiredForNextLevel(lvl);
      lvl++;
      for (final sk in kDungeonCharacterSkills) {
        if (sk.unlockLevel == lvl) {
          unlocked.add(sk);
        }
      }
    }
    return (
      progress: copyWith(heroLevel: lvl, heroXp: xp),
      leveledUp: lvl > heroLevel,
      newlyUnlockedSkills: unlocked,
    );
  }

  /// Permanently removes 20% of the player's consumable commodities (Archipelago Shards
  /// & Resolve Elixirs) upon death, while keeping bought weapons, seals, charms & skills safe.
  ({
    DungeonProgressSave progress,
    int lostShards,
    int lostElixirs,
  }) applyDeathCommodityPenalty() {
    final lostShards =
        archipelagoShards > 0 ? (archipelagoShards * 0.20).ceil() : 0;
    final lostElixirs = elixirCount > 0 ? (elixirCount * 0.20).ceil() : 0;
    return (
      progress: copyWith(
        archipelagoShards: math.max(0, archipelagoShards - lostShards),
        elixirCount: math.max(0, elixirCount - lostElixirs),
      ),
      lostShards: lostShards,
      lostElixirs: lostElixirs,
    );
  }

  int get usedCharmNotches {
    var total = 0;
    for (final id in equippedCharmIds) {
      for (final spec in kDungeonCharmCatalog) {
        if (spec.id == id) {
          total += spec.notchCost;
          break;
        }
      }
    }
    return total;
  }

  int get effectiveMaxResolveMasks =>
      6 + bonusMaxResolveMasks + (hasCharmEquipped('sovereign_heart') ? 2 : 0);

  double get effectiveMaxSilk => (100 + bonusMaxSilk).toDouble();

  bool get isFreshStarterSnapshot =>
      checkpointChamberId == 'act1_c1_shore' &&
      discoveredChamberIds.length <= 1 &&
      defeatedBossIds.isEmpty &&
      openedChestIds.isEmpty;

  DungeonProgressSave copyWith({
    int? archipelagoShards,
    DungeonBladeTier? bladeTier,
    int? bonusMaxResolveMasks,
    int? bonusMaxSilk,
    int? maxCharmNotches,
    Set<String>? unlockedCharmIds,
    List<String>? equippedCharmIds,
    Set<DungeonSilkSkillId>? unlockedSkills,
    DungeonSilkSkillId? activeSkill,
    Set<String>? discoveredChamberIds,
    Set<String>? openedChestIds,
    Set<String>? brokenSecretKeys,
    Set<String>? unlockedGateChamberIds,
    Set<String>? defeatedBossIds,
    Set<String>? completedMissionIds,
    Set<String>? rescuedNpcIds,
    Set<String>? completedMasteryTrialIds,
    Set<String>? clearedBreakableKeys,
    Set<String>? clearedEnemySpawnKeys,
    Set<String>? completedStoryBeatIds,
    Set<String>? discoveredLoreIds,
    Set<String>? clearedAmbushChamberIds,
    Set<String>? counterBreakXpClaimedBossIds,
    Map<int, int>? actMissionKills,
    int? heroLevel,
    int? heroXp,
    Set<String>? unlockedWeaponIds,
    String? equippedWeaponId,
    String? checkpointChamberId,
    int? checkpointCol,
    int? checkpointRow,
    int? elixirCount,
  }) {
    return DungeonProgressSave(
      archipelagoShards: archipelagoShards ?? this.archipelagoShards,
      bladeTier: bladeTier ?? this.bladeTier,
      bonusMaxResolveMasks: bonusMaxResolveMasks ?? this.bonusMaxResolveMasks,
      bonusMaxSilk: bonusMaxSilk ?? this.bonusMaxSilk,
      maxCharmNotches: maxCharmNotches ?? this.maxCharmNotches,
      unlockedCharmIds: unlockedCharmIds ?? this.unlockedCharmIds,
      equippedCharmIds: equippedCharmIds ?? this.equippedCharmIds,
      unlockedSkills: unlockedSkills ?? this.unlockedSkills,
      activeSkill: activeSkill ?? this.activeSkill,
      discoveredChamberIds: discoveredChamberIds ?? this.discoveredChamberIds,
      openedChestIds: openedChestIds ?? this.openedChestIds,
      brokenSecretKeys: brokenSecretKeys ?? this.brokenSecretKeys,
      unlockedGateChamberIds:
          unlockedGateChamberIds ?? this.unlockedGateChamberIds,
      defeatedBossIds: defeatedBossIds ?? this.defeatedBossIds,
      completedMissionIds: completedMissionIds ?? this.completedMissionIds,
      rescuedNpcIds: rescuedNpcIds ?? this.rescuedNpcIds,
      completedMasteryTrialIds:
          completedMasteryTrialIds ?? this.completedMasteryTrialIds,
      clearedBreakableKeys: clearedBreakableKeys ?? this.clearedBreakableKeys,
      clearedEnemySpawnKeys:
          clearedEnemySpawnKeys ?? this.clearedEnemySpawnKeys,
      completedStoryBeatIds:
          completedStoryBeatIds ?? this.completedStoryBeatIds,
      discoveredLoreIds: discoveredLoreIds ?? this.discoveredLoreIds,
      clearedAmbushChamberIds:
          clearedAmbushChamberIds ?? this.clearedAmbushChamberIds,
      counterBreakXpClaimedBossIds:
          counterBreakXpClaimedBossIds ?? this.counterBreakXpClaimedBossIds,
      actMissionKills: actMissionKills ?? this.actMissionKills,
      heroLevel: heroLevel ?? this.heroLevel,
      heroXp: heroXp ?? this.heroXp,
      unlockedWeaponIds: unlockedWeaponIds ?? this.unlockedWeaponIds,
      equippedWeaponId: equippedWeaponId ?? this.equippedWeaponId,
      checkpointChamberId: checkpointChamberId ?? this.checkpointChamberId,
      checkpointCol: checkpointCol ?? this.checkpointCol,
      checkpointRow: checkpointRow ?? this.checkpointRow,
      elixirCount: elixirCount ?? this.elixirCount,
    );
  }

  /// Union-merges two saves safely across devices without losing unlocked skills,
  /// forged blade tiers, charms, discovered map rooms, story beats, or defeated bosses.
  /// When [preferOtherSnapshot] is true (or `this` is a fresh starter install while [other]
  /// has progressed), restores [other]'s checkpoint, active skill, and equipped charms!
  DungeonProgressSave mergeWith(
    DungeonProgressSave other, {
    bool preferOtherSnapshot = false,
  }) {
    final mergedTier = bladeTier.index >= other.bladeTier.index
        ? bladeTier
        : other.bladeTier;
    final useOtherSnap = preferOtherSnapshot ||
        (isFreshStarterSnapshot && !other.isFreshStarterSnapshot);

    final mergedKills = Map<int, int>.from(actMissionKills);
    other.actMissionKills.forEach((actNum, count) {
      mergedKills[actNum] = math.max(mergedKills[actNum] ?? 0, count);
    });

    final mergedUnlockedSkills = <DungeonSilkSkillId>{
      ...unlockedSkills,
      ...other.unlockedSkills,
    };
    final chosenActiveSkill = useOtherSnap ? other.activeSkill : activeSkill;

    return DungeonProgressSave(
      // Authoritative snapshot wins consumable commodities (prevents shard/elixir duplication & 20% death-penalty bypass!)
      archipelagoShards:
          useOtherSnap ? other.archipelagoShards : archipelagoShards,
      bladeTier: mergedTier,
      bonusMaxResolveMasks:
          math.max(bonusMaxResolveMasks, other.bonusMaxResolveMasks),
      bonusMaxSilk: math.max(bonusMaxSilk, other.bonusMaxSilk),
      maxCharmNotches: math.max(maxCharmNotches, other.maxCharmNotches),
      unlockedCharmIds: <String>{...unlockedCharmIds, ...other.unlockedCharmIds},
      equippedCharmIds: useOtherSnap
          ? (other.equippedCharmIds.isNotEmpty
              ? other.equippedCharmIds
              : equippedCharmIds)
          : (equippedCharmIds.isNotEmpty
              ? equippedCharmIds
              : other.equippedCharmIds),
      unlockedSkills: mergedUnlockedSkills,
      activeSkill: mergedUnlockedSkills.contains(chosenActiveSkill)
          ? chosenActiveSkill
          : DungeonSilkSkillId.sanduguanThread,
      discoveredChamberIds: <String>{
        ...discoveredChamberIds,
        ...other.discoveredChamberIds,
      },
      openedChestIds: <String>{...openedChestIds, ...other.openedChestIds},
      brokenSecretKeys: <String>{...brokenSecretKeys, ...other.brokenSecretKeys},
      unlockedGateChamberIds: <String>{
        ...unlockedGateChamberIds,
        ...other.unlockedGateChamberIds,
      },
      defeatedBossIds: <String>{...defeatedBossIds, ...other.defeatedBossIds},
      completedMissionIds: <String>{
        ...completedMissionIds,
        ...other.completedMissionIds,
      },
      rescuedNpcIds: <String>{...rescuedNpcIds, ...other.rescuedNpcIds},
      completedMasteryTrialIds: <String>{
        ...completedMasteryTrialIds,
        ...other.completedMasteryTrialIds,
      },
      clearedBreakableKeys: <String>{
        ...clearedBreakableKeys,
        ...other.clearedBreakableKeys,
      },
      clearedEnemySpawnKeys: <String>{
        ...clearedEnemySpawnKeys,
        ...other.clearedEnemySpawnKeys,
      },
      completedStoryBeatIds: <String>{
        ...completedStoryBeatIds,
        ...other.completedStoryBeatIds,
      },
      discoveredLoreIds: <String>{
        ...discoveredLoreIds,
        ...other.discoveredLoreIds,
      },
      clearedAmbushChamberIds: <String>{
        ...clearedAmbushChamberIds,
        ...other.clearedAmbushChamberIds,
      },
      counterBreakXpClaimedBossIds: <String>{
        ...counterBreakXpClaimedBossIds,
        ...other.counterBreakXpClaimedBossIds,
      },
      actMissionKills: mergedKills,
      heroLevel: math.max(heroLevel, other.heroLevel),
      heroXp: heroLevel > other.heroLevel
          ? heroXp
          : (other.heroLevel > heroLevel
              ? other.heroXp
              : math.max(heroXp, other.heroXp)),
      unlockedWeaponIds: <String>{
        'kris_needle',
        ...unlockedWeaponIds,
        ...other.unlockedWeaponIds,
      },
      equippedWeaponId: useOtherSnap ? other.equippedWeaponId : equippedWeaponId,
      checkpointChamberId:
          useOtherSnap ? other.checkpointChamberId : checkpointChamberId,
      checkpointCol: useOtherSnap ? other.checkpointCol : checkpointCol,
      checkpointRow: useOtherSnap ? other.checkpointRow : checkpointRow,
      elixirCount:
          (useOtherSnap ? other.elixirCount : elixirCount).clamp(0, 5),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'archipelagoShards': archipelagoShards,
        'bladeTier': bladeTier.name,
        'bonusMaxResolveMasks': bonusMaxResolveMasks,
        'bonusMaxSilk': bonusMaxSilk,
        'maxCharmNotches': maxCharmNotches,
        'unlockedCharmIds': unlockedCharmIds.toList(),
        'equippedCharmIds': equippedCharmIds,
        'unlockedSkills': unlockedSkills.map((s) => s.name).toList(),
        'activeSkill': activeSkill.name,
        'discoveredChamberIds': discoveredChamberIds.toList(),
        'openedChestIds': openedChestIds.toList(),
        'brokenSecretKeys': brokenSecretKeys.toList(),
        'unlockedGateChamberIds': unlockedGateChamberIds.toList(),
        'defeatedBossIds': defeatedBossIds.toList(),
        'completedMissionIds': completedMissionIds.toList(),
        'rescuedNpcIds': rescuedNpcIds.toList(),
        'completedMasteryTrialIds': completedMasteryTrialIds.toList(),
        'clearedBreakableKeys': clearedBreakableKeys.toList(),
        'clearedEnemySpawnKeys': clearedEnemySpawnKeys.toList(),
        'completedStoryBeatIds': completedStoryBeatIds.toList(),
        'discoveredLoreIds': discoveredLoreIds.toList(),
        'clearedAmbushChamberIds': clearedAmbushChamberIds.toList(),
        'counterBreakXpClaimedBossIds': counterBreakXpClaimedBossIds.toList(),
        'actMissionKills':
            actMissionKills.map((k, v) => MapEntry(k.toString(), v)),
        'heroLevel': heroLevel,
        'heroXp': heroXp,
        'unlockedWeaponIds': unlockedWeaponIds.toList(),
        'equippedWeaponId': equippedWeaponId,
        'checkpointChamberId': checkpointChamberId,
        'checkpointCol': checkpointCol,
        'checkpointRow': checkpointRow,
        'elixirCount': elixirCount,
      };

  factory DungeonProgressSave.fromJson(Map<String, dynamic> json) {
    final rawTier = json['bladeTier']?.toString() ?? '';
    final tier = DungeonBladeTier.values.firstWhere(
      (e) => e.name == rawTier,
      orElse: () => DungeonBladeTier.bambooSpear,
    );
    final rawSkills = (json['unlockedSkills'] as List?)
            ?.map((e) => e.toString())
            .toSet() ??
        const <String>{};
    final skills = <DungeonSilkSkillId>{
      DungeonSilkSkillId.sanduguanThread,
      DungeonSilkSkillId.silkBind,
      ...DungeonSilkSkillId.values.where((s) => rawSkills.contains(s.name)),
    };
    final rawActive = json['activeSkill']?.toString() ?? '';
    final active = DungeonSilkSkillId.values.firstWhere(
      (e) => e.name == rawActive,
      orElse: () => DungeonSilkSkillId.sanduguanThread,
    );

    final parsedKills = <int, int>{};
    final rawKills = json['actMissionKills'];
    if (rawKills is Map) {
      rawKills.forEach((k, v) {
        final actN = int.tryParse(k.toString());
        if (actN != null && v is num) {
          parsedKills[actN] = v.toInt().clamp(0, 999);
        }
      });
    }

    return DungeonProgressSave(
      archipelagoShards:
          ((json['archipelagoShards'] as num?)?.toInt() ?? 0).clamp(0, 99999),
      bladeTier: tier,
      bonusMaxResolveMasks:
          ((json['bonusMaxResolveMasks'] as num?)?.toInt() ?? 0).clamp(0, 4),
      bonusMaxSilk:
          ((json['bonusMaxSilk'] as num?)?.toInt() ?? 0).clamp(0, 60),
      maxCharmNotches:
          ((json['maxCharmNotches'] as num?)?.toInt() ?? 4).clamp(4, 8),
      unlockedCharmIds: <String>{
        'tarsier_lantern',
        ...?((json['unlockedCharmIds'] as List?)?.map((e) => e.toString())),
      },
      equippedCharmIds: (json['equippedCharmIds'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const <String>['tarsier_lantern'],
      unlockedSkills: skills,
      activeSkill: active,
      discoveredChamberIds: <String>{
        'act1_c1_shore',
        ...?((json['discoveredChamberIds'] as List?)?.map((e) => e.toString())),
      },
      openedChestIds: (json['openedChestIds'] as List?)
              ?.map((e) => e.toString())
              .toSet() ??
          const <String>{},
      brokenSecretKeys: (json['brokenSecretKeys'] as List?)
              ?.map((e) => e.toString())
              .toSet() ??
          const <String>{},
      unlockedGateChamberIds: (json['unlockedGateChamberIds'] as List?)
              ?.map((e) => e.toString())
              .toSet() ??
          const <String>{},
      defeatedBossIds: (json['defeatedBossIds'] as List?)
              ?.map((e) => e.toString())
              .toSet() ??
          const <String>{},
      completedMissionIds: (json['completedMissionIds'] as List?)
              ?.map((e) => e.toString())
              .toSet() ??
          const <String>{},
      rescuedNpcIds: (json['rescuedNpcIds'] as List?)
              ?.map((e) => e.toString())
              .toSet() ??
          const <String>{},
      completedMasteryTrialIds: (json['completedMasteryTrialIds'] as List?)
              ?.map((e) => e.toString())
              .toSet() ??
          const <String>{},
      clearedBreakableKeys: (json['clearedBreakableKeys'] as List?)
              ?.map((e) => e.toString())
              .toSet() ??
          const <String>{},
      clearedEnemySpawnKeys: (json['clearedEnemySpawnKeys'] as List?)
              ?.map((e) => e.toString())
              .toSet() ??
          const <String>{},
      completedStoryBeatIds: (json['completedStoryBeatIds'] as List?)
              ?.map((e) => e.toString())
              .toSet() ??
          const <String>{},
      discoveredLoreIds: (json['discoveredLoreIds'] as List?)
              ?.map((e) => e.toString())
              .toSet() ??
          const <String>{},
      clearedAmbushChamberIds: (json['clearedAmbushChamberIds'] as List?)
              ?.map((e) => e.toString())
              .toSet() ??
          const <String>{},
      counterBreakXpClaimedBossIds:
          (json['counterBreakXpClaimedBossIds'] as List?)
                  ?.map((e) => e.toString())
                  .toSet() ??
              const <String>{},
      actMissionKills: parsedKills,
      heroLevel: ((json['heroLevel'] as num?)?.toInt() ?? 1).clamp(1, 30),
      heroXp: ((json['heroXp'] as num?)?.toInt() ?? 0).clamp(0, 99999),
      unlockedWeaponIds: <String>{
        'kris_needle',
        ...?((json['unlockedWeaponIds'] as List?)?.map((e) => e.toString())),
      },
      equippedWeaponId: json['equippedWeaponId']?.toString() ?? 'kris_needle',
      checkpointChamberId:
          json['checkpointChamberId']?.toString() ?? 'act1_c1_shore',
      checkpointCol: (json['checkpointCol'] as num?)?.toInt() ?? 4,
      checkpointRow: (json['checkpointRow'] as num?)?.toInt() ?? 25,
      elixirCount: ((json['elixirCount'] as num?)?.toInt() ?? 1).clamp(0, 5),
    );
  }

  String encodeJsonString() => jsonEncode(toJson());
}
