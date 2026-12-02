import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'lobby_audio_service.dart';
import 'lobby_data_service.dart';
import 'lobby_sports_gear.dart';
import 'lobby_sports_lan_service.dart';
import 'pixelfx_engine.dart';
import 'school_lobby_avatar.dart';
import 'school_lobby_config.dart';

/// ═══════════════════════════════════════════════════════════════════════════
///  UNITY-GRADE 2.5D CASUAL P2P SPORTS ENGINE (MIS-SHS SPORTS COMPLEX)
/// ═══════════════════════════════════════════════════════════════════════════
///
/// Built following Unity `craft-game-floors` (Camera Rigs, Character Motion,
/// Playable Loop, Game Feel, 2D VFX, Procedural Audio) & `build-multiplayer-game`
/// (Invariants 7, 8, 10, 11: Host Authority, Slot Assignment, Compact State Sync):
///
/// - **Badminton**: `1v1` Singles OR `2v2` Doubles (feathered shuttlecock drag & arc)
/// - **Table Tennis**: `1v1` Singles (fast table-bounce spin rallies)
/// - **Sepak Takraw**: `3v3` Regu (Tekong, Feeder, Striker — 3-touch volley & roll spikes)
/// - **Court Lock**: When a court is occupied by an active match, non-participants are
///   blocked from joining or walking onto the court (zero overlapping!).
/// - **Camera Focus**: Smoothly zooms straight into the active court during play.

enum SportsMatchMode {
  badminton1v1,
  badminton2v2,
  tableTennis1v1,
  sepakTakraw3v3;

  PlayerSportActivity get sport {
    switch (this) {
      case SportsMatchMode.badminton1v1:
      case SportsMatchMode.badminton2v2:
        return PlayerSportActivity.badminton;
      case SportsMatchMode.tableTennis1v1:
        return PlayerSportActivity.tableTennis;
      case SportsMatchMode.sepakTakraw3v3:
        return PlayerSportActivity.sepakTakraw;
    }
  }

  int get teamSize {
    switch (this) {
      case SportsMatchMode.badminton1v1:
      case SportsMatchMode.tableTennis1v1:
        return 1;
      case SportsMatchMode.badminton2v2:
        return 2;
      case SportsMatchMode.sepakTakraw3v3:
        return 3;
    }
  }

  int get maxPlayers => teamSize * 2;
  int get winScore => 7;

  String get formatBadge => '${teamSize}v$teamSize';

  String get label {
    switch (this) {
      case SportsMatchMode.badminton1v1:
        return 'Badminton (1v1)';
      case SportsMatchMode.badminton2v2:
        return 'Badminton (2v2)';
      case SportsMatchMode.tableTennis1v1:
        return 'Table Tennis (1v1)';
      case SportsMatchMode.sepakTakraw3v3:
        return 'Sepak Takraw (3v3)';
    }
  }

  String get emoji => sport.emoji;

  static SportsMatchMode fromName(String? raw) {
    for (final m in SportsMatchMode.values) {
      if (m.name == raw) return m;
    }
    return SportsMatchMode.badminton1v1;
  }
}

enum SportsMatchPhase {
  lobby,
  intro,
  countdown,
  playing,
  pointScored,
  finished;

  bool get isActiveOnCourt => this != SportsMatchPhase.finished;

  static SportsMatchPhase fromName(String? raw) {
    for (final p in SportsMatchPhase.values) {
      if (p.name == raw) return p;
    }
    return SportsMatchPhase.lobby;
  }
}

/// Unity + PixelFX tactical shot & skill tiers for each casual court sport.
enum SportsSkillType {
  normal,
  power,
  special;

  int get code => index;

  static SportsSkillType fromCode(int code) {
    if (code == 1) return SportsSkillType.power;
    if (code == 2) return SportsSkillType.special;
    return SportsSkillType.normal;
  }
}

/// Sport-specific UI label & emoji metadata for the Unity/PixelFX Skill Buttons.
({String normalLabel, String powerLabel, String specialLabel, String specialEmoji})
    sportsSkillLabelsFor(PlayerSportActivity sport) {
  switch (sport) {
    case PlayerSportActivity.badminton:
      return (
        normalLabel: 'CLEAR',
        powerLabel: 'SMASH',
        specialLabel: 'NET DROP',
        specialEmoji: '🍃',
      );
    case PlayerSportActivity.tableTennis:
      return (
        normalLabel: 'DRIVE',
        powerLabel: 'TOPSPIN',
        specialLabel: 'CURVE SPIN',
        specialEmoji: '🌀',
      );
    case PlayerSportActivity.sepakTakraw:
      return (
        normalLabel: 'SIPA / SET',
        powerLabel: 'ROLL SPIKE',
        specialLabel: 'DIVE SAVE',
        specialEmoji: '🛡️',
      );
    case PlayerSportActivity.none:
      return (
        normalLabel: 'HIT',
        powerLabel: 'POWER',
        specialLabel: 'SKILL',
        specialEmoji: '✨',
      );
  }
}

/// Returns the canonical playable court rectangle for [sport].
Rect sportsCourtBoundsFor(PlayerSportActivity sport) {
  switch (sport) {
    case PlayerSportActivity.sepakTakraw:
      return const Rect.fromLTWH(168, 192, 464, 244);
    case PlayerSportActivity.badminton:
      return const Rect.fromLTWH(168, 556, 464, 252);
    case PlayerSportActivity.tableTennis:
      return const Rect.fromLTWH(768, 160, 520, 292);
    case PlayerSportActivity.none:
      return const Rect.fromLTWH(168, 192, 464, 244);
  }
}

/// Returns the net center X-coordinate for [sport].
double sportsCourtNetXFor(PlayerSportActivity sport) {
  return sportsCourtBoundsFor(sport).center.dx;
}

/// Returns the allowed movement bounds for [team] (`0` = Left, `1` = Right) inside [sport].
/// Strictly prevents any player from crossing the net or overlapping the opposite side!
Rect sportsTeamHalfBounds(PlayerSportActivity sport, int team) {
  final court = sportsCourtBoundsFor(sport);
  final netX = court.center.dx;
  if (sport == PlayerSportActivity.tableTennis) {
    // Players move behind the left or right end of the enlarged HD tournament ping-pong table (`916..1140, 224..384`)
    return team == 0
        ? const Rect.fromLTWH(792, 198, 108, 212)
        : const Rect.fromLTWH(1156, 198, 108, 212);
  }
  const padX = 24.0;
  const padY = 26.0;
  const netMargin = 26.0;
  if (team == 0) {
    return Rect.fromLTRB(
      court.left + padX,
      court.top + padY,
      netX - netMargin,
      court.bottom - padY,
    );
  } else {
    return Rect.fromLTRB(
      netX + netMargin,
      court.top + padY,
      court.right - padX,
      court.bottom - padY,
    );
  }
}

/// Computes non-overlapping starting formation positions for `1v1`, `2v2`, or `3v3`!
Offset sportsSlotHomePosition({
  required SportsMatchMode mode,
  required int team,
  required int slotIndex,
}) {
  final half = sportsTeamHalfBounds(mode.sport, team);
  final isLeft = team == 0;

  if (mode == SportsMatchMode.tableTennis1v1) {
    return Offset(
      isLeft ? 852.0 : 1204.0,
      304.0,
    );
  }
  if (mode == SportsMatchMode.badminton1v1) {
    return Offset(
      isLeft ? half.left + half.width * 0.48 : half.right - half.width * 0.48,
      half.center.dy,
    );
  }
  if (mode == SportsMatchMode.badminton2v2) {
    // Authentic Badminton Doubles: Slot 0 = Front-Net, Slot 1 = Back-Court Smasher (zero overlap!)
    if (slotIndex == 0) {
      return Offset(
        isLeft ? half.right - 34.0 : half.left + 34.0,
        half.top + half.height * 0.34,
      );
    } else {
      return Offset(
        isLeft ? half.left + 44.0 : half.right - 44.0,
        half.top + half.height * 0.70,
      );
    }
  }
  // Sepak Takraw 3v3 Regu Formation:
  // Slot 0 = Tekong (Server/Back Center), Slot 1 = Feeder (Front-Top), Slot 2 = Striker (Front-Bottom)
  if (slotIndex == 0) {
    return Offset(
      isLeft ? half.left + 38.0 : half.right - 38.0,
      half.center.dy,
    );
  } else if (slotIndex == 1) {
    return Offset(
      isLeft ? half.right - 36.0 : half.left + 36.0,
      half.top + half.height * 0.28,
    );
  } else {
    return Offset(
      isLeft ? half.right - 36.0 : half.left + 36.0,
      half.bottom - half.height * 0.28,
    );
  }
}

String sportsRoleLabelFor(SportsMatchMode mode, int slotIndex) {
  if (mode == SportsMatchMode.sepakTakraw3v3) {
    if (slotIndex == 0) return 'Tekong';
    if (slotIndex == 1) return 'Feeder';
    return 'Striker';
  }
  if (mode == SportsMatchMode.badminton2v2) {
    return slotIndex == 0 ? 'Net' : 'Back';
  }
  return 'Singles';
}

/// One player (real student OR Campus Bot) occupying a non-overlapping slot on a court.
class SportsPlayerSlot {
  final String slotKey;
  final int team; // 0 = Team A (Left), 1 = Team B (Right)
  final int slotIndex;
  final String roleLabel;
  String userId;
  String nickname;
  bool isBot;
  LobbyAvatarLook look;
  String gearId; // Equipped PixelFX Sports Racket / Paddle / Sipa Boots!
  Offset pos;
  final Offset homePos;
  AvatarFacing facing;
  bool isWalking;
  double swingTimer; // 1.0 -> 0.0 during racket/paddle/kick animation
  bool swingIsPower;
  SportsSkillType swingSkill;
  double swingBufferTimer; // 0.14s Unity input buffer for forgiving casual timing!
  bool swingBufferIsPower;
  SportsSkillType swingBufferSkill;
  Offset swingBufferAim;
  double swingCooldown; // Prevents mid-air spam
  double powerCooldown; // Short tactical cooldown on Power Smash/Spike/Topspin
  double specialCooldown; // Cooldown on Sport-Unique Special Skill
  double dashCooldown; // Cooldown on Quick-Step Dash
  double dashTimer; // Active 0.16s quick-step slide timer
  Offset dashVel;
  double skillCharge; // 0.0..1.0 rally momentum gauge
  double jumpZ; // vertical elevation during jump smash / bicycle kick
  double jumpVz;
  double squashY; // 1.0 neutral, <1 anticipate, >1 jump stretch

  SportsPlayerSlot({
    required this.slotKey,
    required this.team,
    required this.slotIndex,
    required this.roleLabel,
    required this.userId,
    required this.nickname,
    required this.isBot,
    required this.look,
    this.gearId = '',
    required this.pos,
    required this.homePos,
    required this.facing,
    this.isWalking = false,
    this.swingTimer = 0.0,
    this.swingIsPower = false,
    this.swingSkill = SportsSkillType.normal,
    this.swingBufferTimer = 0.0,
    this.swingBufferIsPower = false,
    this.swingBufferSkill = SportsSkillType.normal,
    this.swingBufferAim = Offset.zero,
    this.swingCooldown = 0.0,
    this.powerCooldown = 0.0,
    this.specialCooldown = 0.0,
    this.dashCooldown = 0.0,
    this.dashTimer = 0.0,
    this.dashVel = Offset.zero,
    this.skillCharge = 0.45,
    this.jumpZ = 0.0,
    this.jumpVz = 0.0,
    this.squashY = 1.0,
  });

  bool get isOccupied => userId.isNotEmpty;

  Map<String, dynamic> toCompactJson() => <String, dynamic>{
        'k': slotKey,
        't': team,
        'i': slotIndex,
        'u': userId,
        'n': nickname,
        'b': isBot ? 1 : 0,
        'l': look.toLookString(),
        if (gearId.isNotEmpty) 'g': gearId,
        'x': pos.dx.round(),
        'y': pos.dy.round(),
        'w': isWalking ? 1 : 0,
        's': (swingTimer * 100).round(),
        'p': swingIsPower ? 1 : 0,
        'sk': swingSkill.code,
        'j': jumpZ.round(),
      };
}

/// Incoming or outgoing P2P Sports Complex match invite.
class SportsMatchInvite {
  final String inviteId;
  final String matchId;
  final SportsMatchMode mode;
  final String hostUserId;
  final String hostNickname;
  final String? targetUserId; // null => open Sports Complex invite
  final int createdAtMs;

  const SportsMatchInvite({
    required this.inviteId,
    required this.matchId,
    required this.mode,
    required this.hostUserId,
    required this.hostNickname,
    this.targetUserId,
    required this.createdAtMs,
  });

  bool isExpired(int nowMs) => nowMs - createdAtMs > 25000;
}

/// PixelFX archetype for sports impact, fire smash, jump ring, dust, dash, special skill, bounce, and celebration bursts.
enum SportsVfxKind {
  hit,
  powerHit,
  specialHit,
  dashTrail,
  jumpRing,
  setPass,
  tableBounce,
  jumpDust,
  landDust,
  pointScored,
  victoryBurst,
}

/// Deterministic seeded PixelFX burst (`patch-gg/pixelfx` style: 2px quantized grid,
/// hard palette ramp, 1-2 frame white hero flash, `ease.outQuart` shockwave,
/// seeded sparks/debris with Bayer 4×4 dither fade-out, and additive light pass).
class SportsImpactVfx {
  static int _nextSeed = 104729;

  final Offset pos;
  final Color color;
  final bool isPower;
  final String label;
  final SportsVfxKind kind;
  final List<Color>? customRamp;
  final int seed;
  final double dirX; // +1.0 rightward, -1.0 leftward, 0.0 radial
  double age = 0.0;
  final double maxAge;

  SportsImpactVfx({
    required this.pos,
    required this.color,
    this.isPower = false,
    this.label = '',
    SportsVfxKind? kind,
    this.customRamp,
    int? seed,
    this.dirX = 0.0,
    this.maxAge = 0.55,
  })  : kind = kind ?? (isPower ? SportsVfxKind.powerHit : SportsVfxKind.hit),
        seed = seed ?? (_nextSeed = (_nextSeed + 7919) & 0x7FFFFFFF);

  double get progress => (age / maxAge).clamp(0.0, 1.0);
  bool get isDone => age >= maxAge;
}

/// Full live state for a single court match (`Sepak Takraw 3v3`, `Badminton 1v1/2v2`, `Table Tennis 1v1`).
class SportsCourtMatchState {
  final String matchId;
  final SportsMatchMode mode;
  final String hostUserId;
  final String hostNickname;
  SportsConnectionMode connectionMode;
  SportsMatchPhase phase;
  int updatedAtMs;

  final List<SportsPlayerSlot> players;
  int scoreA;
  int scoreB;
  int servingTeam;
  int rallyCount;
  int teamTouches; // Used for 3v3 Sepak Takraw 3-touch volley!
  int lastTouchTeam;
  int? winnerTeam;

  // 2.5D Projectile Physics
  Offset ballPos;
  Offset ballVel;
  double ballZ;
  double ballVz;
  double ballCurveAy; // Lateral Magnus spin acceleration (Table Tennis Curve Spin!)
  Offset ballTargetPos;
  bool ballBouncedOnTable;
  bool ballIsPowerShot;
  bool ballIsSpecialShot;
  List<Color>? ballVfxRamp;
  final List<Offset> ballTrail = <Offset>[];
  final List<({Offset pos, double z})> ballTrail3d = <({Offset pos, double z})>[];

  // Unity + PixelFX Game-Feel juice state (local presentation)
  static const double kIntroDurationSec = 2.15;
  double hitStopTimer = 0.0;
  double screenShake = 0.0;
  double introTimer = 0.0;
  double countdownTimer = 2.0;
  double pointBannerTimer = 0.0;
  String pointBannerText = '';
  final List<SportsImpactVfx> vfxList = <SportsImpactVfx>[];

  SportsCourtMatchState({
    required this.matchId,
    required this.mode,
    required this.hostUserId,
    required this.hostNickname,
    this.connectionMode = SportsConnectionMode.localWifiLan,
    required this.phase,
    required this.updatedAtMs,
    required this.players,
    this.scoreA = 0,
    this.scoreB = 0,
    this.servingTeam = 0,
    this.rallyCount = 0,
    this.teamTouches = 0,
    this.lastTouchTeam = 0,
    this.winnerTeam,
    required this.ballPos,
    this.ballVel = Offset.zero,
    this.ballZ = 24.0,
    this.ballVz = 0.0,
    this.ballCurveAy = 0.0,
    required this.ballTargetPos,
    this.ballBouncedOnTable = false,
    this.ballIsPowerShot = false,
    this.ballIsSpecialShot = false,
    this.ballVfxRamp,
  });

  PlayerSportActivity get sport => mode.sport;
  Rect get courtBounds => sportsCourtBoundsFor(sport);

  int get humanPlayerCount =>
      players.where((p) => p.isOccupied && !p.isBot).length;

  int get openSlotCount => players.where((p) => !p.isOccupied).length;

  bool containsUser(String userId) {
    final clean = userId.trim();
    if (clean.isEmpty) return false;
    return players.any((p) => !p.isBot && p.userId == clean);
  }

  SportsPlayerSlot? slotForUser(String userId) {
    final clean = userId.trim();
    if (clean.isEmpty) return null;
    for (final p in players) {
      if (!p.isBot && p.userId == clean) return p;
    }
    return null;
  }

  String get rosterSummary {
    final names = players
        .where((p) => p.isOccupied && !p.isBot)
        .map((p) => p.nickname)
        .toList();
    if (names.isEmpty) return hostNickname;
    if (names.length <= 2) return names.join(' vs ');
    return '${names.take(2).join(', ')} +${names.length - 2}';
  }

  Map<String, dynamic> toNetworkJson() => <String, dynamic>{
        'matchId': matchId,
        'mode': mode.name,
        'hostId': hostUserId,
        'hostName': hostNickname,
        'cm': connectionMode.name,
        'phase': phase.name,
        'sA': scoreA,
        'sB': scoreB,
        'srv': servingTeam,
        'rl': rallyCount,
        'tt': teamTouches,
        'lt': lastTouchTeam,
        if (winnerTeam != null) 'win': winnerTeam,
        'bp': ballIsPowerShot ? 1 : 0,
        'bs': ballIsSpecialShot ? 1 : 0,
        'ca': ballCurveAy.round(),
        'bx': ballPos.dx.round(),
        'by': ballPos.dy.round(),
        'bvx': ballVel.dx.round(),
        'bvy': ballVel.dy.round(),
        'bz': ballZ.round(),
        'bvz': ballVz.round(),
        'tx': ballTargetPos.dx.round(),
        'ty': ballTargetPos.dy.round(),
        'pl': players.map((p) => p.toCompactJson()).toList(),
        'ts': updatedAtMs,
      };
}

/// Singleton P2P Casual Sports Match Coordinator & Physics Engine.
class LobbySportsMatchService extends ChangeNotifier {
  LobbySportsMatchService._() {
    LobbySportsLanService.instance.onLanPacketReceived =
        handleIncomingSportsPacket;
    LobbySportsLanService.instance.onHostConnectionLost = (_) {
      final active = localActiveMatch;
      if (active != null &&
          !isLocalHost &&
          active.connectionMode == SportsConnectionMode.localWifiLan) {
        leaveCurrentMatch();
      }
    };
  }
  static final LobbySportsMatchService instance = LobbySportsMatchService._();

  static const int _kStaleMatchExpiryMs = 15000;

  static const List<({String name, String preset})> _kBotPool = [
    (name: 'Bot Carlo', preset: 'Adam'),
    (name: 'Bot Mia', preset: 'Amelia'),
    (name: 'Bot Marco', preset: 'Alex'),
    (name: 'Bot Lia', preset: 'Lucy'),
    (name: 'Bot Jude', preset: 'Bob'),
    (name: 'Bot Nina', preset: 'Amelia'),
  ];

  final Map<PlayerSportActivity, SportsCourtMatchState> _courtMatches =
      <PlayerSportActivity, SportsCourtMatchState>{};
  final List<SportsMatchInvite> _pendingInvites = <SportsMatchInvite>[];

  String _localUserId = '';
  String _localNickname = 'Student';
  LobbyAvatarLook _localLook = const LobbyAvatarLook();
  PlayerSportActivity? _localMatchSport;
  SportsConnectionMode _preferredConnectionMode =
      SportsConnectionMode.localWifiLan;
  double _hostBroadcastAccum = 0.0;
  double _clientInputAccum = 0.0;
  bool _pendingClientSwing = false;
  SportsSkillType _pendingClientSkill = SportsSkillType.normal;
  Offset _pendingClientAim = Offset.zero;

  /// Hook wired by `LobbyPresenceService` to broadcast compact Online MQTT sports packets.
  void Function(Map<String, dynamic> payload)? onBroadcastSportsPacket;

  /// Hook wired by `LobbyPresenceService` to subscribe/unsubscribe the dedicated Sports MQTT topic.
  VoidCallback? onMatchMembershipChanged;

  /// Optional callback when a match finishes (casual celebration only — strictly 0 XP!).
  void Function(SportsCourtMatchState finishedMatch, bool localWon)?
      onLocalMatchFinished;

  SportsConnectionMode get preferredConnectionMode => _preferredConnectionMode;

  void setPreferredConnectionMode(SportsConnectionMode mode) {
    if (_preferredConnectionMode == mode) return;
    _preferredConnectionMode = mode;
    notifyListeners();
  }

  String _localGearIdForSport(PlayerSportActivity sport) {
    return LobbyDataService.instance.progress.sportsGear.gearIdForSport(sport);
  }

  void _sendSportsPacket(
    Map<String, dynamic> payload, {
    SportsConnectionMode? connectionMode,
  }) {
    final mode = connectionMode ??
        localActiveMatch?.connectionMode ??
        _preferredConnectionMode;
    if (mode == SportsConnectionMode.localWifiLan) {
      LobbySportsLanService.instance.sendLanPacket(payload);
    } else {
      onBroadcastSportsPacket?.call(payload);
    }
  }

  Map<PlayerSportActivity, SportsCourtMatchState> get activeMatches =>
      Map<PlayerSportActivity, SportsCourtMatchState>.unmodifiable(
        _courtMatches,
      );

  List<SportsMatchInvite> get pendingInvites {
    final now = DateTime.now().millisecondsSinceEpoch;
    _pendingInvites.removeWhere((i) => i.isExpired(now));
    return List<SportsMatchInvite>.unmodifiable(_pendingInvites);
  }

  SportsCourtMatchState? matchForCourt(PlayerSportActivity sport) =>
      _courtMatches[sport];

  SportsCourtMatchState? get localActiveMatch =>
      _localMatchSport != null ? _courtMatches[_localMatchSport!] : null;

  bool get isLocalPlayerInMatch => localActiveMatch != null;

  SportsPlayerSlot? get localPlayerSlot =>
      localActiveMatch?.slotForUser(_localUserId);

  bool get isLocalHost =>
      localActiveMatch != null &&
      localActiveMatch!.hostUserId == _localUserId;

  /// True when ANY active match currently locks [sport] (prevents overlapping players!).
  bool isCourtOccupied(PlayerSportActivity sport) {
    final m = _courtMatches[sport];
    if (m == null) return false;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (m.hostUserId != _localUserId &&
        now - m.updatedAtMs > _kStaleMatchExpiryMs) {
      _courtMatches.remove(sport);
      return false;
    }
    return true;
  }

  /// True when another group is using [sport] and [userId] is NOT a participant.
  bool isCourtLockedForUser(PlayerSportActivity sport, String userId) {
    if (!isCourtOccupied(sport)) return false;
    final m = _courtMatches[sport]!;
    if (m.containsUser(userId)) return false;
    // Allow joining during open lobby ONLY if invited or open slot? No — user requirement #8:
    // "Prevent overlappings in the courts. When others are using the court, disable anyone else from playing."
    // Players join ONLY via explicit Invite Accept (or host lobby), never by walking onto an occupied court!
    return true;
  }

  /// Dynamic collision boxes for any court currently in use by OTHER players,
  /// preventing bystanders from walking onto or overlapping an active court!
  List<Rect> lockedCourtSolidsForUser(String userId) {
    final list = <Rect>[];
    for (final sport in const [
      PlayerSportActivity.sepakTakraw,
      PlayerSportActivity.badminton,
      PlayerSportActivity.tableTennis,
    ]) {
      if (isCourtLockedForUser(sport, userId)) {
        list.add(sportsCourtBoundsFor(sport).inflate(6.0));
      }
    }
    return list;
  }

  void configureLocalIdentity({
    required String userId,
    required String nickname,
    required LobbyAvatarLook look,
  }) {
    _localUserId = userId.trim();
    _localNickname = nickname.trim().isEmpty ? 'Student' : nickname.trim();
    _localLook = look;
  }

  /// Creates and hosts a new P2P casual match on [mode.sport] (`1v1`, `2v2`, or `3v3`).
  /// Supports both **Local Wi-Fi / Hotspot LAN** (direct zero-lag UDP host!) and
  /// **Online Multiplayer** (cloud MQTT!). Returns `null` if the court is already occupied.
  SportsCourtMatchState? hostMatch({
    required SportsMatchMode mode,
    required String hostUserId,
    required String hostNickname,
    required LobbyAvatarLook hostLook,
    SportsConnectionMode connectionMode = SportsConnectionMode.onlineCloud,
    bool startLanSocket = true,
  }) {
    configureLocalIdentity(
      userId: hostUserId,
      nickname: hostNickname,
      look: hostLook,
    );
    if (isCourtLockedForUser(mode.sport, _localUserId)) {
      return null;
    }
    if (_localMatchSport != null && _localMatchSport != mode.sport) {
      leaveCurrentMatch();
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final matchId = 'match_${mode.name}_${hostUserId}_$nowMs';
    final slots = _createInitialSlots(mode);
    final localGear = _localGearIdForSport(mode.sport);
    // Assign host to Team A Slot 0
    slots.first
      ..userId = _localUserId
      ..nickname = _localNickname
      ..isBot = false
      ..look = _localLook
      ..gearId = localGear;

    final court = sportsCourtBoundsFor(mode.sport);
    final match = SportsCourtMatchState(
      matchId: matchId,
      mode: mode,
      hostUserId: _localUserId,
      hostNickname: _localNickname,
      connectionMode: connectionMode,
      phase: SportsMatchPhase.lobby,
      updatedAtMs: nowMs,
      players: slots,
      ballPos: court.center,
      ballTargetPos: court.center,
    );

    _courtMatches[mode.sport] = match;
    _localMatchSport = mode.sport;
    _preferredConnectionMode = connectionMode;

    if (connectionMode == SportsConnectionMode.localWifiLan && startLanSocket) {
      LobbySportsLanService.instance.startLanHost(
        beaconBuilder: () => <String, dynamic>{
          'matchId': match.matchId,
          'mode': match.mode.name,
          'hostId': match.hostUserId,
          'hostName': match.hostNickname,
          'humans': match.humanPlayerCount,
          'maxPlayers': match.mode.maxPlayers,
        },
      );
    }

    _broadcastMatchState(match);
    onMatchMembershipChanged?.call();
    notifyListeners();
    return match;
  }

  /// Joins a discovered classmate hosting on the **same Wi-Fi or Mobile Hotspot** (zero lag!).
  Future<bool> joinLanHostBeacon(
    LanSportsHostBeacon beacon, {
    required String userId,
    required String nickname,
    required LobbyAvatarLook look,
  }) {
    return joinLanHostByIp(
      hostIp: beacon.hostIp,
      hostPort: beacon.hostPort,
      mode: SportsMatchMode.fromName(beacon.modeName),
      matchId: beacon.matchId,
      hostUserId: beacon.hostUserId,
      hostNickname: beacon.hostNickname,
      userId: userId,
      nickname: nickname,
      look: look,
    );
  }

  /// Connects directly by Local Wi-Fi / Hotspot IPv4 (fallback when school routers block UDP broadcast!).
  Future<bool> joinLanHostByIp({
    required String hostIp,
    int hostPort = LobbySportsLanService.kDefaultGamePort,
    required SportsMatchMode mode,
    String matchId = '',
    String hostUserId = 'lan_host',
    String hostNickname = 'Wi-Fi Host',
    required String userId,
    required String nickname,
    required LobbyAvatarLook look,
  }) async {
    configureLocalIdentity(userId: userId, nickname: nickname, look: look);
    if (_localMatchSport != null) {
      leaveCurrentMatch();
    }
    final localGear = _localGearIdForSport(mode.sport);
    final handshake = <String, dynamic>{
      'type': 'sport_invite_reply',
      'matchId': matchId,
      'mode': mode.name,
      'accepted': true,
      'userId': _localUserId,
      'nickname': _localNickname,
      'look': _localLook.toLookString(),
      'gearId': localGear,
      'ts': DateTime.now().millisecondsSinceEpoch,
    };
    final ok = await LobbySportsLanService.instance.connectToLanHost(
      hostIp: hostIp,
      hostPort: hostPort,
      joinHandshakePacket: handshake,
    );
    if (!ok) return false;

    final slots = _createInitialSlots(mode);
    slots.first
      ..userId = hostUserId
      ..nickname = hostNickname
      ..isBot = false;
    final court = sportsCourtBoundsFor(mode.sport);
    final provisional = SportsCourtMatchState(
      matchId: matchId.isNotEmpty
          ? matchId
          : 'lan_join_${DateTime.now().millisecondsSinceEpoch}',
      mode: mode,
      hostUserId: hostUserId,
      hostNickname: hostNickname,
      connectionMode: SportsConnectionMode.localWifiLan,
      phase: SportsMatchPhase.lobby,
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
      players: slots,
      ballPos: court.center,
      ballTargetPos: court.center,
    );
    _assignHumanToOpenSlot(
      provisional,
      userId: _localUserId,
      nickname: _localNickname,
      look: _localLook,
      gearId: localGear,
    );
    _courtMatches[mode.sport] = provisional;
    _localMatchSport = mode.sport;
    _preferredConnectionMode = SportsConnectionMode.localWifiLan;
    onMatchMembershipChanged?.call();
    notifyListeners();
    return true;
  }

  List<SportsPlayerSlot> _createInitialSlots(SportsMatchMode mode) {
    final slots = <SportsPlayerSlot>[];
    final starterGear = findSportsGearSpec(null, mode.sport).id;
    for (var team = 0; team < 2; team++) {
      for (var i = 0; i < mode.teamSize; i++) {
        final home = sportsSlotHomePosition(
          mode: mode,
          team: team,
          slotIndex: i,
        );
        slots.add(
          SportsPlayerSlot(
            slotKey: '${team == 0 ? 'A' : 'B'}$i',
            team: team,
            slotIndex: i,
            roleLabel: sportsRoleLabelFor(mode, i),
            userId: '',
            nickname: 'Open Slot',
            isBot: false,
            look: const LobbyAvatarLook(isPreset: true, presetName: 'Alex'),
            gearId: starterGear,
            pos: home,
            homePos: home,
            facing: team == 0 ? AvatarFacing.right : AvatarFacing.left,
          ),
        );
      }
    }
    return slots;
  }

  /// Sends a live P2P Sports Complex invite to a specific classmate (`targetUserId`)
  /// OR an open Sports Complex room invite (`targetUserId == null`).
  void sendInvite({String? targetUserId}) {
    final match = localActiveMatch;
    if (match == null || match.hostUserId != _localUserId) return;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    _sendSportsPacket(
      <String, dynamic>{
        'type': 'sport_invite',
        'inviteId': 'inv_${match.matchId}_${targetUserId ?? 'all'}_$nowMs',
        'matchId': match.matchId,
        'mode': match.mode.name,
        'hostId': _localUserId,
        'hostName': _localNickname,
        if (targetUserId != null && targetUserId.isNotEmpty)
          'targetId': targetUserId,
        'ts': nowMs,
      },
      connectionMode: match.connectionMode,
    );
  }

  /// Accepts an incoming Online Sports Complex match invite and joins an open slot!
  bool acceptInvite(
    SportsMatchInvite invite, {
    required String userId,
    required String nickname,
    required LobbyAvatarLook look,
  }) {
    configureLocalIdentity(userId: userId, nickname: nickname, look: look);
    _pendingInvites.removeWhere((i) => i.inviteId == invite.inviteId);

    if (_localMatchSport != null) {
      leaveCurrentMatch();
    }

    // Ensure local court match state exists (either already received from host or provisional)
    var match = _courtMatches[invite.mode.sport];
    if (match == null || match.matchId != invite.matchId) {
      final slots = _createInitialSlots(invite.mode);
      slots.first
        ..userId = invite.hostUserId
        ..nickname = invite.hostNickname
        ..isBot = false;
      final court = sportsCourtBoundsFor(invite.mode.sport);
      match = SportsCourtMatchState(
        matchId: invite.matchId,
        mode: invite.mode,
        hostUserId: invite.hostUserId,
        hostNickname: invite.hostNickname,
        connectionMode: SportsConnectionMode.onlineCloud,
        phase: SportsMatchPhase.lobby,
        updatedAtMs: DateTime.now().millisecondsSinceEpoch,
        players: slots,
        ballPos: court.center,
        ballTargetPos: court.center,
      );
      _courtMatches[invite.mode.sport] = match;
    }

    final localGear = _localGearIdForSport(invite.mode.sport);
    final joined = _assignHumanToOpenSlot(
      match,
      userId: _localUserId,
      nickname: _localNickname,
      look: _localLook,
      gearId: localGear,
    );
    if (!joined) {
      notifyListeners();
      return false;
    }

    _localMatchSport = invite.mode.sport;
    _sendSportsPacket(
      <String, dynamic>{
        'type': 'sport_invite_reply',
        'matchId': invite.matchId,
        'mode': invite.mode.name,
        'accepted': true,
        'userId': _localUserId,
        'nickname': _localNickname,
        'look': _localLook.toLookString(),
        'gearId': localGear,
        'ts': DateTime.now().millisecondsSinceEpoch,
      },
      connectionMode: match.connectionMode,
    );
    notifyListeners();
    return true;
  }

  void declineInvite(String inviteId) {
    _pendingInvites.removeWhere((i) => i.inviteId == inviteId);
    notifyListeners();
  }

  bool _assignHumanToOpenSlot(
    SportsCourtMatchState match, {
    required String userId,
    required String nickname,
    required LobbyAvatarLook look,
    String? gearId,
  }) {
    if (match.containsUser(userId)) return true;
    // Balance teams: prefer Team B first (opponent!), then alternate open slots
    final teamACount =
        match.players.where((p) => p.team == 0 && p.isOccupied && !p.isBot).length;
    final teamBCount =
        match.players.where((p) => p.team == 1 && p.isOccupied && !p.isBot).length;
    final preferredTeam = teamBCount <= teamACount ? 1 : 0;

    SportsPlayerSlot? target;
    for (final p in match.players) {
      if (p.team == preferredTeam && (!p.isOccupied || p.isBot)) {
        target = p;
        break;
      }
    }
    target ??= match.players.cast<SportsPlayerSlot?>().firstWhere(
          (p) => p != null && (!p.isOccupied || p.isBot),
          orElse: () => null,
        );
    if (target == null) return false;

    target
      ..userId = userId
      ..nickname = nickname
      ..isBot = false
      ..look = look
      ..gearId = (gearId != null && gearId.isNotEmpty)
          ? gearId
          : findSportsGearSpec(null, match.sport).id
      ..pos = target.homePos
      ..facing = target.team == 0 ? AvatarFacing.right : AvatarFacing.left;
    return true;
  }

  /// Starts the hosted match! Automatically fills any unfilled slots with Campus Bots
  /// and launches the animated VS Enemy Intro showcase (`SportsMatchPhase.intro`)!
  void startHostedMatch({
    bool fillEmptyWithBots = true,
    bool showEnemyIntro = true,
  }) {
    final match = localActiveMatch;
    if (match == null || match.hostUserId != _localUserId) return;

    if (fillEmptyWithBots) {
      var botIdx = 0;
      for (final slot in match.players) {
        if (!slot.isOccupied) {
          final bot = _kBotPool[botIdx % _kBotPool.length];
          botIdx++;
          slot
            ..userId = 'bot_${match.matchId}_${slot.slotKey}'
            ..nickname = bot.name
            ..isBot = true
            ..look = LobbyAvatarLook(isPreset: true, presetName: bot.preset)
            ..pos = slot.homePos
            ..facing = slot.team == 0 ? AvatarFacing.right : AvatarFacing.left;
        }
      }
    }

    match.scoreA = 0;
    match.scoreB = 0;
    match.winnerTeam = null;
    match.servingTeam = 0;
    match.rallyCount = 0;
    if (showEnemyIntro) {
      match.phase = SportsMatchPhase.intro;
      match.introTimer = SportsCourtMatchState.kIntroDurationSec;
      match.countdownTimer = 0.65;
      match.pointBannerText = 'CHALLENGERS APPROACH!';
      match.pointBannerTimer = SportsCourtMatchState.kIntroDurationSec;
    } else {
      match.phase = SportsMatchPhase.countdown;
      match.introTimer = 0.0;
      match.countdownTimer = 1.2;
      match.pointBannerText = 'GET READY!';
      match.pointBannerTimer = 1.2;
    }
    _resetPositionsForServe(match);
    match.updatedAtMs = DateTime.now().millisecondsSinceEpoch;
    LobbyAudioService.instance.playSportsWhistle();
    _broadcastMatchState(match);
    notifyListeners();
  }

  /// Skips the Enemy VS Intro animation immediately into the serve countdown!
  void skipIntro() {
    final match = localActiveMatch;
    if (match == null || match.phase != SportsMatchPhase.intro) return;
    match.introTimer = 0.0;
    if (match.hostUserId == _localUserId) {
      match.phase = SportsMatchPhase.countdown;
      match.countdownTimer = 0.45;
      match.pointBannerText = 'GET READY!';
      match.pointBannerTimer = 0.45;
      _broadcastMatchState(match);
    }
    notifyListeners();
  }

  /// Rematch immediately with the same players on the same court.
  void restartRematch() {
    final match = localActiveMatch;
    if (match == null || match.hostUserId != _localUserId) return;
    startHostedMatch(fillEmptyWithBots: true);
  }

  /// Leaves the active match cleanly, stops any LAN socket, and releases the court lock if host.
  void leaveCurrentMatch() {
    final sport = _localMatchSport;
    if (sport == null) return;
    final match = _courtMatches[sport];
    _localMatchSport = null;

    if (match != null) {
      if (match.hostUserId == _localUserId) {
        _courtMatches.remove(sport);
        _sendSportsPacket(
          <String, dynamic>{
            'type': 'sport_match_end',
            'matchId': match.matchId,
            'sport': sport.name,
            'ts': DateTime.now().millisecondsSinceEpoch,
          },
          connectionMode: match.connectionMode,
        );
      } else {
        _sendSportsPacket(
          <String, dynamic>{
            'type': 'sport_leave',
            'matchId': match.matchId,
            'sport': sport.name,
            'userId': _localUserId,
            'ts': DateTime.now().millisecondsSinceEpoch,
          },
          connectionMode: match.connectionMode,
        );
      }
      if (match.connectionMode == SportsConnectionMode.localWifiLan) {
        LobbySportsLanService.instance.stopLanSession();
      }
    }
    onMatchMembershipChanged?.call();
    notifyListeners();
  }

  /// Convenience wrapper preserving legacy `isPower` API while routing through Unity Skill system!
  void triggerLocalSwing({required bool isPower, Offset aimInput = Offset.zero}) {
    triggerLocalSkill(
      skill: isPower ? SportsSkillType.power : SportsSkillType.normal,
      aimInput: aimInput,
    );
  }

  /// Unity + PixelFX Tactical Skill Trigger:
  /// - `normal`: Crisp aimed Clear / Drive / Sipa-or-Set (builds skill charge, trims cooldowns!)
  /// - `power`: Jump Smash / Roll Spike / Topspin Blast (`1.5s` cooldown + high punch!)
  /// - `special`: Sport-unique signature skill (`2.8s` cooldown):
  ///   - Badminton: **NET DROP** (deceptive short drop tight over the net!)
  ///   - Table Tennis: **CURVE SPIN** (low fast Magnus curve shot!)
  ///   - Sepak Takraw: **DIVE SAVE** (acrobatic lunge + extended 122px rescue reach + high save lob!)
  void triggerLocalSkill({
    required SportsSkillType skill,
    Offset aimInput = Offset.zero,
  }) {
    final match = localActiveMatch;
    final slot = localPlayerSlot;
    if (match == null || slot == null) return;
    if (match.phase != SportsMatchPhase.playing) return;
    if (slot.swingCooldown > 0.0) return;
    if (skill == SportsSkillType.power && slot.powerCooldown > 0.0) return;
    if (skill == SportsSkillType.special && slot.specialCooldown > 0.0) return;

    final gear = findSportsGearSpec(slot.gearId, match.sport);
    final isPower = skill == SportsSkillType.power;
    final isSpecial = skill == SportsSkillType.special;

    slot.swingTimer = 1.0;
    slot.swingSkill = skill;
    slot.swingIsPower = isPower || isSpecial;
    slot.swingCooldown = 0.20;
    slot.swingBufferTimer = 0.15;
    slot.swingBufferIsPower = isPower || isSpecial;
    slot.swingBufferSkill = skill;
    slot.swingBufferAim = aimInput;

    if (isPower) {
      slot.powerCooldown = 1.5;
    } else if (isSpecial) {
      slot.specialCooldown = 2.8;
    }

    // Sepak Takraw DIVE SAVE immediately lunges toward the ball on activation!
    if (isSpecial && match.sport == PlayerSportActivity.sepakTakraw) {
      final toBall = match.ballPos - slot.pos;
      final dir = toBall.distance > 2.0
          ? toBall / toBall.distance
          : Offset(slot.team == 0 ? 1.0 : -1.0, 0.0);
      slot.dashTimer = 0.18;
      slot.dashVel = dir * 340.0;
      slot.squashY = 0.80;
      match.vfxList.add(
        SportsImpactVfx(
          pos: Offset(slot.pos.dx, slot.pos.dy + 2),
          color: gear.secondaryColor,
          customRamp: gear.vfxRamp,
          kind: SportsVfxKind.dashTrail,
          maxAge: 0.34,
        ),
      );
    } else if (isPower && slot.jumpZ <= 2.0) {
      // High-flying Jump Smash / Roll Spike takeoff with PixelFX Jump Ring + Wind Streaks + Dust!
      slot.jumpVz = match.sport == PlayerSportActivity.sepakTakraw
          ? 210.0
          : (match.sport == PlayerSportActivity.badminton ? 175.0 : 125.0);
      slot.squashY = 1.20;
      match.vfxList.add(
        SportsImpactVfx(
          pos: Offset(slot.pos.dx, slot.pos.dy + 2),
          color: const Color(0xFFF97316),
          isPower: true,
          kind: SportsVfxKind.jumpRing,
          maxAge: 0.42,
        ),
      );
      match.vfxList.add(
        SportsImpactVfx(
          pos: Offset(slot.pos.dx, slot.pos.dy + 2),
          color: const Color(0xFFE2E8F0),
          kind: SportsVfxKind.jumpDust,
          maxAge: 0.36,
        ),
      );
    } else if (isSpecial) {
      if (slot.jumpZ <= 2.0) {
        slot.jumpVz = 105.0;
      }
      slot.squashY = 1.14;
      match.vfxList.add(
        SportsImpactVfx(
          pos: Offset(slot.pos.dx, slot.pos.dy + 2),
          color: gear.secondaryColor,
          customRamp: gear.vfxRamp,
          kind: SportsVfxKind.jumpRing,
          maxAge: 0.36,
        ),
      );
    } else {
      // Crisp athletic hop on normal swings for energetic court feel!
      if (slot.jumpZ <= 2.0) {
        slot.jumpVz = 68.0;
        match.vfxList.add(
          SportsImpactVfx(
            pos: Offset(slot.pos.dx, slot.pos.dy + 2),
            color: const Color(0xFFE2E8F0),
            kind: SportsVfxKind.jumpDust,
            maxAge: 0.26,
          ),
        );
      }
      slot.squashY = 0.90;
    }

    if (match.hostUserId == _localUserId) {
      if (_attemptPlayerHit(
        match,
        slot,
        skill: skill,
        aimInput: aimInput,
      )) {
        slot.swingBufferTimer = 0.0;
      }
    } else {
      _pendingClientSwing = true;
      _pendingClientSkill = skill;
      _pendingClientAim = aimInput;
      _sendClientInput(match, slot, forceImmediate: true);
    }
    notifyListeners();
  }

  /// Unity Quick-Step Dash (`1.35s` cooldown) — crisp burst movement toward [dashDir]
  /// (or automatically toward the ball landing point if standing still!) with PixelFX trail!
  void triggerLocalDash(Offset dashDir) {
    final match = localActiveMatch;
    final slot = localPlayerSlot;
    if (match == null || slot == null) return;
    if (match.phase != SportsMatchPhase.playing &&
        match.phase != SportsMatchPhase.countdown) {
      return;
    }
    if (slot.dashCooldown > 0.0 || slot.dashTimer > 0.0) return;

    Offset dir = dashDir;
    if (dir.distanceSquared < 0.04) {
      final toTarget = match.ballTargetPos - slot.pos;
      if (toTarget.distance > 4.0) {
        dir = toTarget / toTarget.distance;
      } else {
        dir = Offset(slot.team == 0 ? 1.0 : -1.0, 0.0);
      }
    } else {
      dir = dir / dir.distance;
    }

    final gear = findSportsGearSpec(slot.gearId, match.sport);
    slot.dashCooldown = 1.35;
    slot.dashTimer = 0.16;
    slot.dashVel = dir * 420.0;
    slot.squashY = 0.85;
    match.vfxList.add(
      SportsImpactVfx(
        pos: Offset(slot.pos.dx, slot.pos.dy + 2),
        color: gear.secondaryColor,
        customRamp: gear.vfxRamp,
        kind: SportsVfxKind.dashTrail,
        dirX: dir.dx,
        maxAge: 0.34,
      ),
    );
    LobbyAudioService.instance.playWaveEmote();
    notifyListeners();
  }

  /// Advances 60 FPS match simulation, bot AI, projectile physics, hit-stop, VFX, & LAN/Online sync.
  bool tick(
    double dt, {
    required Offset localMoveInput,
  }) {
    if (_courtMatches.isEmpty) return false;
    final clampedDt = dt.clamp(0.001, 0.05);
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    var anyChanged = false;

    // Expire stale remote matches so abandoned courts never stay locked!
    final expiredSports = <PlayerSportActivity>[];
    _courtMatches.forEach((sport, m) {
      if (m.hostUserId != _localUserId &&
          nowMs - m.updatedAtMs > _kStaleMatchExpiryMs) {
        expiredSports.add(sport);
      }
    });
    for (final s in expiredSports) {
      _courtMatches.remove(s);
      if (_localMatchSport == s) _localMatchSport = null;
      anyChanged = true;
    }

    for (final match in _courtMatches.values) {
      final isHost = match.hostUserId == _localUserId;
      final isLan = match.connectionMode == SportsConnectionMode.localWifiLan;
      final localSlot = match.slotForUser(_localUserId);

      // Decay screen shake even during impact freeze so camera shudder stays responsive
      if (match.screenShake > 0) {
        match.screenShake = math.max(0.0, match.screenShake - clampedDt * 24.0);
      }

      // PixelFX Act Rule: during hit-stop freeze, HOLD EVERYTHING STILL together
      // (characters, swing pose, jump arc, ball, and VFX) so contact frames read with maximum punch!
      if (match.hitStopTimer > 0) {
        match.hitStopTimer = math.max(0.0, match.hitStopTimer - clampedDt);
        anyChanged = true;
        continue;
      }

      for (final vfx in match.vfxList) {
        vfx.age += clampedDt;
      }
      match.vfxList.removeWhere((v) => v.isDone);

      // Update local player movement + Quick-Step Dash inside their strictly clamped court half!
      if (localSlot != null &&
          (match.phase == SportsMatchPhase.playing ||
              match.phase == SportsMatchPhase.countdown)) {
        if (localSlot.dashTimer > 0) {
          _moveSlotWithVelocity(match, localSlot, localSlot.dashVel, clampedDt);
        } else {
          _moveSlotInHalf(
            match,
            localSlot,
            localMoveInput,
            clampedDt,
          );
        }
      }

      // Animate swing timers, input buffers, skill cooldowns, dash bursts, jump & squash-and-stretch
      for (final p in match.players) {
        if (p.swingTimer > 0) {
          p.swingTimer = math.max(0.0, p.swingTimer - clampedDt * 3.4);
        }
        if (p.swingCooldown > 0) {
          p.swingCooldown = math.max(0.0, p.swingCooldown - clampedDt);
        }
        if (p.powerCooldown > 0) {
          p.powerCooldown = math.max(0.0, p.powerCooldown - clampedDt);
        }
        if (p.specialCooldown > 0) {
          p.specialCooldown = math.max(0.0, p.specialCooldown - clampedDt);
        }
        if (p.dashCooldown > 0) {
          p.dashCooldown = math.max(0.0, p.dashCooldown - clampedDt);
        }
        if (p.dashTimer > 0) {
          p.dashTimer = math.max(0.0, p.dashTimer - clampedDt);
          if (p != localSlot) {
            _moveSlotWithVelocity(match, p, p.dashVel, clampedDt);
          }
        }
        if (p.swingBufferTimer > 0) {
          p.swingBufferTimer = math.max(0.0, p.swingBufferTimer - clampedDt);
          if (isHost && match.phase == SportsMatchPhase.playing) {
            if (_attemptPlayerHit(
              match,
              p,
              skill: p.swingBufferSkill,
              aimInput: p.swingBufferAim,
            )) {
              p.swingBufferTimer = 0.0;
            }
          }
        }
        if (p.jumpZ > 0 || p.jumpVz != 0) {
          final wasAirborne = p.jumpZ > 4.0;
          p.jumpZ += p.jumpVz * clampedDt;
          p.jumpVz -= 640.0 * clampedDt;
          if (p.jumpZ <= 0) {
            p.jumpZ = 0;
            p.jumpVz = 0;
            p.squashY = 0.84; // Crisp landing squash juice!
            if (wasAirborne) {
              match.vfxList.add(
                SportsImpactVfx(
                  pos: Offset(p.pos.dx, p.pos.dy + 3),
                  color: const Color(0xFFCBD5E1),
                  kind: SportsVfxKind.landDust,
                  maxAge: 0.36,
                ),
              );
            }
          }
        }
        p.squashY =
            ui.lerpDouble(p.squashY, 1.0, (clampedDt * 12.0).clamp(0.0, 1.0))!;
      }

      if (isHost) {
        _tickHostSimulation(match, clampedDt, nowMs);
        _hostBroadcastAccum += clampedDt;
        // 30 Hz zero-lag LAN sync (`0.033s`) vs 12.5 Hz Online MQTT (`0.08s`)!
        final syncInterval = isLan ? 0.033 : 0.08;
        if (_hostBroadcastAccum >= syncInterval) {
          _hostBroadcastAccum = 0.0;
          _broadcastMatchState(match);
        }
      } else {
        // 60 FPS smooth client-side projectile physics extrapolation between host ticks!
        if (match.phase == SportsMatchPhase.playing && match.ballZ > 0.0) {
          final g = _gravityForSport(match.sport);
          final k = _dragForSport(match.sport);
          final dragFactor = math.exp(-k * clampedDt);
          match.ballVel = Offset(
            match.ballVel.dx * dragFactor,
            (match.ballVel.dy + match.ballCurveAy * clampedDt) * dragFactor,
          );
          match.ballPos = match.ballPos + match.ballVel * clampedDt;
          match.ballZ = math.max(0.0, match.ballZ + match.ballVz * clampedDt);
          match.ballVz -= g * clampedDt;
          _recordBallTrail(match);
        }
        if (match.introTimer > 0) {
          match.introTimer = math.max(0.0, match.introTimer - clampedDt);
        }
        if (match.pointBannerTimer > 0) {
          match.pointBannerTimer =
              math.max(0.0, match.pointBannerTimer - clampedDt);
        }
        if (localSlot != null) {
          _clientInputAccum += clampedDt;
          final inputInterval = isLan ? 0.033 : 0.075;
          if (_clientInputAccum >= inputInterval) {
            _clientInputAccum = 0.0;
            _sendClientInput(match, localSlot, forceImmediate: false);
          }
        }
      }
      anyChanged = true;
    }

    return anyChanged;
  }

  void _moveSlotWithVelocity(
    SportsCourtMatchState match,
    SportsPlayerSlot slot,
    Offset velocity,
    double dt,
  ) {
    final half = sportsTeamHalfBounds(match.sport, slot.team);
    var nx = (slot.pos.dx + velocity.dx * dt).clamp(half.left, half.right);
    var ny = (slot.pos.dy + velocity.dy * dt).clamp(half.top, half.bottom);
    for (final mate in match.players) {
      if (mate.slotKey == slot.slotKey ||
          mate.team != slot.team ||
          !mate.isOccupied) {
        continue;
      }
      final diff = Offset(nx, ny) - mate.pos;
      final dist = diff.distance;
      if (dist < 38.0 && dist > 0.001) {
        final push = (diff / dist) * (38.0 - dist);
        nx = (nx + push.dx).clamp(half.left, half.right);
        ny = (ny + push.dy).clamp(half.top, half.bottom);
      }
    }
    slot.pos = Offset(nx, ny);
    slot.isWalking = true;
    slot.facing = slot.team == 0 ? AvatarFacing.right : AvatarFacing.left;
  }

  void _moveSlotInHalf(
    SportsCourtMatchState match,
    SportsPlayerSlot slot,
    Offset dir,
    double dt,
  ) {
    final speed = match.sport == PlayerSportActivity.tableTennis ? 215.0 : 228.0;
    final half = sportsTeamHalfBounds(match.sport, slot.team);
    if (dir.distanceSquared > 0.01) {
      final norm = dir.distance > 1.0 ? dir / dir.distance : dir;
      var nx = (slot.pos.dx + norm.dx * speed * dt).clamp(half.left, half.right);
      var ny = (slot.pos.dy + norm.dy * speed * dt).clamp(half.top, half.bottom);

      // Enforce teammate personal space separation (>= 38px) so 2v2/3v3 players NEVER overlap!
      for (final mate in match.players) {
        if (mate.slotKey == slot.slotKey ||
            mate.team != slot.team ||
            !mate.isOccupied) {
          continue;
        }
        final diff = Offset(nx, ny) - mate.pos;
        final dist = diff.distance;
        if (dist < 38.0 && dist > 0.001) {
          final push = (diff / dist) * (38.0 - dist);
          nx = (nx + push.dx).clamp(half.left, half.right);
          ny = (ny + push.dy).clamp(half.top, half.bottom);
        }
      }

      slot.pos = Offset(nx, ny);
      slot.isWalking = true;
      slot.facing = slot.team == 0 ? AvatarFacing.right : AvatarFacing.left;
    } else {
      slot.isWalking = false;
      slot.facing = slot.team == 0 ? AvatarFacing.right : AvatarFacing.left;
    }
  }

  static double _gravityForSport(PlayerSportActivity sport) {
    if (sport == PlayerSportActivity.badminton) return 260.0;
    if (sport == PlayerSportActivity.tableTennis) return 440.0;
    return 330.0; // Sepak Takraw
  }

  static double _dragForSport(PlayerSportActivity sport) {
    if (sport == PlayerSportActivity.badminton) return 0.52;
    return 0.06;
  }

  /// Exact closed-form horizontal launch velocity solving `dx = v0 * (1 - e^(-k*T)) / k`
  /// so the projectile lands within `< 2px` of `ballTargetPos` at `t = T`!
  static Offset _exactLaunchVelocity({
    required Offset delta,
    required double totalFlightTime,
    required double dragK,
  }) {
    final t = totalFlightTime.clamp(0.15, 2.5);
    if (dragK < 0.001) {
      return delta / t;
    }
    final denom = (1.0 - math.exp(-dragK * t)) / dragK;
    return delta / math.max(0.05, denom);
  }

  /// Exact vertical launch velocity so `z(T) = z0 + vz*T - 0.5*g*T^2 = zEnd`!
  static double _exactLaunchVz({
    required double z0,
    required double zEnd,
    required double gravity,
    required double flightTime,
  }) {
    final t = flightTime.clamp(0.15, 2.5);
    return (zEnd - z0 + 0.5 * gravity * t * t) / t;
  }

  void _tickHostSimulation(
    SportsCourtMatchState match,
    double dt,
    int nowMs,
  ) {
    match.updatedAtMs = nowMs;

    if (match.phase == SportsMatchPhase.lobby ||
        match.phase == SportsMatchPhase.finished) {
      return;
    }

    if (match.pointBannerTimer > 0) {
      match.pointBannerTimer = math.max(0.0, match.pointBannerTimer - dt);
    }

    if (match.phase == SportsMatchPhase.intro) {
      match.introTimer -= dt;
      if (match.introTimer <= 0) {
        match.introTimer = 0.0;
        match.phase = SportsMatchPhase.countdown;
        match.countdownTimer = 0.65;
        match.pointBannerText = 'GET READY!';
        match.pointBannerTimer = 0.65;
        _broadcastMatchState(match);
        notifyListeners();
      }
      return;
    }

    if (match.phase == SportsMatchPhase.countdown) {
      match.countdownTimer -= dt;
      if (match.countdownTimer <= 0) {
        match.phase = SportsMatchPhase.playing;
        _launchServe(match);
        notifyListeners();
      }
      return;
    }

    if (match.phase == SportsMatchPhase.pointScored) {
      match.countdownTimer -= dt;
      if (match.countdownTimer <= 0) {
        if (match.scoreA >= match.mode.winScore ||
            match.scoreB >= match.mode.winScore) {
          match.phase = SportsMatchPhase.finished;
          match.winnerTeam = match.scoreA >= match.mode.winScore ? 0 : 1;
          match.pointBannerText =
              match.winnerTeam == 0 ? '🏆 TEAM A WINS!' : '🏆 TEAM B WINS!';
          match.pointBannerTimer = 5.0;
          match.vfxList.add(
            SportsImpactVfx(
              pos: match.courtBounds.center,
              color: match.winnerTeam == 0
                  ? const Color(0xFF38BDF8)
                  : const Color(0xFFFACC15),
              isPower: true,
              kind: SportsVfxKind.victoryBurst,
              maxAge: 1.85,
            ),
          );
          LobbyAudioService.instance.playSportsScore(isMatchWin: true);
          _broadcastMatchState(match);
          final localSlot = match.slotForUser(_localUserId);
          if (localSlot != null) {
            onLocalMatchFinished?.call(
              match,
              localSlot.team == match.winnerTeam,
            );
          }
          notifyListeners();
          return;
        }
        match.phase = SportsMatchPhase.playing;
        _resetPositionsForServe(match);
        _launchServe(match);
        notifyListeners();
      }
      return;
    }

    // ── ACTIVE PLAYING PHYSICS ──
    _tickBotAi(match, dt);

    // 2.5D Exact Exponential-Drag + Lateral Magnus Spin Projectile Integration!
    final gravity = _gravityForSport(match.sport);
    final airDrag = _dragForSport(match.sport);

    final dragFactor = math.exp(-airDrag * dt);
    match.ballVel = Offset(
      match.ballVel.dx * dragFactor,
      (match.ballVel.dy + match.ballCurveAy * dt) * dragFactor,
    );
    match.ballPos = match.ballPos + match.ballVel * dt;
    match.ballZ += match.ballVz * dt;
    match.ballVz -= gravity * dt;
    _recordBallTrail(match);

    // Enlarged HD Table Tennis exact mid-table crisp bounce (`916..1140, 224..384`)!
    if (match.sport == PlayerSportActivity.tableTennis &&
        !match.ballBouncedOnTable &&
        match.ballZ <= 14.0 &&
        match.ballVz < 0) {
      const tableRect = Rect.fromLTWH(916, 224, 224, 160);
      if (tableRect.inflate(8.0).contains(match.ballPos)) {
        match.ballBouncedOnTable = true;
        match.ballZ = 14.0;
        // Exact second-arc bounce height so ball reaches receiver paddle cleanly at ballTargetPos!
        final remDist = (match.ballTargetPos - match.ballPos).distance;
        final speed = math.max(95.0, match.ballVel.distance);
        final remTime = (remDist / speed).clamp(0.18, 0.45);
        match.ballVz = _exactLaunchVz(
          z0: 14.0,
          zEnd: 0.0,
          gravity: gravity,
          flightTime: remTime,
        );
        LobbyAudioService.instance.playPingPongHit(isPower: false);
        match.vfxList.add(
          SportsImpactVfx(
            pos: match.ballPos,
            color: const Color(0xFFFFFFFF),
            kind: SportsVfxKind.tableBounce,
            maxAge: 0.28,
          ),
        );
      }
    }

    // Check ground hit -> point scored!
    if (match.ballZ <= 0.0) {
      match.ballZ = 0.0;
      final netX = sportsCourtNetXFor(match.sport);
      final landedTeam = match.ballPos.dx < netX ? 0 : 1;
      final court = match.courtBounds;
      final inBounds = court.inflate(18.0).contains(match.ballPos);

      int scoringTeam;
      if (!inBounds) {
        // Out of bounds -> opponent of last hitter scores!
        scoringTeam = match.lastTouchTeam == 0 ? 1 : 0;
      } else {
        // Landed cleanly inside `landedTeam`'s court -> opposite team scores!
        scoringTeam = landedTeam == 0 ? 1 : 0;
      }

      if (scoringTeam == 0) {
        match.scoreA++;
      } else {
        match.scoreB++;
      }
      match.servingTeam = scoringTeam;
      match.rallyCount = 0;
      match.teamTouches = 0;
      match.phase = SportsMatchPhase.pointScored;
      match.countdownTimer = 1.45;
      match.pointBannerText =
          scoringTeam == 0 ? 'BLUE TEAM POINT!' : 'GOLD TEAM POINT!';
      match.pointBannerTimer = 1.45;
      match.vfxList.add(
        SportsImpactVfx(
          pos: match.ballPos,
          color: scoringTeam == 0
              ? const Color(0xFF38BDF8)
              : const Color(0xFFFACC15),
          isPower: true,
          kind: SportsVfxKind.pointScored,
          label: 'POINT!',
          maxAge: 0.78,
        ),
      );
      match.ballIsPowerShot = false;
      match.screenShake = math.max(match.screenShake, 3.8);
      LobbyAudioService.instance.playSportsScore(isMatchWin: false);
      _broadcastMatchState(match);
      notifyListeners();
    }
  }

  void _tickBotAi(SportsCourtMatchState match, double dt) {
    final netX = sportsCourtNetXFor(match.sport);
    final ballHeadingLeft = match.ballVel.dx < 0 || match.ballTargetPos.dx < netX;
    final activeSideTeam = ballHeadingLeft ? 0 : 1;

    // Pick ONLY the closest bot on the active team to chase the ball; others hold formation!
    SportsPlayerSlot? chaser;
    var bestDist = 999999.0;
    for (final p in match.players) {
      if (!p.isBot || p.team != activeSideTeam) continue;
      final d = (p.pos - match.ballTargetPos).distance;
      if (d < bestDist) {
        bestDist = d;
        chaser = p;
      }
    }

    for (final p in match.players) {
      if (!p.isBot) continue;
      final target = (p == chaser) ? match.ballTargetPos : p.homePos;
      final toTarget = target - p.pos;
      final dist = toTarget.distance;
      if (dist > 8.0) {
        // Casual fun bot speed (slightly slower against fast power smashes so students can score!)
        final speedRatio = match.ballVel.distance > 290.0 ? 0.62 : 0.74;
        _moveSlotInHalf(match, p, (toTarget / dist) * speedRatio, dt);
      } else {
        p.isWalking = false;
      }

      // Bot swings when ball arrives in strike window on their side!
      final ballOnMySide =
          (p.team == 0 && match.ballPos.dx < netX + 8) ||
              (p.team == 1 && match.ballPos.dx > netX - 8);
      if (p == chaser &&
          ballOnMySide &&
          match.ballZ < 54.0 &&
          (p.pos - match.ballPos).distance <= 56.0 &&
          p.swingCooldown <= 0.0) {
        final doPower = (match.rallyCount >= 2 && (match.rallyCount % 3 == 0));
        final botSkill = doPower ? SportsSkillType.power : SportsSkillType.normal;
        p.swingTimer = 1.0;
        p.swingIsPower = doPower;
        p.swingSkill = botSkill;
        p.swingCooldown = 0.28;
        if (doPower && p.jumpZ <= 2.0) {
          p.jumpVz = match.sport == PlayerSportActivity.sepakTakraw
              ? 195.0
              : (match.sport == PlayerSportActivity.badminton ? 160.0 : 118.0);
          match.vfxList.add(
            SportsImpactVfx(
              pos: Offset(p.pos.dx, p.pos.dy + 2),
              color: const Color(0xFFF97316),
              isPower: true,
              kind: SportsVfxKind.jumpRing,
              maxAge: 0.40,
            ),
          );
          match.vfxList.add(
            SportsImpactVfx(
              pos: Offset(p.pos.dx, p.pos.dy + 2),
              color: const Color(0xFFE2E8F0),
              kind: SportsVfxKind.jumpDust,
              maxAge: 0.34,
            ),
          );
        }
        _attemptPlayerHit(match, p, skill: botSkill);
      }
    }
  }

  bool _attemptPlayerHit(
    SportsCourtMatchState match,
    SportsPlayerSlot hitter, {
    SportsSkillType skill = SportsSkillType.normal,
    Offset aimInput = Offset.zero,
  }) {
    final isPower = skill == SportsSkillType.power;
    final isSpecial = skill == SportsSkillType.special;
    final netX = sportsCourtNetXFor(match.sport);
    // Cannot reach through the net to hit balls still deep in opponent's court!
    final onHitterSide = (hitter.team == 0 && match.ballPos.dx <= netX + 18.0) ||
        (hitter.team == 1 && match.ballPos.dx >= netX - 18.0);
    if (!onHitterSide) return false;

    final baseReach =
        match.sport == PlayerSportActivity.tableTennis ? 84.0 : 96.0;
    final reach = (isSpecial && match.sport == PlayerSportActivity.sepakTakraw)
        ? 124.0
        : (isSpecial ? baseReach + 12.0 : baseReach);
    final dist = (hitter.pos - match.ballPos).distance;
    if (dist > reach || match.ballZ > 82.0) return false;

    // Prevent double-hitting instantly on the same frame (allow Sepak Takraw teammate SET reception when teamTouches == 1)
    final movingAway = (hitter.team == 0 && match.ballVel.dx > 60) ||
        (hitter.team == 1 && match.ballVel.dx < -60);
    if (movingAway &&
        match.lastTouchTeam == hitter.team &&
        match.teamTouches == 0) {
      return false;
    }

    final rng = math.Random(
      DateTime.now().millisecondsSinceEpoch ^
          hitter.slotIndex ^
          match.rallyCount,
    );
    final gravity = _gravityForSport(match.sport);
    final dragK = _dragForSport(match.sport);
    final gear = findSportsGearSpec(hitter.gearId, match.sport);

    // Reward clean Normal shots by building rally momentum & trimming skill cooldowns slightly!
    if (skill == SportsSkillType.normal) {
      hitter.skillCharge = (hitter.skillCharge + 0.22).clamp(0.0, 1.0);
      hitter.powerCooldown = math.max(0.0, hitter.powerCooldown - 0.35);
      hitter.specialCooldown = math.max(0.0, hitter.specialCooldown - 0.40);
    } else {
      hitter.skillCharge = (hitter.skillCharge + 0.10).clamp(0.0, 1.0);
    }

    // Sepak Takraw 3v3 authentic Touch-1 Receive -> Pass/SET to Feeder or Striker!
    if (match.mode == SportsMatchMode.sepakTakraw3v3 &&
        skill == SportsSkillType.normal &&
        match.lastTouchTeam != hitter.team &&
        hitter.slotIndex == 0 &&
        match.teamTouches == 0) {
      final frontMates = match.players
          .where((p) =>
              p.team == hitter.team &&
              p.slotKey != hitter.slotKey &&
              p.isOccupied)
          .toList();
      if (frontMates.isNotEmpty) {
        final targetMate = frontMates[rng.nextInt(frontMates.length)];
        const passTime = 0.68;
        final z0 = math.max(18.0, match.ballZ);
        match.ballZ = z0;
        match.ballCurveAy = 0.0;
        match.ballVel = _exactLaunchVelocity(
          delta: targetMate.pos - match.ballPos,
          totalFlightTime: passTime,
          dragK: dragK,
        );
        match.ballVz = _exactLaunchVz(
          z0: z0,
          zEnd: 0.0,
          gravity: gravity,
          flightTime: passTime,
        );
        match.ballTargetPos = targetMate.pos;
        match.ballIsPowerShot = false;
        match.ballIsSpecialShot = false;
        match.ballVfxRamp = gear.vfxRamp;
        match.teamTouches = 1;
        match.lastTouchTeam = hitter.team;
        LobbyAudioService.instance.playSepakKick(isPower: false);
        match.vfxList.add(
          SportsImpactVfx(
            pos: Offset(match.ballPos.dx, match.ballPos.dy - z0 * 0.6),
            color: gear.secondaryColor,
            customRamp: gear.vfxRamp,
            kind: SportsVfxKind.setPass,
            dirX: hitter.team == 0 ? 1.0 : -1.0,
            label: 'SET!',
            maxAge: 0.48,
          ),
        );
        return true;
      }
    }

    // Exact closed-form ballistics + Directional Aiming from joystick/WASD!
    final oppTeam = hitter.team == 0 ? 1 : 0;
    final oppHalf = sportsTeamHalfBounds(match.sport, oppTeam);
    final z0 = math.max(18.0, match.ballZ);
    final hasAim = aimInput.distanceSquared > 0.08;
    // Aiming sideways (`aimInput.dy`) targets top/bottom corner; forward/back (`aimInput.dx`) adjusts depth!
    final lateralFrac = hasAim
        ? (0.5 + aimInput.dy.clamp(-1.0, 1.0) * 0.42).clamp(0.08, 0.92)
        : rng.nextDouble();
    final depthFrac = hasAim
        ? (0.5 +
                (hitter.team == 0 ? aimInput.dx : -aimInput.dx)
                        .clamp(-1.0, 1.0) *
                    0.35)
            .clamp(0.15, 0.88)
        : rng.nextDouble();

    double targetX;
    double targetY;
    double flightTime;
    double launchVz;
    double curveAy = 0.0;

    if (match.sport == PlayerSportActivity.tableTennis) {
      // Exact 2-arc ping-pong shot across the ENLARGED HD tournament table (`916..1140, 224..384`)
      targetX = oppTeam == 0
          ? ui.lerpDouble(828, 888, depthFrac)!
          : ui.lerpDouble(1168, 1228, depthFrac)!;
      targetY = ui.lerpDouble(238, 370, lateralFrac)!;
      final bouncePointX = oppTeam == 0 ? 972.0 : 1084.0;
      final fracToBounce = ((bouncePointX - match.ballPos.dx).abs() /
              math.max(20.0, (targetX - match.ballPos.dx).abs()))
          .clamp(0.45, 0.72);
      flightTime = isPower ? 0.54 : (isSpecial ? 0.64 : 0.76);
      final tToTable = flightTime * fracToBounce;
      final baseVel = _exactLaunchVelocity(
        delta: Offset(targetX, targetY) - match.ballPos,
        totalFlightTime: flightTime,
        dragK: dragK,
      );
      if (isSpecial) {
        // CURVE SPIN: live lateral Magnus bend compensating initial vy so it curves INTO targetY!
        final spinSign = (hasAim && aimInput.dy.abs() > 0.12)
            ? (aimInput.dy >= 0 ? 1.0 : -1.0)
            : (match.rallyCount.isEven ? 1.0 : -1.0);
        curveAy = spinSign * 260.0;
        match.ballVel = Offset(
          baseVel.dx,
          baseVel.dy - 0.5 * curveAy * flightTime,
        );
      } else {
        match.ballVel = baseVel;
      }
      launchVz = _exactLaunchVz(
        z0: z0,
        zEnd: 14.0,
        gravity: gravity,
        flightTime: tToTable,
      );
      match.ballBouncedOnTable = false;
      LobbyAudioService.instance.playPingPongHit(isPower: isPower || isSpecial);
    } else if (match.sport == PlayerSportActivity.badminton) {
      if (isSpecial) {
        // NET DROP: deceptive soft drop landing tight just past the net!
        targetX = oppTeam == 0
            ? ui.lerpDouble(oppHalf.right - 38, oppHalf.right - 12, rng.nextDouble())!
            : ui.lerpDouble(oppHalf.left + 12, oppHalf.left + 38, rng.nextDouble())!;
        targetY = ui.lerpDouble(oppHalf.top + 16, oppHalf.bottom - 16, lateralFrac)!;
        flightTime = 0.72;
      } else {
        targetX = ui.lerpDouble(
          oppHalf.left + 14,
          oppHalf.right - 14,
          oppTeam == 0 ? (1.0 - depthFrac) : depthFrac,
        )!;
        targetY = ui.lerpDouble(
          oppHalf.top + 12,
          oppHalf.bottom - 12,
          lateralFrac,
        )!;
        flightTime = isPower ? 0.58 : 1.02;
      }
      match.ballVel = _exactLaunchVelocity(
        delta: Offset(targetX, targetY) - match.ballPos,
        totalFlightTime: flightTime,
        dragK: dragK,
      );
      launchVz = _exactLaunchVz(
        z0: z0,
        zEnd: 0.0,
        gravity: gravity,
        flightTime: flightTime,
      );
      LobbyAudioService.instance.playBadmintonHit(isPower: isPower || isSpecial);
    } else {
      // Sepak Takraw 3v3
      targetX = ui.lerpDouble(
        oppHalf.left + 16,
        oppHalf.right - 16,
        oppTeam == 0 ? (1.0 - depthFrac) : depthFrac,
      )!;
      targetY = ui.lerpDouble(
        oppHalf.top + 14,
        oppHalf.bottom - 14,
        lateralFrac,
      )!;
      // DIVE SAVE launches a high forgiving defensive rescue lob (`1.24s`), ROLL SPIKE slams fast (`0.62s`)!
      flightTime = isPower ? 0.62 : (isSpecial ? 1.24 : 1.04);
      match.ballVel = _exactLaunchVelocity(
        delta: Offset(targetX, targetY) - match.ballPos,
        totalFlightTime: flightTime,
        dragK: dragK,
      );
      launchVz = _exactLaunchVz(
        z0: z0,
        zEnd: 0.0,
        gravity: gravity,
        flightTime: flightTime,
      );
      LobbyAudioService.instance.playSepakKick(isPower: isPower || isSpecial);
    }

    match.ballZ = z0;
    match.ballVz = launchVz;
    match.ballCurveAy = curveAy;
    match.ballTargetPos = Offset(targetX, targetY);
    match.ballIsPowerShot = isPower;
    match.ballIsSpecialShot = isSpecial;
    match.ballVfxRamp = gear.vfxRamp;
    match.lastTouchTeam = hitter.team;
    match.teamTouches = 0;
    match.rallyCount++;

    // Unity + PixelFX Game-Feel Juice on impact (unified hit-stop freeze + gear-colored sparks)!
    if (isPower) {
      match.hitStopTimer = 0.056; // Punchy 56ms PixelFX Act contact freeze!
      match.screenShake = 6.2;
    } else if (isSpecial) {
      match.hitStopTimer = 0.044;
      match.screenShake = 4.2;
    } else {
      match.hitStopTimer = 0.020; // Subtle 20ms crisp contact snap!
    }

    final callout = isSpecial
        ? (match.sport == PlayerSportActivity.sepakTakraw
            ? '🛡️ DIVE SAVE!'
            : (match.sport == PlayerSportActivity.badminton
                ? '🍃 NET DROP!'
                : '🌀 CURVE SPIN!'))
        : (isPower
            ? (match.sport == PlayerSportActivity.sepakTakraw
                ? '🔥 ROLL SPIKE!'
                : (match.sport == PlayerSportActivity.badminton
                    ? '🔥 FIRE SMASH!'
                    : '🔥 FIRE TOPSPIN!'))
            : (match.rallyCount >= 5 ? 'RALLY x${match.rallyCount}!' : ''));

    // Smash / Power shots ignite a blazing crimson-orange-gold fire detonation!
    const fireContactRamp = <Color>[
      Color(0xFF991B1B),
      Color(0xFFEF4444),
      Color(0xFFF97316),
      Color(0xFFFEF08A),
    ];

    match.vfxList.add(
      SportsImpactVfx(
        pos: Offset(match.ballPos.dx, match.ballPos.dy - match.ballZ * 0.6),
        color: isPower
            ? const Color(0xFFF97316)
            : (isSpecial ? const Color(0xFF34D399) : gear.vfxRamp[2]),
        isPower: isPower || isSpecial,
        kind: isSpecial
            ? SportsVfxKind.specialHit
            : (isPower ? SportsVfxKind.powerHit : SportsVfxKind.hit),
        customRamp: isPower ? fireContactRamp : gear.vfxRamp,
        dirX: hitter.team == 0 ? 1.0 : -1.0,
        label: callout,
        maxAge: isPower ? 0.64 : (isSpecial ? 0.58 : 0.34),
      ),
    );
    return true;
  }

  void _resetPositionsForServe(SportsCourtMatchState match) {
    for (final p in match.players) {
      p.pos = p.homePos;
      p.facing = p.team == 0 ? AvatarFacing.right : AvatarFacing.left;
      p.isWalking = false;
      p.jumpZ = 0;
      p.jumpVz = 0;
      p.dashTimer = 0;
    }
    final server = match.players.firstWhere(
      (p) => p.team == match.servingTeam,
      orElse: () => match.players.first,
    );
    match.ballPos = server.pos + Offset(server.team == 0 ? 18 : -18, 0);
    match.ballVel = Offset.zero;
    match.ballZ = 24.0;
    match.ballVz = 0.0;
    match.ballCurveAy = 0.0;
    match.ballTrail.clear();
    match.ballTrail3d.clear();
    match.ballTargetPos = match.ballPos;
    match.ballIsPowerShot = false;
    match.ballIsSpecialShot = false;
  }

  void _launchServe(SportsCourtMatchState match) {
    final server = match.players.firstWhere(
      (p) => p.team == match.servingTeam,
      orElse: () => match.players.first,
    );
    server.swingTimer = 1.0;
    server.swingIsPower = false;
    server.swingSkill = SportsSkillType.normal;
    match.lastTouchTeam = server.team;
    match.teamTouches = 2; // Ensure immediate serve crosses the net cleanly
    _attemptPlayerHit(match, server, skill: SportsSkillType.normal);
  }

  void _recordBallTrail(SportsCourtMatchState match) {
    final visual = Offset(match.ballPos.dx, match.ballPos.dy - match.ballZ * 0.65);
    match.ballTrail.add(visual);
    if (match.ballTrail.length > 10) {
      match.ballTrail.removeAt(0);
    }
    match.ballTrail3d.add((pos: match.ballPos, z: match.ballZ));
    if (match.ballTrail3d.length > 10) {
      match.ballTrail3d.removeAt(0);
    }
  }

  void _broadcastMatchState(SportsCourtMatchState match) {
    _sendSportsPacket(
      <String, dynamic>{
        'type': 'sport_match_state',
        ...match.toNetworkJson(),
      },
      connectionMode: match.connectionMode,
    );
  }

  void _sendClientInput(
    SportsCourtMatchState match,
    SportsPlayerSlot slot, {
    required bool forceImmediate,
  }) {
    _sendSportsPacket(
      <String, dynamic>{
        'type': 'sport_input',
        'matchId': match.matchId,
        'sport': match.sport.name,
        'userId': _localUserId,
        'x': slot.pos.dx.round(),
        'y': slot.pos.dy.round(),
        'w': slot.isWalking ? 1 : 0,
        'swing': _pendingClientSwing ? 1 : 0,
        'power': _pendingClientSkill == SportsSkillType.power ? 1 : 0,
        'sk': _pendingClientSkill.code,
        'ax': (_pendingClientAim.dx * 100).round(),
        'ay': (_pendingClientAim.dy * 100).round(),
        'g': slot.gearId,
        'ts': DateTime.now().millisecondsSinceEpoch,
      },
      connectionMode: match.connectionMode,
    );
    if (forceImmediate) {
      _pendingClientSwing = false;
      _pendingClientSkill = SportsSkillType.normal;
      _pendingClientAim = Offset.zero;
    }
  }

  /// Processes incoming MQTT sports multiplayer packets (`sport_invite`, `sport_invite_reply`,
  /// `sport_match_state`, `sport_input`, `sport_leave`, `sport_match_end`).
  void handleIncomingSportsPacket(Map<String, dynamic> payload) {
    final type = payload['type']?.toString() ?? '';
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    if (type == 'sport_invite') {
      final hostId = payload['hostId']?.toString() ?? '';
      if (hostId.isEmpty || hostId == _localUserId) return;
      final targetId = payload['targetId']?.toString();
      if (targetId != null && targetId.isNotEmpty && targetId != _localUserId) {
        return;
      }
      final inviteId = payload['inviteId']?.toString() ?? '';
      if (inviteId.isEmpty ||
          _pendingInvites.any((i) => i.inviteId == inviteId)) {
        return;
      }
      _pendingInvites.add(
        SportsMatchInvite(
          inviteId: inviteId,
          matchId: payload['matchId']?.toString() ?? '',
          mode: SportsMatchMode.fromName(payload['mode']?.toString()),
          hostUserId: hostId,
          hostNickname: payload['hostName']?.toString() ?? 'Classmate',
          targetUserId: targetId,
          createdAtMs: nowMs,
        ),
      );
      LobbyAudioService.instance.playWaveEmote();
      notifyListeners();
      return;
    }

    if (type == 'sport_invite_reply') {
      final matchId = payload['matchId']?.toString() ?? '';
      final accepted = payload['accepted'] == true;
      if (!accepted) return;
      final match = localActiveMatch;
      if (match == null ||
          (matchId.isNotEmpty && match.matchId != matchId) ||
          match.hostUserId != _localUserId) {
        return;
      }
      final uid = payload['userId']?.toString() ?? '';
      final nick = payload['nickname']?.toString() ?? 'Classmate';
      final lookStr = payload['look']?.toString() ?? 'preset:Alex';
      final gearId = payload['gearId']?.toString() ?? '';
      if (uid.isEmpty) return;
      _assignHumanToOpenSlot(
        match,
        userId: uid,
        nickname: nick,
        look: LobbyAvatarLook.fromLookString(lookStr),
        gearId: gearId,
      );
      match.updatedAtMs = nowMs;
      _broadcastMatchState(match);
      notifyListeners();
      return;
    }

    if (type == 'sport_input') {
      final matchId = payload['matchId']?.toString() ?? '';
      final match = localActiveMatch;
      if (match == null ||
          match.matchId != matchId ||
          match.hostUserId != _localUserId) {
        return;
      }
      final uid = payload['userId']?.toString() ?? '';
      final slot = match.slotForUser(uid);
      if (slot == null) return;
      final half = sportsTeamHalfBounds(match.sport, slot.team);
      final rx = ((payload['x'] as num?)?.toDouble() ?? slot.pos.dx)
          .clamp(half.left, half.right);
      final ry = ((payload['y'] as num?)?.toDouble() ?? slot.pos.dy)
          .clamp(half.top, half.bottom);
      slot.pos = Offset(rx, ry);
      slot.isWalking = (payload['w'] as num?)?.toInt() == 1;
      final gId = payload['g']?.toString();
      if (gId != null && gId.isNotEmpty) slot.gearId = gId;
      if ((payload['swing'] as num?)?.toInt() == 1) {
        final rawSk = (payload['sk'] as num?)?.toInt();
        final skill = rawSk != null
            ? SportsSkillType.fromCode(rawSk)
            : ((payload['power'] as num?)?.toInt() == 1
                ? SportsSkillType.power
                : SportsSkillType.normal);
        final aim = Offset(
          ((payload['ax'] as num?)?.toDouble() ?? 0.0) / 100.0,
          ((payload['ay'] as num?)?.toDouble() ?? 0.0) / 100.0,
        );
        final isPow = skill != SportsSkillType.normal;
        slot.swingTimer = 1.0;
        slot.swingSkill = skill;
        slot.swingIsPower = isPow;
        slot.swingBufferTimer = 0.15;
        slot.swingBufferIsPower = isPow;
        slot.swingBufferSkill = skill;
        slot.swingBufferAim = aim;
        if (skill == SportsSkillType.power && slot.jumpZ <= 2.0) {
          slot.jumpVz =
              match.sport == PlayerSportActivity.sepakTakraw ? 190.0 : 150.0;
        }
        if (_attemptPlayerHit(match, slot, skill: skill, aimInput: aim)) {
          slot.swingBufferTimer = 0.0;
        }
      }
      return;
    }

    if (type == 'sport_match_end') {
      final sportName = payload['sport']?.toString() ?? '';
      final matchId = payload['matchId']?.toString() ?? '';
      final sport = PlayerSportActivity.fromWire(sportName);
      final existing = _courtMatches[sport];
      if (existing != null &&
          (matchId.isEmpty || existing.matchId == matchId)) {
        _courtMatches.remove(sport);
        if (_localMatchSport == sport) _localMatchSport = null;
        notifyListeners();
      }
      return;
    }

    if (type == 'sport_leave') {
      final matchId = payload['matchId']?.toString() ?? '';
      final uid = payload['userId']?.toString() ?? '';
      final match = localActiveMatch;
      if (match != null &&
          match.matchId == matchId &&
          match.hostUserId == _localUserId) {
        final slot = match.slotForUser(uid);
        if (slot != null) {
          slot
            ..userId = ''
            ..nickname = 'Open Slot'
            ..isBot = false;
          _broadcastMatchState(match);
          notifyListeners();
        }
      }
      return;
    }

    if (type == 'sport_match_state') {
      final mode = SportsMatchMode.fromName(payload['mode']?.toString());
      final hostId = payload['hostId']?.toString() ?? '';
      if (hostId.isEmpty || hostId == _localUserId) return;
      final matchId = payload['matchId']?.toString() ?? '';
      var match = _courtMatches[mode.sport];
      if (match == null || match.matchId != matchId) {
        final slots = _createInitialSlots(mode);
        final court = sportsCourtBoundsFor(mode.sport);
        match = SportsCourtMatchState(
          matchId: matchId,
          mode: mode,
          hostUserId: hostId,
          hostNickname: payload['hostName']?.toString() ?? 'Host',
          phase: SportsMatchPhase.fromName(payload['phase']?.toString()),
          updatedAtMs: nowMs,
          players: slots,
          ballPos: court.center,
          ballTargetPos: court.center,
        );
        _courtMatches[mode.sport] = match;
      }
      final prevPhase = match.phase;
      final prevRally = match.rallyCount;
      final prevScoreA = match.scoreA;
      final prevScoreB = match.scoreB;
      match.phase = SportsMatchPhase.fromName(payload['phase']?.toString());
      if (prevPhase != SportsMatchPhase.intro &&
          match.phase == SportsMatchPhase.intro) {
        match.introTimer = SportsCourtMatchState.kIntroDurationSec;
        LobbyAudioService.instance.playSportsWhistle();
      } else if (match.phase != SportsMatchPhase.intro) {
        match.introTimer = 0.0;
      }
      match.scoreA = (payload['sA'] as num?)?.toInt() ?? match.scoreA;
      match.scoreB = (payload['sB'] as num?)?.toInt() ?? match.scoreB;
      match.servingTeam = (payload['srv'] as num?)?.toInt() ?? match.servingTeam;
      match.rallyCount = (payload['rl'] as num?)?.toInt() ?? match.rallyCount;
      match.teamTouches = (payload['tt'] as num?)?.toInt() ?? match.teamTouches;
      match.lastTouchTeam =
          (payload['lt'] as num?)?.toInt() ?? match.lastTouchTeam;
      match.winnerTeam = (payload['win'] as num?)?.toInt();
      match.ballPos = Offset(
        (payload['bx'] as num?)?.toDouble() ?? match.ballPos.dx,
        (payload['by'] as num?)?.toDouble() ?? match.ballPos.dy,
      );
      match.ballVel = Offset(
        (payload['bvx'] as num?)?.toDouble() ?? match.ballVel.dx,
        (payload['bvy'] as num?)?.toDouble() ?? match.ballVel.dy,
      );
      match.ballZ = (payload['bz'] as num?)?.toDouble() ?? match.ballZ;
      match.ballVz = (payload['bvz'] as num?)?.toDouble() ?? match.ballVz;
      match.ballTargetPos = Offset(
        (payload['tx'] as num?)?.toDouble() ?? match.ballTargetPos.dx,
        (payload['ty'] as num?)?.toDouble() ?? match.ballTargetPos.dy,
      );
      match.ballIsPowerShot = (payload['bp'] as num?)?.toInt() == 1;
      match.ballIsSpecialShot = (payload['bs'] as num?)?.toInt() == 1;
      match.ballCurveAy = (payload['ca'] as num?)?.toDouble() ?? 0.0;
      final cmRaw = payload['cm']?.toString();
      if (cmRaw == SportsConnectionMode.localWifiLan.name) {
        match.connectionMode = SportsConnectionMode.localWifiLan;
      } else if (cmRaw == SportsConnectionMode.onlineCloud.name) {
        match.connectionMode = SportsConnectionMode.onlineCloud;
      }
      match.updatedAtMs = nowMs;

      // Derive local PixelFX VFX, hit-stop, screen shake & SFX on non-host clients!
      if (match.rallyCount > prevRally) {
        final isPow = match.ballIsPowerShot;
        final isSpec = match.ballIsSpecialShot;
        if (match.sport == PlayerSportActivity.badminton) {
          LobbyAudioService.instance.playBadmintonHit(isPower: isPow || isSpec);
        } else if (match.sport == PlayerSportActivity.sepakTakraw) {
          LobbyAudioService.instance.playSepakKick(isPower: isPow || isSpec);
        } else {
          LobbyAudioService.instance.playPingPongHit(isPower: isPow || isSpec);
        }
        if (isPow) {
          match.hitStopTimer = 0.052;
          match.screenShake = 5.5;
        } else if (isSpec) {
          match.hitStopTimer = 0.042;
          match.screenShake = 4.0;
        }
        match.vfxList.add(
          SportsImpactVfx(
            pos: Offset(match.ballPos.dx, match.ballPos.dy - match.ballZ * 0.6),
            color: isSpec
                ? const Color(0xFF34D399)
                : (isPow ? const Color(0xFFFACC15) : const Color(0xFF38BDF8)),
            isPower: isPow || isSpec,
            kind: isSpec
                ? SportsVfxKind.specialHit
                : (isPow ? SportsVfxKind.powerHit : SportsVfxKind.hit),
            dirX: match.ballVel.dx >= 0 ? 1.0 : -1.0,
            label: isSpec
                ? (match.sport == PlayerSportActivity.sepakTakraw
                    ? 'DIVE SAVE!'
                    : (match.sport == PlayerSportActivity.badminton
                        ? 'NET DROP!'
                        : 'CURVE SPIN!'))
                : (isPow
                    ? (match.sport == PlayerSportActivity.sepakTakraw
                        ? 'ROLL SPIKE!'
                        : (match.sport == PlayerSportActivity.badminton
                            ? 'SMASH!'
                            : 'TOPSPIN!'))
                    : ''),
            maxAge: (isPow || isSpec) ? 0.54 : 0.34,
          ),
        );
      }
      if (match.scoreA > prevScoreA || match.scoreB > prevScoreB) {
        final scoredA = match.scoreA > prevScoreA;
        match.pointBannerText =
            scoredA ? 'BLUE TEAM POINT!' : 'GOLD TEAM POINT!';
        match.pointBannerTimer = 1.4;
        match.screenShake = math.max(match.screenShake, 3.8);
        LobbyAudioService.instance.playSportsScore(
          isMatchWin: match.phase == SportsMatchPhase.finished,
        );
        match.vfxList.add(
          SportsImpactVfx(
            pos: match.ballPos,
            color: scoredA ? const Color(0xFF38BDF8) : const Color(0xFFFACC15),
            isPower: true,
            kind: SportsVfxKind.pointScored,
            label: 'POINT!',
            maxAge: 0.78,
          ),
        );
        if (match.phase == SportsMatchPhase.finished) {
          match.vfxList.add(
            SportsImpactVfx(
              pos: match.courtBounds.center,
              color: scoredA ? const Color(0xFF38BDF8) : const Color(0xFFFACC15),
              isPower: true,
              kind: SportsVfxKind.victoryBurst,
              maxAge: 1.85,
            ),
          );
        }
      }

      final pl = payload['pl'];
      if (pl is List) {
        for (final item in pl) {
          if (item is! Map) continue;
          final key = item['k']?.toString() ?? '';
          final idx = match.players.indexWhere((p) => p.slotKey == key);
          if (idx < 0) continue;
          final slot = match.players[idx];
          final uid = item['u']?.toString() ?? '';
          slot.userId = uid;
          slot.nickname = item['n']?.toString() ?? 'Open Slot';
          slot.isBot = (item['b'] as num?)?.toInt() == 1;
          final lookStr = item['l']?.toString();
          if (lookStr != null && lookStr.isNotEmpty) {
            slot.look = LobbyAvatarLook.fromLookString(lookStr);
          }
          final gId = item['g']?.toString();
          if (gId != null && gId.isNotEmpty) {
            slot.gearId = gId;
          }
          // Preserve client-predicted position for local user to avoid rubber-banding!
          if (uid != _localUserId) {
            slot.pos = Offset(
              (item['x'] as num?)?.toDouble() ?? slot.pos.dx,
              (item['y'] as num?)?.toDouble() ?? slot.pos.dy,
            );
            slot.isWalking = (item['w'] as num?)?.toInt() == 1;
            slot.swingTimer =
                ((item['s'] as num?)?.toDouble() ?? 0.0) / 100.0;
            slot.swingIsPower = (item['p'] as num?)?.toInt() == 1;
            slot.swingSkill = SportsSkillType.fromCode(
              (item['sk'] as num?)?.toInt() ?? (slot.swingIsPower ? 1 : 0),
            );
            slot.jumpZ = (item['j'] as num?)?.toDouble() ?? 0.0;
          }
        }
      }

      if (match.containsUser(_localUserId)) {
        _localMatchSport = mode.sport;
        if (prevPhase != SportsMatchPhase.finished &&
            match.phase == SportsMatchPhase.finished) {
          final slot = match.slotForUser(_localUserId);
          if (slot != null) {
            onLocalMatchFinished?.call(match, slot.team == match.winnerTeam);
          }
        }
      }
      notifyListeners();
    }
  }

  /// Reset all active matches & invites (used in unit tests).
  void resetForTesting() {
    _courtMatches.clear();
    _pendingInvites.clear();
    _localMatchSport = null;
    _pendingClientSwing = false;
    _pendingClientSkill = SportsSkillType.normal;
    _pendingClientAim = Offset.zero;
    LobbySportsLanService.instance.resetForTesting();
    notifyListeners();
  }
}

/// ═══════════════════════════════════════════════════════════════════════════
///  UNITY + PIXELFX 2.5D SPORTS MATCH CANVAS PAINTER
/// ═══════════════════════════════════════════════════════════════════════════
/// Renders quantized pixel-art ground landing beacons, mirrored tapered pixel
/// swing slashes, 1-2 frame white hero contact flashes, `easeOutQuart` ground
/// shockwave ellipses, seeded `PixelFxRng` sparks/dust/confetti with Bayer 4×4
/// dither fade-out, dual-buffer additive light (`BlendMode.plus`), and court-lock
/// spectator badges!
class LobbySportsCanvasPainter {
  static final Paint _pxFill = Paint()
    ..style = PaintingStyle.fill
    ..isAntiAlias = false;
  static final Paint _pxStroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.square
    ..isAntiAlias = false;
  static final Paint _pxGlow = Paint()
    ..style = PaintingStyle.fill
    ..blendMode = BlendMode.plus
    ..isAntiAlias = false;

  static const List<Color> _kRampCyan = <Color>[
    Color(0xFF0369A1),
    Color(0xFF0284C7),
    Color(0xFF38BDF8),
    Color(0xFFE0F2FE),
  ];
  static const List<Color> _kRampPowerGold = <Color>[
    Color(0xFFB45309),
    Color(0xFFF59E0B),
    Color(0xFFFACC15),
    Color(0xFFFFFBEB),
  ];
  static const List<Color> _kRampCrimson = <Color>[
    Color(0xFF991B1B),
    Color(0xFFEF4444),
    Color(0xFFFCA5A5),
    Color(0xFFFFFFFF),
  ];
  static const List<Color> _kRampDust = <Color>[
    Color(0xFF94A3B8),
    Color(0xFFCBD5E1),
    Color(0xFFE2E8F0),
    Color(0xFFF8FAFC),
  ];
  static const List<Color> _kConfettiPalette = <Color>[
    Color(0xFF38BDF8),
    Color(0xFFFACC15),
    Color(0xFF34D399),
    Color(0xFFF472B6),
    Color(0xFFFFFBEB),
  ];

  static double _snap(double v) => (v * 0.5).round() * 2.0;

  static double _easeOutQuart(double t) {
    final inv = 1.0 - t.clamp(0.0, 1.0);
    return 1.0 - inv * inv * inv * inv;
  }

  static bool _bayerPass(double x, double y, double alpha) {
    if (alpha >= 0.98) return true;
    if (alpha <= 0.02) return false;
    final bx = (x * 0.5).round() & 3;
    final by = (y * 0.5).round() & 3;
    final threshold = (kBayer4x4[by * 4 + bx] + 0.5) / 16.0;
    return alpha >= threshold;
  }

  static void _drawPx(
    Canvas canvas,
    double x,
    double y,
    double size,
    Color color, {
    double dither = 1.0,
    Color? glowColor,
    double glowAlpha = 0.0,
  }) {
    final sx = _snap(x);
    final sy = _snap(y);
    if (!_bayerPass(sx, sy, dither)) return;
    _pxFill.color = color;
    canvas.drawRect(Rect.fromLTWH(sx, sy, size, size), _pxFill);
    if (glowColor != null && glowAlpha > 0.01) {
      _pxGlow.color = glowColor.withValues(alpha: glowAlpha.clamp(0.0, 0.5));
      canvas.drawRect(
        Rect.fromLTWH(sx - 2, sy - 2, size + 4, size + 4),
        _pxGlow,
      );
    }
  }

  /// Paints floor-level overlays (Altitude-Reactive Pixel Landing Beacon, Team Rings,
  /// Court Lock badge) BEFORE characters are Y-sorted onto the court.
  static void paintCourtFloorOverlays(
    Canvas canvas, {
    required Map<PlayerSportActivity, SportsCourtMatchState> matches,
    required String localUserId,
    required double timeSec,
    double cameraRotationRad = 0.0,
  }) {
    for (final match in matches.values) {
      final court = match.courtBounds;

      // 1. Court-In-Use Spectator Lock Indicator (when another group is playing!)
      if (!match.containsUser(localUserId)) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(court.inflate(4), const Radius.circular(8)),
          Paint()
            ..color = const Color(0xFFEF4444).withValues(alpha: 0.72)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4,
        );
        final lockTp = TextPainter(
          text: TextSpan(
            text:
                '🔒 IN USE • ${match.mode.formatBadge} (${match.scoreA}-${match.scoreB})',
            style: const TextStyle(
              color: Color(0xFFFEF2F2),
              fontSize: 9.0,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.5,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final badgeCenter = Offset(court.center.dx, court.top + 14);
        canvas.save();
        canvas.translate(badgeCenter.dx, badgeCenter.dy);
        if (cameraRotationRad.abs() > 0.01) {
          canvas.rotate(-cameraRotationRad);
        }
        final badgeRect = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: lockTp.width + 14,
            height: lockTp.height + 6,
          ),
          const Radius.circular(99),
        );
        canvas.drawRRect(
          badgeRect,
          Paint()..color = const Color(0xCC991B1B),
        );
        lockTp.paint(
          canvas,
          Offset(-lockTp.width / 2, -lockTp.height / 2),
        );
        canvas.restore();
      }

      // 2. Team Indicator Rings under each court slot (Sky Blue Team A vs Amber Gold Team B)
      for (final slot in match.players) {
        if (!slot.isOccupied) continue;
        final ringCol = slot.team == 0
            ? const Color(0xFF38BDF8)
            : const Color(0xFFFACC15);
        canvas.save();
        canvas.translate(slot.pos.dx, slot.pos.dy);
        if (cameraRotationRad.abs() > 0.01) {
          canvas.rotate(-cameraRotationRad);
        }
        _pxFill.color = ringCol.withValues(alpha: 0.22);
        canvas.drawOval(
          Rect.fromCenter(
            center: const Offset(0, 4),
            width: 30,
            height: 12,
          ),
          _pxFill,
        );
        _pxStroke
          ..color = ringCol.withValues(alpha: 0.85)
          ..strokeWidth = 2.0;
        canvas.drawOval(
          Rect.fromCenter(
            center: const Offset(0, 4),
            width: 30,
            height: 12,
          ),
          _pxStroke,
        );
        canvas.restore();
      }

      // 3. Altitude-Reactive PixelFX Ground Landing Beacon!
      // Tightens its 4 pixel corner brackets inward as `ballZ -> 0` so players visually nail timing!
      if (match.phase == SportsMatchPhase.playing) {
        final tPos = match.ballTargetPos;
        final sx = _snap(tPos.dx);
        final sy = _snap(tPos.dy);
        final altNorm = (match.ballZ / 64.0).clamp(0.0, 1.0);
        final inStrikeWindow = match.ballZ < 32.0;
        final ramp = match.ballVfxRamp ??
            (match.ballIsPowerShot ? _kRampPowerGold : _kRampCyan);
        final pulse = 0.5 + 0.5 * math.sin(timeSec * 10.0);
        final rx = _snap(8.0 + altNorm * 10.0);
        final ry = _snap(4.0 + altNorm * 5.0);

        canvas.save();
        canvas.translate(sx, sy);
        if (cameraRotationRad.abs() > 0.01) {
          canvas.rotate(-cameraRotationRad);
        }
        // Soft additive center floor glow
        _pxGlow.color =
            ramp[2].withValues(alpha: inStrikeWindow ? 0.30 : 0.16 + pulse * 0.06);
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2),
          _pxGlow,
        );

        // Crisp 2px quantized center crosshair
        _pxFill.color = inStrikeWindow ? ramp[3] : ramp[2];
        canvas.drawRect(const Rect.fromLTWH(-4, -1, 8, 2), _pxFill);
        canvas.drawRect(const Rect.fromLTWH(-1, -3, 2, 6), _pxFill);

        // 4 pixel corner chevrons that tighten onto the impact point as ball descends!
        final cCol = inStrikeWindow ? const Color(0xFFFFFFFF) : ramp[2];
        final edgeCol = ramp[0];
        for (final signX in const <double>[-1.0, 1.0]) {
          for (final signY in const <double>[-1.0, 1.0]) {
            final cx = signX * rx;
            final cy = signY * ry;
            _pxFill.color = edgeCol;
            canvas.drawRect(Rect.fromLTWH(cx - 1, cy - 1, 4, 4), _pxFill);
            _pxFill.color = cCol;
            canvas.drawRect(
              Rect.fromLTWH(cx - (signX > 0 ? 4 : 0), cy, 4, 2),
              _pxFill,
            );
            canvas.drawRect(
              Rect.fromLTWH(cx, cy - (signY > 0 ? 4 : 0), 2, 4),
              _pxFill,
            );
          }
        }
        canvas.restore();
      }
    }
  }

  /// Renders a crisp PixelFX stepped 3-band tapered slash crescent (`white leading edge` ->
  /// `bright core` -> `dark tail`) correctly mirrored around `dir` (Bug P2 fix: Team B no
  /// longer swings upside-down!).
  static void _paintPixelSwingSlash(
    Canvas canvas, {
    required Offset pivot,
    required double dir,
    required double swing, // 1.0 -> 0.0
    required bool isPower,
    required double radius,
    required List<Color> ramp,
    required int seedBase,
  }) {
    // Only flash crescent during release/follow-through (`0.08..0.84`), AFTER wind-up!
    if (swing <= 0.08 || swing > 0.86) return;
    final progress = ((0.86 - swing) / 0.78).clamp(0.0, 1.0);
    final eased = _easeOutQuart(progress);
    final fade = (1.0 - progress).clamp(0.0, 1.0);
    final startA = -1.65 + eased * 0.55;
    final spanA = (isPower ? 2.35 : 1.75) * (0.45 + 0.55 * fade);
    final steps = isPower ? 18 : 13;

    canvas.save();
    canvas.translate(_snap(pivot.dx), _snap(pivot.dy));
    canvas.scale(dir, 1.0);

    for (var i = 0; i < steps; i++) {
      final frac = i / math.max(1, steps - 1); // 0 = trailing tail, 1 = leading blade tip
      final ang = startA + frac * spanA;
      final bx = _snap(math.cos(ang) * radius);
      final by = _snap(math.sin(ang) * radius * 0.92);
      final dither = (0.35 + frac * 0.65) * fade;
      if (!_bayerPass(bx, by, dither)) continue;

      // Hard ramp step: white hero leading tip -> bright core -> mid -> dark outer edge
      final thickness = (isPower ? 6.0 : 4.0) * (0.35 + frac * 0.65);
      final col = frac > 0.80
          ? const Color(0xFFFFFFFF)
          : (frac > 0.45 ? ramp[2] : (frac > 0.20 ? ramp[1] : ramp[0]));

      // Subtle darker backing pixel for crisp 1x contrast against bright hardwood
      _pxFill.color = ramp[0];
      canvas.drawRect(
        Rect.fromLTWH(bx - 1, by + 1, _snap(thickness), _snap(thickness)),
        _pxFill,
      );
      _pxFill.color = col;
      canvas.drawRect(
        Rect.fromLTWH(bx, by, _snap(thickness), _snap(thickness)),
        _pxFill,
      );
      if (frac > 0.55) {
        _pxGlow.color = ramp[2].withValues(alpha: (isPower ? 0.34 : 0.20) * fade);
        canvas.drawRect(
          Rect.fromLTWH(bx - 2, by - 2, _snap(thickness) + 4, _snap(thickness) + 4),
          _pxGlow,
        );
      }
    }

    // 4 seeded PixelFX micro-sparks peeling off the leading tip of power swings
    if (isPower && fade > 0.15) {
      final rng = PixelFxRng(seedBase);
      for (var k = 0; k < 4; k++) {
        final a = startA + spanA * rng.range(0.55, 1.05);
        final r = radius + rng.range(2.0, 12.0) * eased;
        final sx = _snap(math.cos(a) * r);
        final sy = _snap(math.sin(a) * r * 0.92);
        _drawPx(
          canvas,
          sx,
          sy,
          2.0,
          k == 0 ? const Color(0xFFFFFFFF) : ramp[2],
          dither: fade,
          glowColor: ramp[2],
          glowAlpha: 0.26 * fade,
        );
      }
    }

    canvas.restore();
  }

  /// Paints high-craft PixelFX shop-equipped racket/paddle/sipa boots + mirrored swing arcs onto court avatars!
  static void paintCourtPlayerEquipment(
    Canvas canvas, {
    required SportsPlayerSlot slot,
    required PlayerSportActivity sport,
    required double timeSec,
    Offset? anchorOverride,
    double? dirOverride,
  }) {
    final dir = dirOverride ?? (slot.team == 0 ? 1.0 : -1.0);
    final pos = anchorOverride ?? Offset(slot.pos.dx, slot.pos.dy - slot.jumpZ);
    final swing = slot.swingTimer; // 1.0 -> 0.0
    final gear = findSportsGearSpec(slot.gearId, sport);
    final activeRamp = slot.swingSkill == SportsSkillType.power && gear.isStarter
        ? _kRampPowerGold
        : gear.vfxRamp;

    // PixelFX Act Timing: Wind-up (`1.0 -> 0.80`) pulls racket BACK, Release (`0.80 -> 0.0`) whips FORWARD!
    double actAngle(double restAngle, double windupBack, double followThrough) {
      if (swing <= 0.0) return restAngle;
      if (swing > 0.80) {
        final u = (1.0 - swing) / 0.20;
        return ui.lerpDouble(restAngle, windupBack, u)!;
      }
      final u = _easeOutQuart((0.80 - swing) / 0.80);
      return ui.lerpDouble(windupBack, followThrough, u)!;
    }

    if (sport == PlayerSportActivity.badminton) {
      final restAngle = -0.55 + math.sin(timeSec * 3.0 + slot.slotIndex) * 0.08;
      final swingArc = actAngle(restAngle, -1.75, 1.25);
      final pivot = Offset(pos.dx + dir * 10, pos.dy - 22);

      _paintPixelSwingSlash(
        canvas,
        pivot: Offset(pos.dx + dir * 10, pos.dy - 26),
        dir: dir,
        swing: swing,
        isPower: slot.swingIsPower,
        radius: slot.swingIsPower ? 25.0 : 19.0,
        ramp: activeRamp,
        seedBase: 311 + slot.slotIndex * 53 + slot.team * 97,
      );

      canvas.save();
      canvas.translate(pivot.dx, pivot.dy);
      canvas.scale(dir, 1.0);
      canvas.rotate(swingArc);
      if (!gear.isStarter) {
        _pxGlow.color = gear.glowColor.withValues(alpha: 0.28);
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(18, -18), width: 17, height: 20),
          _pxGlow,
        );
      }
      // Pixel grip & shaft
      _pxStroke
        ..color = gear.trimColor
        ..strokeWidth = 2.4;
      canvas.drawLine(Offset.zero, const Offset(13, -13), _pxStroke);
      _pxStroke
        ..color = gear.secondaryColor
        ..strokeWidth = 1.0;
      canvas.drawLine(const Offset(3, -3), const Offset(12, -12), _pxStroke);
      // Pixel strung racket head in equipped shop palette!
      _pxStroke
        ..color = gear.primaryColor
        ..strokeWidth = 2.6;
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(18, -18), width: 12, height: 15),
        _pxStroke,
      );
      _pxStroke
        ..color = gear.secondaryColor
        ..strokeWidth = 1.3;
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(18, -18), width: 11, height: 14),
        _pxStroke,
      );
      _pxFill.color = gear.vfxRamp[3].withValues(alpha: 0.42);
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(18, -18), width: 9, height: 12),
        _pxFill,
      );
      canvas.restore();
    } else if (sport == PlayerSportActivity.tableTennis) {
      final restAngle = math.sin(timeSec * 3.5) * 0.14;
      final sweep = actAngle(restAngle, -1.35, 1.05);
      final pivot = Offset(pos.dx + dir * 11, pos.dy - 19);

      _paintPixelSwingSlash(
        canvas,
        pivot: Offset(pos.dx + dir * 10, pos.dy - 21),
        dir: dir,
        swing: swing,
        isPower: slot.swingIsPower,
        radius: slot.swingIsPower ? 19.0 : 14.0,
        ramp: activeRamp,
        seedBase: 613 + slot.slotIndex * 41 + slot.team * 89,
      );

      canvas.save();
      canvas.translate(pivot.dx, pivot.dy);
      canvas.scale(dir, 1.0);
      canvas.rotate(sweep);
      if (!gear.isStarter) {
        _pxGlow.color = gear.glowColor.withValues(alpha: 0.30);
        canvas.drawCircle(const Offset(0, -6), 8.2, _pxGlow);
      }
      _pxFill.color = gear.trimColor;
      canvas.drawRect(const Rect.fromLTWH(-1.6, -1, 3.2, 6.5), _pxFill);
      _pxFill.color = gear.primaryColor;
      canvas.drawCircle(const Offset(0, -6), 5.5, _pxFill);
      _pxFill.color = gear.secondaryColor;
      canvas.drawRect(const Rect.fromLTWH(-3, -9, 6, 2), _pxFill);
      _pxStroke
        ..color = gear.vfxRamp[3].withValues(alpha: 0.90)
        ..strokeWidth = 1.2;
      canvas.drawCircle(const Offset(0, -6), 5.5, _pxStroke);
      canvas.restore();
    } else if (sport == PlayerSportActivity.sepakTakraw) {
      // Glowing PixelFX Sipa Boots / Striker Ankle Wraps on avatar's feet!
      if (!gear.isStarter) {
        _pxGlow.color = gear.glowColor.withValues(alpha: 0.28);
        canvas.drawRect(
          Rect.fromCenter(center: Offset(pos.dx, pos.dy - 2), width: 20, height: 8),
          _pxGlow,
        );
      }
      _pxFill.color = gear.primaryColor;
      canvas.drawRect(Rect.fromLTWH(pos.dx - 7, pos.dy - 4, 6, 4), _pxFill);
      canvas.drawRect(Rect.fromLTWH(pos.dx + 1, pos.dy - 4, 6, 4), _pxFill);
      _pxFill.color = gear.secondaryColor;
      canvas.drawRect(Rect.fromLTWH(pos.dx - 7, pos.dy - 5, 6, 2), _pxFill);
      canvas.drawRect(Rect.fromLTWH(pos.dx + 1, pos.dy - 5, 6, 2), _pxFill);

      // Acrobatic sipa / sunback bicycle kick PixelFX slash crescent!
      _paintPixelSwingSlash(
        canvas,
        pivot: Offset(pos.dx + dir * 6, pos.dy - 20),
        dir: dir,
        swing: swing,
        isPower: slot.swingIsPower,
        radius: slot.swingIsPower ? 25.0 : 18.0,
        ramp: activeRamp,
        seedBase: 907 + slot.slotIndex * 67 + slot.team * 101,
      );
    }
  }

  static const List<Color> _kRampFire = <Color>[
    Color(0xFF991B1B),
    Color(0xFFEF4444),
    Color(0xFFF97316),
    Color(0xFFFEF08A),
  ];

  /// Renders a live multi-layer PixelFX Blazing Fireball Envelope wrapping a smashed ball/shuttle!
  static void _paintFireBallEnvelope(
    Canvas canvas, {
    required Offset center,
    required Offset vel,
    required double radius,
    required double timeSec,
  }) {
    final hasVel = vel.distanceSquared > 9.0;
    // Flame tails stream OPPOSITE velocity!
    final tailAngle = hasVel ? math.atan2(-vel.dy, -vel.dx) : math.pi;
    final flicker = 0.85 + 0.15 * math.sin(timeSec * 42.0);

    // 1. Radiant additive heat halo around the burning projectile
    final haloR = (radius + 11.0) * flicker;
    canvas.drawCircle(
      center,
      haloR,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = ui.Gradient.radial(
          center,
          haloR,
          const [
            Color(0x88FEF08A),
            Color(0x55F97316),
            Color(0x28DC2626),
            Color(0x00000000),
          ],
          const [0.0, 0.42, 0.72, 1.0],
        ),
    );

    // 2. Sculpted multi-tongue roaring flame plumes licking backward opposite flight direction!
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(tailAngle);

    final wave1 = math.sin(timeSec * 36.0) * 3.4;
    final wave2 = math.cos(timeSec * 44.0 + 1.1) * 2.8;
    final outerLen = radius * 3.4 + math.sin(timeSec * 29.0) * 4.5;
    final midLen = radius * 2.4 + math.cos(timeSec * 35.0) * 3.2;

    // Deep Crimson-Red Outer Flame Teardrop + Side Licks
    final outerFlame = Path()
      ..moveTo(-radius * 0.95, 0)
      ..quadraticBezierTo(0, -radius * 1.45, outerLen * 0.55, -radius * 0.78 + wave1 * 0.45)
      ..lineTo(outerLen, wave1)
      ..lineTo(outerLen * 0.65, radius * 0.28 + wave2 * 0.5)
      ..lineTo(outerLen * 0.88, radius * 0.72 - wave2 * 0.35)
      ..quadraticBezierTo(0, radius * 1.45, -radius * 0.95, 0)
      ..close();
    canvas.drawPath(
      outerFlame,
      Paint()..color = const Color(0xFFDC2626).withValues(alpha: 0.90),
    );

    // Blazing Bright-Orange Mid Flame Body
    final midFlame = Path()
      ..moveTo(-radius * 0.72, 0)
      ..quadraticBezierTo(0, -radius * 1.05, midLen, wave2 * 0.85)
      ..quadraticBezierTo(0, radius * 1.05, -radius * 0.72, 0)
      ..close();
    canvas.drawPath(
      midFlame,
      Paint()..color = const Color(0xFFF97316).withValues(alpha: 0.94),
    );

    // Incandescent Golden-White Inner Core Tongue
    final coreFlame = Path()
      ..moveTo(-radius * 0.42, 0)
      ..quadraticBezierTo(0, -radius * 0.62, radius * 1.45, wave1 * 0.35)
      ..quadraticBezierTo(0, radius * 0.62, -radius * 0.42, 0)
      ..close();
    canvas.drawPath(
      coreFlame,
      Paint()..color = const Color(0xFFFEF08A).withValues(alpha: 0.92),
    );

    // Crisp PixelFX crackling fire embers peeling off the burning flame tail!
    final tick = (timeSec * 34).floor();
    for (var i = 0; i < 6; i++) {
      final h1 = PixelFxRng.hash2d(i, tick, 811);
      final h2 = PixelFxRng.hash2d(i, tick, 353);
      final ex = radius * 0.6 + h1 * outerLen * 1.25;
      final ey = (h2 - 0.5) * radius * 2.6;
      final esz = i < 2 ? 3.0 : 2.0;
      _pxFill.color = i == 0
          ? const Color(0xFFFFFFFF)
          : (i < 3 ? const Color(0xFFFEF08A) : const Color(0xFFF97316));
      canvas.drawRect(Rect.fromLTWH(_snap(ex), _snap(ey), esz, esz), _pxFill);
    }
    canvas.restore();
  }

  /// Paints the airborne 2.5D HD projectiles, Blazing Smash Fireballs, PixelFX comet trails,
  /// jump rings, impact bursts, dust puffs, victory confetti, and center-court banners!
  static void paintCourtProjectilesAndVfx(
    Canvas canvas, {
    required Map<PlayerSportActivity, SportsCourtMatchState> matches,
    required double timeSec,
    double cameraRotationRad = 0.0,
  }) {
    // World-space unit vector corresponding to Screen UP (`(0, -1)` under `cameraRotationRad`)!
    final worldUp = Offset(
      -math.sin(cameraRotationRad),
      -math.cos(cameraRotationRad),
    );

    for (final match in matches.values) {
      if (match.phase == SportsMatchPhase.playing ||
          match.phase == SportsMatchPhase.countdown ||
          match.phase == SportsMatchPhase.pointScored) {
        final bx = match.ballPos.dx;
        final by = match.ballPos.dy;
        final bz = match.ballZ;
        final visualPos = match.ballPos + worldUp * (bz * 0.65);
        final altScale = (1.0 + (bz / 130.0) * 0.38).clamp(1.0, 1.40);
        final isOnFire = match.ballIsPowerShot;

        // 1. Grounded projectile shadow + Fiery Floor Heat Shimmer when ball is ON FIRE!
        final shadowScale = (1.0 - bz / 140.0).clamp(0.45, 1.0);
        canvas.save();
        canvas.translate(bx, by);
        if (cameraRotationRad.abs() > 0.01) {
          canvas.rotate(-cameraRotationRad);
        }
        if (isOnFire) {
          canvas.drawOval(
            Rect.fromCenter(
              center: const Offset(0, 2),
              width: 24 * shadowScale,
              height: 11 * shadowScale,
            ),
            Paint()
              ..color = const Color(0xFFF97316).withValues(alpha: 0.34 * shadowScale)
              ..blendMode = BlendMode.plus,
          );
        }
        canvas.drawOval(
          Rect.fromCenter(
            center: const Offset(0, 2),
            width: 14 * shadowScale,
            height: 6.2 * shadowScale,
          ),
          Paint()..color = Colors.black.withValues(alpha: 0.34 * shadowScale),
        );
        canvas.restore();

        // 2. PixelFX Stepped Motion Wake — BLAZING MAGMA FIRE COMET when smashed!
        final trail3d = match.ballTrail3d;
        if (trail3d.length >= 2) {
          final isSpecial = match.ballIsSpecialShot;
          final isPowOrSpec = isOnFire || isSpecial;
          final ramp = isOnFire
              ? _kRampFire
              : (match.ballVfxRamp ??
                  (match.sport == PlayerSportActivity.sepakTakraw
                      ? _kRampPowerGold
                      : (match.sport == PlayerSportActivity.badminton
                          ? _kRampCyan
                          : _kRampCrimson)));
          final count = trail3d.length;
          for (var i = 0; i < count; i++) {
            final frac = (i + 1) / count;
            final entry = trail3d[i];
            final pt = entry.pos + worldUp * (entry.z * 0.65);
            final sz = isOnFire
                ? (frac > 0.7 ? 8.0 : (frac > 0.35 ? 6.0 : 4.0))
                : (isSpecial
                    ? (frac > 0.7 ? 6.0 : (frac > 0.35 ? 4.0 : 2.0))
                    : (frac > 0.6 ? 4.0 : 2.0));
            final col = frac > 0.84
                ? const Color(0xFFFFFFFF)
                : (frac > 0.55 ? ramp[3] : (frac > 0.28 ? ramp[2] : ramp[0]));
            _drawPx(
              canvas,
              pt.dx - sz * 0.5,
              pt.dy - sz * 0.5,
              sz,
              col,
              dither: frac * (isPowOrSpec ? 1.05 : 0.82),
              glowColor: isOnFire
                  ? const Color(0xFFF97316)
                  : (isSpecial ? ramp[2] : null),
              glowAlpha: isOnFire ? frac * 0.42 : (isSpecial ? frac * 0.28 : 0.0),
            );
            // Blazing rising fire embers + dark heat-smoke wisps trailing off Smashes!
            if (isOnFire && i > 0) {
              final frame = (timeSec * 36).floor();
              final jx = (PixelFxRng.hash2d(i, frame, 401) - 0.5) * 14.0;
              final jy = (PixelFxRng.hash2d(i, frame, 719) - 0.5) * 14.0;
              _drawPx(
                canvas,
                pt.dx + jx,
                pt.dy + jy,
                i > count - 4 ? 3.0 : 2.0,
                i.isEven ? const Color(0xFFFEF08A) : const Color(0xFFEF4444),
                dither: frac * 0.92,
                glowColor: const Color(0xFFF97316),
                glowAlpha: 0.28 * frac,
              );
              if (i < count ~/ 2) {
                // Dark cooling ember smoke puff at the tail end of the fire streak
                _pxFill.color =
                    const Color(0xFF1E293B).withValues(alpha: (1.0 - frac) * 0.42);
                canvas.drawRect(
                  Rect.fromLTWH(_snap(pt.dx - jx * 0.6), _snap(pt.dy - jy * 0.6), 4, 4),
                  _pxFill,
                );
              }
            } else if (isSpecial && i > 1) {
              final jx =
                  (PixelFxRng.hash2d(i, (timeSec * 30).floor(), 401) - 0.5) * 9.0;
              final jy =
                  (PixelFxRng.hash2d(i, (timeSec * 30).floor(), 719) - 0.5) * 9.0;
              _drawPx(
                canvas,
                pt.dx + jx,
                pt.dy + jy,
                2.0,
                i.isEven ? ramp[2] : ramp[3],
                dither: frac * 0.85,
              );
            }
          }
        }

        // 2b. BLAZING FIREBALL ENVELOPE WRAPPING THE PROJECTILE ON SMASH!
        if (isOnFire) {
          final baseFireR = match.sport == PlayerSportActivity.sepakTakraw
              ? 9.5
              : (match.sport == PlayerSportActivity.badminton ? 8.2 : 6.8);
          _paintFireBallEnvelope(
            canvas,
            center: visualPos,
            vel: match.ballVel,
            radius: baseFireR * altScale,
            timeSec: timeSec,
          );
        } else if (match.ballIsSpecialShot) {
          final auraCol = match.ballVfxRamp?[2] ?? const Color(0xFF34D399);
          _pxGlow.color = auraCol.withValues(alpha: 0.34);
          canvas.drawCircle(visualPos, 11.0 * altScale, _pxGlow);
        }

        // 3. HD REDESIGNED PROJECTILES PER SPORT (Crisp 3D Shading, Feather Quills, Rattan Weave & ITTF Spin Band!)
        if (match.sport == PlayerSportActivity.sepakTakraw) {
          // HD Woven Sepak Takraw Rattan Sphere (`r = 8.4 * altScale`)
          final r = 8.4 * altScale;
          canvas.save();
          canvas.translate(visualPos.dx, visualPos.dy);
          final spin = timeSec * (isOnFire ? 18.0 : 9.5);
          // Crisp dark-umber drop halo for instant contrast on blue court
          canvas.drawCircle(
            Offset.zero,
            r + 1.0,
            Paint()..color = const Color(0xFF451A03).withValues(alpha: 0.85),
          );
          // 3D radial golden-rattan sphere shading
          canvas.drawCircle(
            Offset.zero,
            r,
            Paint()
              ..shader = ui.Gradient.radial(
                Offset(-r * 0.30, -r * 0.32),
                r * 1.35,
                isOnFire
                    ? const [
                        Color(0xFFFFFBEB),
                        Color(0xFFFACC15),
                        Color(0xFFEA580C),
                        Color(0xFF7C2D12),
                      ]
                    : const [
                        Color(0xFFFEF9C3),
                        Color(0xFFF59E0B),
                        Color(0xFFD97706),
                        Color(0xFF78350F),
                      ],
                const [0.0, 0.36, 0.72, 1.0],
              ),
          );
          // Rotating Authentic Interwoven Rattan Strips (clipped cleanly inside sphere!)
          canvas.save();
          canvas.clipPath(
            Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: r - 0.5)),
          );
          canvas.rotate(spin);
          final weaveDark = Paint()
            ..color = const Color(0xFF78350F).withValues(alpha: 0.78)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.45;
          final weaveLight = Paint()
            ..color = const Color(0xFFFEF3C7).withValues(alpha: 0.72)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.1;
          for (var band = 0; band < 3; band++) {
            canvas.save();
            canvas.rotate(band * (math.pi / 3.0));
            canvas.drawOval(
              Rect.fromCenter(center: Offset.zero, width: r * 2.0, height: r * 0.88),
              weaveDark,
            );
            canvas.drawOval(
              Rect.fromCenter(
                center: const Offset(0, -0.7),
                width: r * 1.9,
                height: r * 0.72,
              ),
              weaveLight,
            );
            canvas.restore();
          }
          canvas.restore();
          // Crisp specular highlight bead on upper-left of rattan sphere
          canvas.drawCircle(
            Offset(-r * 0.32, -r * 0.32),
            r * 0.24,
            Paint()..color = Colors.white.withValues(alpha: 0.65),
          );
          canvas.restore();
        } else if (match.sport == PlayerSportActivity.badminton) {
          // HD Tournament Feathered Badminton Shuttlecock (5 fanned goose feathers + red-gold collar + 3D cork!)
          final heading = match.ballVel.distanceSquared > 4.0
              ? math.atan2(match.ballVel.dy, match.ballVel.dx)
              : 0.0;
          final sc = altScale * 1.12;
          canvas.save();
          canvas.translate(visualPos.dx, visualPos.dy);
          canvas.rotate(heading);
          canvas.scale(sc);

          // 5 Layered Fanned Goose Feathers (`-11.5..+1.5`)
          const featherAngles = <double>[-0.36, -0.18, 0.0, 0.18, 0.36];
          for (var f = 0; f < featherAngles.length; f++) {
            final a = featherAngles[f];
            canvas.save();
            canvas.rotate(a);
            final feather = Path()
              ..moveTo(1.2, 0)
              ..quadraticBezierTo(-5.0, -2.2, -11.2, -1.6)
              ..lineTo(-11.2, 1.6)
              ..quadraticBezierTo(-5.0, 2.2, 1.2, 0)
              ..close();
            canvas.drawPath(
              feather,
              Paint()
                ..color = isOnFire
                    ? const Color(0xFFFEF3C7)
                    : (f.isEven
                        ? const Color(0xFFFFFFFF)
                        : const Color(0xFFF1F5F9)),
            );
            canvas.drawPath(
              feather,
              Paint()
                ..color = const Color(0xFF475569).withValues(alpha: 0.65)
                ..style = PaintingStyle.stroke
                ..strokeWidth = 0.75,
            );
            // Center feather quill shaft
            canvas.drawLine(
              const Offset(0.8, 0),
              const Offset(-10.2, 0),
              Paint()
                ..color = const Color(0xFFCBD5E1)
                ..strokeWidth = 0.6,
            );
            canvas.restore();
          }
          // Twin stitched cord rings wrapping the feather skirt
          canvas.drawLine(
            const Offset(-4.0, -3.2),
            const Offset(-4.0, 3.2),
            Paint()
              ..color = const Color(0xFF94A3B8)
              ..strokeWidth = 0.9,
          );
          canvas.drawLine(
            const Offset(-7.2, -4.4),
            const Offset(-7.2, 4.4),
            Paint()
              ..color = const Color(0xFFCBD5E1)
              ..strokeWidth = 0.85,
          );
          // Gold-Crimson Tournament Collar Tape
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              const Rect.fromLTWH(0.2, -2.7, 2.3, 5.4),
              const Radius.circular(0.8),
            ),
            Paint()..color = const Color(0xFFDC2626),
          );
          canvas.drawRect(
            const Rect.fromLTWH(0.2, -2.4, 0.9, 4.8),
            Paint()..color = const Color(0xFFFACC15),
          );
          // Rounded 3D Cork Nose Tip with Specular Glint
          canvas.drawCircle(
            const Offset(3.4, 0),
            3.3,
            Paint()
              ..shader = ui.Gradient.radial(
                const Offset(2.4, -1.1),
                4.2,
                const [
                  Color(0xFFFFFFFF),
                  Color(0xFFF8FAFC),
                  Color(0xFFCBD5E1),
                ],
                const [0.0, 0.55, 1.0],
              ),
          );
          canvas.drawCircle(
            const Offset(3.4, 0),
            3.3,
            Paint()
              ..color = const Color(0xFF1E293B).withValues(alpha: 0.65)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 0.8,
          );
          canvas.restore();
        } else {
          // HD ITTF 3-Star Competition Table Tennis Ball (`r = 5.6 * altScale` with live rotating spin band!)
          final r = 5.6 * altScale;
          canvas.save();
          canvas.translate(visualPos.dx, visualPos.dy);
          // Crisp outer shadow ring for razor visibility on blue & crimson surfaces
          canvas.drawCircle(
            Offset.zero,
            r + 0.9,
            Paint()..color = const Color(0xFF0F172A).withValues(alpha: 0.55),
          );
          // 3D Optic Spherical Shading (bright highlight -> pearl white -> subtle royal-blue table reflection!)
          canvas.drawCircle(
            Offset.zero,
            r,
            Paint()
              ..shader = ui.Gradient.radial(
                Offset(-r * 0.34, -r * 0.34),
                r * 1.45,
                isOnFire
                    ? const [
                        Color(0xFFFFFFFF),
                        Color(0xFFFEF08A),
                        Color(0xFFF97316),
                      ]
                    : const [
                        Color(0xFFFFFFFF),
                        Color(0xFFFFFBEB),
                        Color(0xFFDBEAFE),
                      ],
                const [0.0, 0.55, 1.0],
              ),
          );
          // Live Rotating ITTF 3-Star Spin Equator Stripe (visibly spins faster during Topspin & Curve Spin!)
          canvas.save();
          canvas.clipPath(
            Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: r - 0.3)),
          );
          final spinSpd = isOnFire
              ? 24.0
              : (match.ballIsSpecialShot ? 20.0 : 10.0);
          final spinOffset = math.sin(timeSec * spinSpd) * r * 0.65;
          canvas.drawLine(
            Offset(-r, spinOffset),
            Offset(r, spinOffset * 0.4),
            Paint()
              ..color = (isOnFire
                      ? const Color(0xFFDC2626)
                      : (match.ballIsSpecialShot
                          ? const Color(0xFF059669)
                          : const Color(0xFFF59E0B)))
                  .withValues(alpha: 0.78)
              ..strokeWidth = 1.5,
          );
          canvas.restore();
          // Bright specular dot
          canvas.drawCircle(
            Offset(-r * 0.30, -r * 0.32),
            r * 0.28,
            Paint()..color = Colors.white,
          );
          canvas.restore();
        }
      }

      // 4. Full PixelFX Impact Bursts, Floor Shockwaves, Dash Trails, Dust & Confetti!
      for (final vfx in match.vfxList) {
        _paintPixelVfxBurst(
          canvas,
          vfx,
          cameraRotationRad: cameraRotationRad,
        );
      }

      // 5. Crisp Center-Court Pop-In Banner (always counter-rotated upright in Vertical Match View!)
      if ((match.phase == SportsMatchPhase.countdown ||
              match.phase == SportsMatchPhase.pointScored ||
              match.phase == SportsMatchPhase.finished) &&
          match.pointBannerText.isNotEmpty) {
        final center = match.courtBounds.center;
        final bannerTp = TextPainter(
          text: TextSpan(
            text: match.pointBannerText,
            style: const TextStyle(
              color: Color(0xFFFEF08A),
              fontSize: 13.0,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.0,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        canvas.save();
        canvas.translate(center.dx, center.dy);
        if (cameraRotationRad.abs() > 0.01) {
          canvas.rotate(-cameraRotationRad);
        }
        final pill = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: const Offset(0, -18),
            width: bannerTp.width + 24,
            height: bannerTp.height + 10,
          ),
          const Radius.circular(99),
        );
        canvas.drawRRect(
          pill,
          Paint()..color = const Color(0xDD0F172A),
        );
        canvas.drawRRect(
          pill,
          Paint()
            ..color = const Color(0xFFFACC15)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
        bannerTp.paint(
          canvas,
          Offset(
            pill.center.dx - bannerTp.width / 2,
            pill.center.dy - bannerTp.height / 2,
          ),
        );
        canvas.restore();
      }
    }
  }

  /// Renders a single deterministic `patch-gg/pixelfx` VFX burst (`2px` pixel grid,
  /// 1-2 frame white hero flash, `easeOutQuart` expansion, hard ramp steps, Bayer 4×4
  /// dither fade-out, and `BlendMode.plus` light buffer).
  static void _paintPixelVfxBurst(
    Canvas canvas,
    SportsImpactVfx vfx, {
    double cameraRotationRad = 0.0,
  }) {
    final t = vfx.progress;
    final eased = _easeOutQuart(t);
    final fade = (1.0 - t).clamp(0.0, 1.0);
    final rng = PixelFxRng(vfx.seed);

    if (vfx.kind == SportsVfxKind.jumpRing) {
      // PixelFX Explosive Takeoff Ring + Rising Vertical Wind-Streak Lines (rotates cleanly upright!)
      final ramp = vfx.customRamp ?? (vfx.isPower ? _kRampFire : _kRampCyan);
      canvas.save();
      canvas.translate(vfx.pos.dx, vfx.pos.dy);
      if (cameraRotationRad.abs() > 0.01) {
        canvas.rotate(-cameraRotationRad);
      }
      final rx = 8.0 + eased * (vfx.isPower ? 26.0 : 18.0);
      final ry = rx * 0.42;
      // Expanding glowing floor takeoff ellipse
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2),
        Paint()
          ..color = ramp[2].withValues(alpha: fade * 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = vfx.isPower ? 2.6 : 2.0,
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: rx * 1.45, height: ry * 1.45),
        Paint()
          ..color = const Color(0xFFFFFFFF).withValues(alpha: fade * 0.72)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
      // 4 Upward vertical wind-streak speed risers framing the jumping character!
      for (var w = 0; w < 4; w++) {
        final sx = (w - 1.5) * 10.5;
        final sy = -6.0 - eased * (vfx.isPower ? 36.0 : 24.0) - (w.isEven ? 4.0 : 0.0);
        final streakH = (vfx.isPower ? 12.0 : 8.0) * fade;
        canvas.drawRect(
          Rect.fromLTWH(_snap(sx), _snap(sy), 2.0, math.max(2.0, streakH)),
          Paint()..color = (w == 1 || w == 2 ? Colors.white : ramp[3]).withValues(alpha: fade * 0.88),
        );
      }
      canvas.restore();
      return;
    }

    if (vfx.kind == SportsVfxKind.dashTrail) {
      final ramp = vfx.customRamp ?? _kRampCyan;
      for (var i = 0; i < 6; i++) {
        final offsetX = rng.range(-12.0, 12.0) - vfx.dirX * eased * 18.0;
        final offsetY = rng.range(-12.0, 12.0);
        final sz = fade > 0.5 ? 4.0 : 2.0;
        _drawPx(
          canvas,
          vfx.pos.dx + offsetX,
          vfx.pos.dy + offsetY,
          sz,
          i.isEven ? ramp[2] : ramp[3],
          dither: fade * 0.9,
          glowColor: ramp[2],
          glowAlpha: 0.22 * fade,
        );
      }
      return;
    }

    if (vfx.kind == SportsVfxKind.jumpDust || vfx.kind == SportsVfxKind.landDust) {
      // PixelFX Floor Dust Puffs: lit on top-left, shaded on bottom-right, expanding horizontally
      final isLand = vfx.kind == SportsVfxKind.landDust;
      final count = isLand ? 7 : 5;
      for (var i = 0; i < count; i++) {
        final side = i.isEven ? 1.0 : -1.0;
        final spreadX = side * rng.range(4.0, isLand ? 20.0 : 14.0) * eased;
        final liftY = -rng.range(2.0, isLand ? 9.0 : 7.0) * math.sin(t * math.pi * 0.85);
        final sz = (fade > 0.5 ? 4.0 : 2.0);
        final px = _snap(vfx.pos.dx + spreadX - sz * 0.5);
        final py = _snap(vfx.pos.dy + liftY - sz * 0.5);
        _pxFill.color = _kRampDust[0].withValues(alpha: fade * 0.45);
        canvas.drawRect(Rect.fromLTWH(px, py + 1, sz, sz), _pxFill);
        _pxFill.color = _kRampDust[2].withValues(alpha: fade * 0.72);
        canvas.drawRect(Rect.fromLTWH(px, py, sz, sz), _pxFill);
      }
      return;
    }

    if (vfx.kind == SportsVfxKind.victoryBurst) {
      // Seeded PixelFX Celebration Confetti Fountain + Twinkling Stars!
      for (var i = 0; i < 28; i++) {
        final angle = rng.range(-math.pi * 0.92, -math.pi * 0.08);
        final speed = rng.range(55.0, 145.0);
        final delay = rng.range(0.0, 0.25);
        final localT = ((t - delay) / (1.0 - delay)).clamp(0.0, 1.0);
        if (localT <= 0.0 || localT >= 0.98) continue;
        final dx = math.cos(angle) * speed * localT;
        final dy = math.sin(angle) * speed * localT + 105.0 * localT * localT;
        final flutter = math.sin(localT * 18.0 + i) * 4.0;
        final col = _kConfettiPalette[i % _kConfettiPalette.length];
        final cFade = (1.0 - localT).clamp(0.0, 1.0);
        final w = (i % 3 == 0) ? 4.0 : 2.0;
        final h = (i % 2 == 0) ? 2.0 : 4.0;
        final cx = _snap(vfx.pos.dx + dx + flutter);
        final cy = _snap(vfx.pos.dy - 14 + dy);
        if (_bayerPass(cx, cy, cFade * 1.15)) {
          _pxFill.color = col;
          canvas.drawRect(Rect.fromLTWH(cx, cy, w, h), _pxFill);
        }
      }
      return;
    }

    // Select hard 4-step PixelFX palette ramp (prefer equipped Shop Gear ramp!)
    final isGroundPlane = vfx.kind == SportsVfxKind.tableBounce ||
        vfx.kind == SportsVfxKind.pointScored;
    final ramp = vfx.customRamp ??
        (vfx.kind == SportsVfxKind.powerHit ||
                (vfx.kind == SportsVfxKind.pointScored &&
                    vfx.color == const Color(0xFFFACC15))
            ? _kRampPowerGold
            : (vfx.kind == SportsVfxKind.tableBounce ? _kRampDust : _kRampCyan));

    final cx = _snap(vfx.pos.dx);
    final cy = _snap(vfx.pos.dy);

    // 1. 1-to-2 Frame White Hero Contact Flash (`age < 0.055s`) — PixelFX signature punch!
    if (vfx.age < (vfx.isPower ? 0.065 : 0.042)) {
      final flashSpan = vfx.isPower ? 14.0 : 8.0;
      _pxGlow.color = ramp[2].withValues(alpha: vfx.isPower ? 0.42 : 0.28);
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(cx, cy),
          width: flashSpan * 2.2,
          height: flashSpan * (isGroundPlane ? 1.1 : 2.2),
        ),
        _pxGlow,
      );
      _pxFill.color = const Color(0xFFFFFFFF);
      canvas.drawRect(
        Rect.fromCenter(center: Offset(cx, cy), width: flashSpan * 2.0, height: 2.0),
        _pxFill,
      );
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(cx, cy),
          width: 2.0,
          height: flashSpan * (isGroundPlane ? 0.9 : 2.0),
        ),
        _pxFill,
      );
      canvas.drawRect(
        Rect.fromCenter(center: Offset(cx, cy), width: 6.0, height: 6.0),
        _pxFill,
      );
    }

    // 2. Fast-In Slow-Out (`easeOutQuart`) Quantized Pixel Shockwave Ring
    final maxRx = vfx.kind == SportsVfxKind.tableBounce
        ? 16.0
        : (vfx.isPower ? 32.0 : 18.0);
    final rx = 5.0 + eased * maxRx;
    final ry = isGroundPlane ? rx * 0.44 : rx;
    final ringSteps = vfx.isPower ? 24 : 16;
    final ringCol = t < 0.25 ? ramp[3] : (t < 0.62 ? ramp[2] : ramp[1]);
    for (var i = 0; i < ringSteps; i++) {
      final ang = (i / ringSteps) * math.pi * 2.0;
      final px = _snap(cx + math.cos(ang) * rx);
      final py = _snap(cy + math.sin(ang) * ry);
      if (!_bayerPass(px, py, fade * 1.1)) continue;
      _pxFill.color = ramp[0];
      canvas.drawRect(Rect.fromLTWH(px, py + 2, 2, 2), _pxFill);
      _pxFill.color = ringCol;
      canvas.drawRect(Rect.fromLTWH(px, py, 2, 2), _pxFill);
    }

    // 3. Seeded `PixelFxRng` Directional Sparks & Gravity-Drooping Pixel Debris Bits!
    final sparkCount = vfx.kind == SportsVfxKind.tableBounce
        ? 5
        : (vfx.isPower ? 12 : 7);
    for (var s = 0; s < sparkCount; s++) {
      final baseAngle = isGroundPlane
          ? rng.range(-math.pi * 0.92, -math.pi * 0.08)
          : (vfx.dirX != 0.0
              ? (vfx.dirX > 0 ? 0.0 : math.pi) + rng.range(-1.15, 1.15)
              : rng.range(0.0, math.pi * 2.0));
      final spd = rng.range(vfx.isPower ? 26.0 : 16.0, vfx.isPower ? 64.0 : 38.0);
      final lifeScale = rng.range(0.70, 1.0);
      final st = (t / lifeScale).clamp(0.0, 1.0);
      if (st >= 0.98) continue;
      final se = _easeOutQuart(st);
      final sFade = (1.0 - st).clamp(0.0, 1.0);
      final sx = _snap(cx + math.cos(baseAngle) * spd * se);
      final sy = _snap(cy + math.sin(baseAngle) * spd * se + (isGroundPlane ? 22.0 : 12.0) * st * st);
      final sz = (vfx.isPower && s < 4 && sFade > 0.45) ? 4.0 : 2.0;
      final sCol = st < 0.25 ? const Color(0xFFFFFFFF) : (st < 0.65 ? ramp[2] : ramp[1]);
      _drawPx(
        canvas,
        sx,
        sy,
        sz,
        sCol,
        dither: sFade * 1.1,
        glowColor: vfx.isPower ? ramp[2] : null,
        glowAlpha: vfx.isPower ? 0.22 * sFade : 0.0,
      );
    }

    // 4. Crisp Floating Impact Callout (always counter-rotated upright in Vertical Match View!)
    if (vfx.label.isNotEmpty) {
      final popScale = t < 0.15 ? (0.75 + (t / 0.15) * 0.35) : 1.0;
      final tp = TextPainter(
        text: TextSpan(
          text: vfx.label,
          style: TextStyle(
            color: (t < 0.12 ? const Color(0xFFFFFFFF) : vfx.color)
                .withValues(alpha: fade),
            fontSize: (vfx.isPower ? 11.5 : 9.5) * popScale,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.7,
            shadows: [
              Shadow(
                color: Colors.black.withValues(alpha: fade * 0.95),
                blurRadius: 0,
                offset: const Offset(1.5, 1.5),
              ),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.save();
      canvas.translate(cx, cy);
      if (cameraRotationRad.abs() > 0.01) {
        canvas.rotate(-cameraRotationRad);
      }
      tp.paint(
        canvas,
        Offset(
          -tp.width / 2,
          -18 - eased * 24 - tp.height / 2,
        ),
      );
      canvas.restore();
    }
  }
}
