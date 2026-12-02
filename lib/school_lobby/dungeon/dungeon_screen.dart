import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../../models/portal_models.dart';
import '../lobby_data_service.dart';
import '../school_lobby_avatar.dart';
import '../sovereign_story_data.dart';
import '../spritecast_engine.dart';
import 'dungeon_audio.dart';
import 'dungeon_combat.dart';
import 'dungeon_enemies.dart';
import 'dungeon_enemy_sprites.dart';
import 'dungeon_hud_and_menus.dart';
import 'dungeon_maps.dart';
import 'dungeon_missions.dart';
import 'dungeon_models.dart';
import 'dungeon_physics.dart';
import 'dungeon_pixelfx_vfx.dart';
import 'dungeon_renderer.dart';
import 'dungeon_settings.dart';
import 'dungeon_story.dart';

enum _DungeonShellMode {
  title,
  playing,
  storyScene,
  benchModal,
  mapOverlay,
  settingsModal,
  npcDialogueModal,
  paused,
  loreModal,
  defeated,
  altarVictory,
}

class _NearbyInteraction {
  final String kind; // 'bench' | 'portal' | 'chest' | 'lore' | 'npc'
  final String label;
  final int col;
  final int row;
  final DungeonRoomExit? exit;
  final String? refId;
  final DungeonNpcAllySpec? npc;

  const _NearbyInteraction({
    required this.kind,
    required this.label,
    required this.col,
    required this.row,
    this.exit,
    this.refId,
    this.npc,
  });
}

/// Complete Playable Silksong × Terraria 2D Action-Platformer Story Mode Shell!
///
/// Renders each student's custom **School Lobby character** (`playerLook`) with
/// dungeon-only cape, armor pauldron, and forged weapon (never shown in Virtual School),
/// across all 7 Historical Acts (35 interconnected chambers), 14+ enemy archetypes,
/// Rival Mateo duels, 7 multi-phase Era Bosses, Bahay-Pulungan Bench crafting,
/// Cartographer Fog-of-War Map, ergonomic mobile touch controls, keyboard controls,
/// and Google Sheets cloud save integration.
class SovereignDungeonScreen extends StatefulWidget {
  final UserSession session;
  final String playerNickname;
  final LobbyAvatarLook? playerLook;
  final bool startDirectlyInDungeon;

  const SovereignDungeonScreen({
    super.key,
    required this.session,
    required this.playerNickname,
    this.playerLook,
    this.startDirectlyInDungeon = false,
  });

  @override
  State<SovereignDungeonScreen> createState() => _SovereignDungeonScreenState();
}

class _SovereignDungeonScreenState extends State<SovereignDungeonScreen>
    with SingleTickerProviderStateMixin {
  final FocusNode _focusNode = FocusNode();
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;
  double _worldTimeSec = 0.0;

  // Core Engine Modules
  final DungeonPhysicsEngine _physics = DungeonPhysicsEngine();
  final DungeonCombatEngine _combat = DungeonCombatEngine();
  final DungeonEnemyManager _enemyManager = DungeonEnemyManager();
  final DungeonCameraRig _camera = DungeonCameraRig();
  final DungeonPixelfxVfxManager _pixelfxVfx = DungeonPixelfxVfxManager();
  final DungeonMissionTracker _missionTracker = DungeonMissionTracker();
  final List<DungeonParticle> _particles = <DungeonParticle>[];
  final math.Random _rng = math.Random(1898);

  // Campaign, Settings & Live World State
  _DungeonShellMode _shellMode = _DungeonShellMode.title;
  _DungeonShellMode _returnModeFromSettings = _DungeonShellMode.playing;
  SovereignCampaignSave _campaignSave = const SovereignCampaignSave();
  DungeonProgressSave _progress = const DungeonProgressSave();
  DungeonControlAndSettingsProfile _settings = DungeonControlAndSettingsProfile();
  late DungeonChamberRuntime _chamber;
  late DungeonPlayerPhysicsState _player;

  // Custom Student School Lobby Character Sheet (dungeon-only gear composited on top!)
  LobbyAvatarLook _playerLook = const LobbyAvatarLook();
  ui.Image? _playerAvatarSheet;

  // Decoupled 60 FPS canvas repaint notifier (avoids 60 Hz full-widget-tree setState!)
  final ValueNotifier<int> _canvasRepaintTick = ValueNotifier<int>(0);
  double _hudSyncAccum = 0.0;
  int _lastHudStateSignature = 0;

  // Context UI State
  _NearbyInteraction? _nearbyInteract;
  Offset? _highlightedGrapple;
  DungeonLoreTabletSpec? _activeLoreTablet;
  DungeonNpcAllySpec? _activeNpc;
  bool _justRescuedActiveNpc = false;
  DungeonStorySceneSpec? _activeStoryScene;
  VoidCallback? _onStorySceneComplete;
  String? _waystoneChamberId;
  int? _waystoneCol;
  int? _waystoneRow;
  String? _toastMessage;
  double _toastTimer = 0.0;

  // Permanent 20% Death Commodity Loss Readout (persisted immediately on HP == 0!)
  int _lastDeathLostShards = 0;
  int _lastDeathLostElixirs = 0;
  int _trapDartSeq = 1;
  bool _hasPlayerActedSinceBoot = false;
  bool _bootstrapComplete = false;
  String _lastPreloadedSheetSig = '';

  // Unscaled-Time Milestone Celebration Banner (`craft-game-floors` Celebration Floor!)
  int _milestoneSeq = 0;
  String? _milestoneTitle;
  String? _milestoneSubtitle;
  Color _milestoneColor = const Color(0xFFFEE761);
  IconData _milestoneIcon = Icons.auto_awesome_rounded;

  // Cinematic Silksong-Style Boss Arena Intro Title Banner State
  static const double _kBossIntroDuration = 2.2;
  String? _bossIntroEraTag;
  String? _bossIntroTitle;
  String? _bossIntroSubtitle;
  double _bossIntroTimer = 0.0;

  // Unified Keyboard + Mobile Touch Input State
  final Set<LogicalKeyboardKey> _heldKeys = <LogicalKeyboardKey>{};
  double _touchMoveX = 0.0;
  double _touchMoveY = 0.0;
  bool _touchJumpHeld = false;
  bool _touchBindHeld = false;

  // One-shot buffered edge inputs consumed on next simulation frame
  bool _queuedJumpPress = false;
  bool _queuedJumpRelease = false;
  bool _queuedDashPress = false;
  bool _queuedSlashPress = false;
  bool _queuedSkillPress = false;
  bool _queuedGrapplePress = false;
  bool _queuedInteractPress = false;

  @override
  void initState() {
    super.initState();
    // Lock Story Mode cleanly into Landscape so 6 sculpted touch controls + 352x198 canvas have full room!
    unawaited(
      SystemChrome.setPreferredOrientations(const <DeviceOrientation>[
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]),
    );
    _shellMode = widget.startDirectlyInDungeon
        ? _DungeonShellMode.playing
        : _DungeonShellMode.title;
    _playerLook = widget.playerLook ?? const LobbyAvatarLook();

    // Initialize default Act I chamber immediately so first frame never stalls
    _loadChamber(
      chamberId: _progress.checkpointChamberId,
      spawnCol: _progress.checkpointCol,
      spawnRow: _progress.checkpointRow,
      restoreFullVitals: true,
    );

    _ticker = createTicker(_onTick)..start();
    _bootstrapAsyncState();
  }

  Future<void> _bootstrapAsyncState() async {
    // 1. Load persisted Story Mode, Dungeon Save & Custom Controls/Audio Profile immediately!
    final loadedCampaign = await SovereignCampaignSave.load(widget.session.id);
    final loadedSettings =
        await DungeonControlAndSettingsProfile.load(widget.session.id);
    DungeonAudioService.instance.applyVolumes(
      musicVolume: loadedSettings.musicVolume,
      sfxVolume: loadedSettings.sfxVolume,
    );
    if (!mounted) return;
    setState(() {
      _campaignSave = loadedCampaign;
      _progress = loadedCampaign.dungeonProgress;
      _missionTracker.hydrateFromSave(_progress);
      _settings = loadedSettings;
      // Avoid snapping the player back if they already started moving under `startDirectlyInDungeon`
      final shouldReloadChamber = !_hasPlayerActedSinceBoot ||
          _shellMode == _DungeonShellMode.title;
      if (shouldReloadChamber) {
        _loadChamber(
          chamberId: _progress.checkpointChamberId,
          spawnCol: _progress.checkpointCol,
          spawnRow: _progress.checkpointRow,
          restoreFullVitals: true,
        );
      } else {
        _player.maxResolveHp = _progress.effectiveMaxResolveMasks;
        _player.maxCivicSilk = _progress.effectiveMaxSilk;
      }
    });
    _syncAmbientBgmState();
    _bootstrapComplete = true;

    // 2. Lazily preload only core VFX + active Act/chamber sheets (reduces peak VRAM from ~55 MB to ~15-24 MB)
    await _preloadSheetsForChamber(_chamber.spec);
    try {
      final look = widget.playerLook ??
          await AvatarSpriteCache.instance.loadSavedLook(
            widget.session.id,
            isFaculty: widget.session.isFaculty,
          );
      final sheet = await AvatarSpriteCache.instance.resolveLookSpriteSheet(look);
      if (mounted) {
        setState(() {
          _playerLook = look;
          _playerAvatarSheet = sheet;
        });
      }
    } catch (_) {
      // Headless unit tests or missing asset bundles cleanly fall back to procedural hero
    }
  }

  /// Resolves heavy situational VFX sheets actually needed by [spec] so unused
  /// 3–8 MB sheets (`waystone_beam`, `ambush_seal`, `aura_rally`, `boss_phase`, etc.)
  /// are only decoded in rooms that use them and evicted when leaving.
  Set<String> _computeExtraVfxKeysForChamber(DungeonChamberSpec spec) {
    final keys = <String>{};
    var hasWaystoneOrBench = spec.isBenchSanctuary;
    var hasAmbush = spec.ambushWaves.isNotEmpty;
    var hasUnlockable = spec.ambushWaves.isNotEmpty;
    var hasFlameVent = false;

    for (final row in spec.asciiGrid) {
      if (!hasWaystoneOrBench && (row.contains('W') || row.contains('B'))) {
        hasWaystoneOrBench = true;
      }
      if (!hasAmbush && row.contains('A')) {
        hasAmbush = true;
      }
      if (!hasUnlockable &&
          (row.contains('S') ||
              row.contains('!') ||
              row.contains('_') ||
              row.contains('D') ||
              row.contains('%') ||
              row.contains('&') ||
              row.contains('?'))) {
        hasUnlockable = true;
      }
      if (!hasFlameVent && row.contains('E')) {
        hasFlameVent = true;
      }
    }

    final archetypes = <String>{
      for (final s in spec.enemySpawns) s.archetypeId,
      for (final w in spec.ambushWaves)
        for (final s in w.spawns) s.archetypeId,
    };
    final isBossRoom = spec.isBossArena || spec.bossId != null;

    if (hasWaystoneOrBench) keys.add('waystone_beam');
    if (hasAmbush) keys.add('ambush_seal');
    if (archetypes.contains('tercio_banner_guard')) keys.add('aura_rally');
    if (isBossRoom) keys.add('boss_phase');
    if (isBossRoom ||
        archetypes.contains('spanish_cannon') ||
        archetypes.contains('bunker_mortar') ||
        archetypes.contains('crypt_grenadier')) {
      keys.add('explosion_cannon');
    }
    if (hasUnlockable) keys.add('rune_unlock');
    if (_progress.unlockedSkills.contains(DungeonSilkSkillId.sovereignSunburst)) {
      keys.add('sunburst');
    }
    if (hasFlameVent) keys.add('trap_flame_vent');
    return keys;
  }

  Future<void> _preloadSheetsForChamber(DungeonChamberSpec spec) async {
    final extra = _computeExtraVfxKeysForChamber(spec);
    final sortedExtra = extra.toList()..sort();
    final sig = '${spec.actNumber}|${sortedExtra.join(',')}';
    if (sig == _lastPreloadedSheetSig) return;
    _lastPreloadedSheetSig = sig;
    try {
      await DungeonPixelfxSheetCache.instance.preloadForAct(
        spec.actNumber,
        extraVfxKeys: extra,
      );
      if (mounted) setState(() {});
    } catch (_) {}
  }

  @override
  void dispose() {
    DungeonWorldPainter.invalidateStaticChamberCache();
    DungeonPixelfxSheetCache.instance.disposeAll();
    DungeonAudioService.instance.stopBgm();
    // Restore full portrait + landscape rotation upon leaving Story Mode
    unawaited(
      SystemChrome.setPreferredOrientations(const <DeviceOrientation>[
        DeviceOrientation.portraitUp,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]),
    );
    _canvasRepaintTick.dispose();
    _ticker.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _setShellMode(_DungeonShellMode next) {
    _shellMode = next;
    _syncAmbientBgmState();
  }

  void _syncAmbientBgmState() {
    final isBossFight = _shellMode != _DungeonShellMode.title &&
        _enemyManager.activeBoss != null;
    DungeonAudioService.instance.syncDungeonBgm(
      actNumber: _chamber.spec.actNumber,
      isTitleOrSanctuary:
          _shellMode == _DungeonShellMode.title || _chamber.spec.isBenchSanctuary,
      isBossOrRivalActive: isBossFight,
      isFinaleVictory: _shellMode == _DungeonShellMode.altarVictory,
    );
    DungeonAudioService.instance.setBgmDucked(
      _shellMode != _DungeonShellMode.playing &&
          _shellMode != _DungeonShellMode.title,
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  CHAMBER LOADING, TRANSITIONS & SAVE PERSISTENCE
  // ═══════════════════════════════════════════════════════════════════════════

  void _loadChamber({
    required String chamberId,
    required int spawnCol,
    required int spawnRow,
    bool restoreFullVitals = false,
    bool triggerStoryBeat = false,
  }) {
    final spec = lookupDungeonChamber(chamberId);
    final bossAlreadyDefeated =
        spec.bossId != null && _progress.defeatedBossIds.contains(spec.bossId);
    _chamber = DungeonChamberRuntime(
      spec,
      alreadyBrokenKeys: <String>{
        ..._progress.brokenSecretKeys,
        ..._progress.clearedBreakableKeys,
      },
      roomGateUnlocked: _progress.unlockedGateChamberIds.contains(spec.id),
      bossDefeatedInRoom: bossAlreadyDefeated,
      ambushCleared: _progress.clearedAmbushChamberIds.contains(spec.id),
    );

    final maxResolve = _progress.effectiveMaxResolveMasks;
    final maxSilk = _progress.effectiveMaxSilk;
    final prevHp = restoreFullVitals
        ? maxResolve
        : ((_shellMode == _DungeonShellMode.playing)
            ? _player.resolveHp.clamp(1, maxResolve)
            : maxResolve);
    final prevSilk = restoreFullVitals
        ? maxSilk * 0.5
        : _player.civicSilk.clamp(0.0, maxSilk);

    // Safe floor-snapping spawn guard so legacy saves from older chamber sizes never spawn mid-air or inside stone!
    var safeCol = spawnCol.clamp(1, spec.cols - 2);
    var safeRow = spawnRow.clamp(1, spec.rows - 3);
    final atTile = spec.tileAt(safeCol, safeRow);
    final belowTile = spec.tileAt(safeCol, safeRow + 1);
    if (atTile.isFullSolid ||
        atTile.isHazard ||
        (!belowTile.isFullSolid && belowTile != DungeonTileType.oneWayBridge)) {
      safeCol = spec.defaultSpawnCol;
      safeRow = spec.defaultSpawnRow;
    }

    _player = DungeonPlayerPhysicsState(
      x: safeCol * kDungeonTileSize + 2.0,
      y: (safeRow + 1) * kDungeonTileSize - 15.0,
      facing: 1,
      isGrounded: true,
      resolveHp: prevHp,
      maxResolveHp: maxResolve,
      civicSilk: prevSilk,
      maxCivicSilk: maxSilk,
    );

    _combat.resetRoomCombat();
    _particles.clear();
    _pixelfxVfx.clear();

    _enemyManager.spawnForChamber(
      spec,
      bossAlreadyDefeated: bossAlreadyDefeated,
      defeatedIds: _progress.defeatedBossIds,
    );
    _camera.snapTo(_player, spec);

    // Trigger Silksong-style Boss Arena Intro Title Banner on undefeated Boss / Rival chamber!
    final liveBoss = _enemyManager.activeBoss;
    if (liveBoss != null) {
      final act = actSpecForNumber(spec.actNumber);
      _bossIntroEraTag = liveBoss.archetype.isRival
          ? 'RIVAL DUEL • ${act.eraYear.toUpperCase()}'
          : 'ACT ${act.actNumber} ERA BOSS • ${act.eraYear.toUpperCase()}';
      _bossIntroTitle = liveBoss.archetype.displayName.toUpperCase();
      _bossIntroSubtitle = liveBoss.archetype.subtitle.toUpperCase();
      _bossIntroTimer = _kBossIntroDuration;
    } else {
      _bossIntroTimer = 0.0;
      _bossIntroTitle = null;
      _bossIntroSubtitle = null;
      _bossIntroEraTag = null;
    }

    if (!_progress.discoveredChamberIds.contains(spec.id)) {
      _progress = _progress.copyWith(
        discoveredChamberIds: <String>{..._progress.discoveredChamberIds, spec.id},
      );
      unawaited(_persistProgress());
    }

    if (triggerStoryBeat) {
      final beatId = (spec.id == 'act1_c1_shore' &&
              !_progress.completedStoryBeatIds.contains('story_prologue'))
          ? 'story_prologue'
          : spec.entryStorySceneId;
      if (beatId != null) {
        _playStoryScene(beatId);
      }
    }
    _syncAmbientBgmState();
    if (_bootstrapComplete) {
      unawaited(_preloadSheetsForChamber(spec));
    }
  }

  /// Launches an interactive portrait cutscene once per story beat ID.
  void _playStoryScene(String sceneId, {VoidCallback? onComplete}) {
    final scene = storySceneById(sceneId);
    if (scene == null || _progress.completedStoryBeatIds.contains(scene.id)) {
      onComplete?.call();
      return;
    }
    _heldKeys.clear();
    _touchMoveX = 0.0;
    _touchMoveY = 0.0;
    _touchJumpHeld = false;
    _touchBindHeld = false;
    _activeStoryScene = scene;
    _onStorySceneComplete = onComplete;
    _setShellMode(_DungeonShellMode.storyScene);
  }

  void _finishActiveStoryScene() {
    final completed = _activeStoryScene;
    final callback = _onStorySceneComplete;
    _activeStoryScene = null;
    _onStorySceneComplete = null;
    if (completed != null &&
        !_progress.completedStoryBeatIds.contains(completed.id)) {
      _progress = _progress.copyWith(
        completedStoryBeatIds: <String>{
          ..._progress.completedStoryBeatIds,
          completed.id,
        },
      );
      unawaited(_persistProgress());
    }
    setState(() {
      _setShellMode(_DungeonShellMode.playing);
      callback?.call();
    });
  }

  Future<void> _persistProgress() async {
    final highestAct = _progress.discoveredChamberIds.fold<int>(
      _campaignSave.currentActNumber,
      (acc, cid) => math.max(acc, lookupDungeonChamber(cid).actNumber),
    );
    _campaignSave = _campaignSave.copyWith(
      currentActNumber: highestAct,
      defeatedEntityIds: <String>{
        ..._campaignSave.defeatedEntityIds,
        ..._progress.defeatedBossIds,
      },
      completedAltarEnding: _campaignSave.completedAltarEnding ||
          _progress.defeatedBossIds.contains('boss_sovereign_guardian'),
      dungeonProgress: _progress,
    );
    await _campaignSave.persist(widget.session.id);
    // Sync XP & bundled SovereignCampaignSave (including dungeonProgress) to cloud!
    try {
      await LobbyDataService.instance.awardDungeonXp(0);
    } catch (_) {}
  }

  void _showToast(String msg, {double duration = 2.4}) {
    _toastMessage = msg;
    _toastTimer = duration;
  }

  void _triggerMilestone({
    required String title,
    required String subtitle,
    Color accentColor = const Color(0xFFFEE761),
    IconData icon = Icons.auto_awesome_rounded,
  }) {
    _milestoneSeq++;
    _milestoneTitle = title;
    _milestoneSubtitle = subtitle;
    _milestoneColor = accentColor;
    _milestoneIcon = icon;
  }

  /// Grants Hero XP toward progressive Character Skills (Lv 2..5) and triggers
  /// an unscaled-time Milestone Celebration banner whenever Alon levels up!
  void _awardHeroXp(int xpAmount) {
    if (xpAmount <= 0) return;
    final res = _progress.grantHeroXp(xpAmount);
    _progress = res.progress;
    if (res.leveledUp) {
      DungeonAudioService.instance.play(DungeonSfxCue.victoryFanfare);
      _pixelfxVfx.spawnWaystoneBeam(
        x: _player.centerX,
        y: _player.bottom,
        groundY: _player.bottom,
      );
      if (res.newlyUnlockedSkills.isNotEmpty) {
        final sk = res.newlyUnlockedSkills.last;
        _triggerMilestone(
          title: 'LEVEL ${_progress.heroLevel} — ${sk.name.toUpperCase()}!',
          subtitle: '${sk.description} (${sk.controlsHint})',
          accentColor: sk.badgeColor,
          icon: Icons.bolt_rounded,
        );
      } else {
        _triggerMilestone(
          title: 'HERO LEVEL ${_progress.heroLevel}!',
          subtitle: 'Your Sovereign resolve & combat mastery grow stronger!',
          accentColor: const Color(0xFFFEE761),
          icon: Icons.workspace_premium_rounded,
        );
      }
      unawaited(_persistProgress());
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  60 FPS FIXED-TIMESTEP GAME LOOP
  // ═══════════════════════════════════════════════════════════════════════════

  void _onTick(Duration elapsed) {
    if (_lastTick == Duration.zero) {
      _lastTick = elapsed;
      return;
    }
    final rawDt = ((elapsed - _lastTick).inMicroseconds / 1000000.0).clamp(0.0, 0.05);
    _lastTick = elapsed;

    if (_shellMode != _DungeonShellMode.playing) return;

    _worldTimeSec += rawDt;
    if (_toastTimer > 0.0) {
      _toastTimer = math.max(0.0, _toastTimer - rawDt);
      if (_toastTimer <= 0.0) _toastMessage = null;
    }
    if (_bossIntroTimer > 0.0) {
      _bossIntroTimer = math.max(0.0, _bossIntroTimer - rawDt);
      if (_bossIntroTimer <= 0.0) _bossIntroTitle = null;
    }

    // 1. Sample unified Keyboard + Mobile Touch Input
    final input = _consumeCurrentFrameInput();
    if (input.moveX.abs() > 0.1 ||
        input.jumpJustPressed ||
        input.dashJustPressed ||
        input.slashJustPressed ||
        input.skillJustPressed) {
      _hasPlayerActedSinceBoot = true;
    }

    // 2. Apply Hit-Stop freeze scale (respects player's Comfort toggle!)
    final simDt = _settings.hitStopEnabled
        ? _combat.hitStop.applyToDt(rawDt)
        : rawDt;

    // 3. Step Fixed-Timestep 2D Platformer Physics (with Progressive Character Skills & Active Traps!)
    final physEvents = _physics.step(
      dt: simDt,
      player: _player,
      chamber: _chamber,
      input: input,
      hasDoubleJumpCharm: _progress.hasCharmEquipped('double_pogo_boots'),
      hasDoubleJumpSkill: _progress.hasCharacterSkill(DungeonCharacterSkillId.doubleJump),
      hasAirDashSkill: _progress.hasCharacterSkill(DungeonCharacterSkillId.jumpDash),
      hasMeteorLandingSkill:
          _progress.hasCharacterSkill(DungeonCharacterSkillId.jumpMeteorLanding),
      hasMagnetCharm: _progress.hasCharmEquipped('magnet_shard'),
      hasStalwartWardCharm: _progress.hasCharmEquipped('charter_ward'),
      worldTimeSec: _worldTimeSec,
    );
    _handlePhysicsEvents(physEvents);

    // 4. Step 4-Way Combat, Silk Skills, Projectiles & Breakables
    final combatEvents = _combat.step(
      dt: simDt,
      player: _player,
      chamber: _chamber,
      input: input,
      progress: _progress,
      physicsEngine: _physics,
      targets: _enemyManager.aliveCombatTargets,
    );

    // 5. Step All 14 Enemy Archetypes, Rival Mateo & 7 Multi-Phase Era Bosses
    final enemyEvents = _enemyManager.step(
      dt: simDt,
      player: _player,
      chamber: _chamber,
      combat: _combat,
      progress: _progress,
      combatEventsOut: combatEvents,
    );
    _handleCombatEvents(combatEvents);
    _handleEnemyEvents(enemyEvents);

    // 6. Update Grapple Highlight, Nearby Interactable Prompt, Particles & Camera
    _highlightedGrapple = _physics.findBestGrappleAnchor(_player, _chamber, input);
    _nearbyInteract = _detectNearbyInteraction();
    if (input.interactJustPressed && _nearbyInteract != null) {
      _executeInteraction(_nearbyInteract!);
    }

    _stepParticles(rawDt);
    _pixelfxVfx.step(rawDt);
    _camera.update(dt: rawDt, player: _player, spec: _chamber.spec);

    // 6b. Lock-In Trial of Resolve Ambush Arena (Chamber 4 multi-wave encounters)
    _stepAmbushArena();

    // 6c. Trigger Pre-Boss Story Cutscene when stepping into the Boss Arena threshold
    if (_chamber.spec.isBossArena &&
        _chamber.spec.bossId != null &&
        _enemyManager.activeBoss != null &&
        _player.centerX >= 74.0 * kDungeonTileSize) {
      final preSceneId = 'story_pre_${_chamber.spec.bossId!}';
      if (!_progress.completedStoryBeatIds.contains(preSceneId) &&
          storySceneById(preSceneId) != null) {
        _playStoryScene(preSceneId);
        if (mounted) setState(() {});
        return;
      }
    }

    // 7. Check Player Defeat -> Permanently remove 20% of Shards & Elixirs & persist immediately!
    if (_player.resolveHp <= 0 && _shellMode == _DungeonShellMode.playing) {
      final penalty = _progress.applyDeathCommodityPenalty();
      _progress = penalty.progress;
      _lastDeathLostShards = penalty.lostShards;
      _lastDeathLostElixirs = penalty.lostElixirs;
      unawaited(_persistProgress());
      DungeonAudioService.instance.play(DungeonSfxCue.playerHurt);
      _setShellMode(_DungeonShellMode.defeated);
      if (mounted) setState(() {});
      return;
    }

    // 8. Decoupled 60 FPS Canvas Repaint + smart HUD-only setState (~12 Hz or on state change!)
    _canvasRepaintTick.value++;
    _hudSyncAccum += rawDt;
    final bossHp = _enemyManager.activeBoss?.hp ?? -1;
    final bossStagger = (_enemyManager.activeBoss?.staggerAccum ?? 0.0).round();
    final hudSig = Object.hash(
      _shellMode,
      _player.resolveHp,
      _player.civicSilk.round(),
      _progress.archipelagoShards,
      _progress.elixirCount,
      _progress.heroLevel,
      _progress.equippedWeaponId,
      _nearbyInteract?.label,
      _toastMessage,
      _bossIntroTitle,
      _milestoneSeq,
      _enemyManager.activeCounterBreakPrompt?.bossId,
      _chamber.ambushActive,
      _chamber.ambushWaveIndex,
      (_chamber.timedGateTimer * 5.0).round(),
      bossHp,
      bossStagger,
      _highlightedGrapple != null,
      _player.dashCooldownTimer > 0.0,
      _combat.isChannelingBind,
    );
    final animatingHudOverlay =
        _bossIntroTimer > 0.0 || _chamber.timedGateTimer > 0.0;
    if (mounted &&
        (hudSig != _lastHudStateSignature ||
            (animatingHudOverlay && _hudSyncAccum >= 0.08))) {
      _lastHudStateSignature = hudSig;
      _hudSyncAccum = 0.0;
      setState(() {});
    }
  }

  void _stepAmbushArena() {
    if (_chamber.spec.ambushWaves.isEmpty || _chamber.ambushCleared) return;
    const minArenaX = 66.0 * kDungeonTileSize;
    const maxArenaX = 120.0 * kDungeonTileSize;

    if (!_chamber.ambushActive) {
      if (_player.centerX >= 76.0 * kDungeonTileSize &&
          _player.centerX <= 116.0 * kDungeonTileSize) {
        _chamber.ambushActive = true;
        _chamber.ambushWaveIndex = 0;
        _enemyManager.spawnAdditionalWave(
          _chamber.spec.ambushWaves[0].spawns,
          actNumber: _chamber.spec.actNumber,
        );
        DungeonAudioService.instance.play(DungeonSfxCue.bossTelegraphHorn);
        _pixelfxVfx.spawnAmbushSeal(x: _player.centerX, y: _player.centerY);
        _camera.addShake(3.5 * _settings.screenShakeScale);
        _showToast(
          'TRIAL OF RESOLVE • WAVE 1/${_chamber.spec.ambushWaves.length}!',
          duration: 2.6,
        );
      }
      return;
    }

    // Clamp player inside energy barriers while Trial of Resolve is active
    if (_player.x < minArenaX) {
      _player.x = minArenaX;
      if (_player.vx < 0) _player.vx = 0;
    } else if (_player.right > maxArenaX) {
      _player.x = maxArenaX - _player.width;
      if (_player.vx > 0) _player.vx = 0;
    }

    final anyAmbushAlive = _enemyManager.enemies
        .any((e) => e.isAlive && e.id.contains('_amb_'));
    if (!anyAmbushAlive) {
      _chamber.ambushWaveIndex++;
      if (_chamber.ambushWaveIndex < _chamber.spec.ambushWaves.length) {
        _enemyManager.spawnAdditionalWave(
          _chamber.spec.ambushWaves[_chamber.ambushWaveIndex].spawns,
          actNumber: _chamber.spec.actNumber,
        );
        DungeonAudioService.instance.play(DungeonSfxCue.bossTelegraphHorn);
        _camera.addShake(3.0 * _settings.screenShakeScale);
        _showToast(
          'TRIAL OF RESOLVE • WAVE ${_chamber.ambushWaveIndex + 1}/${_chamber.spec.ambushWaves.length}!',
          duration: 2.4,
        );
      } else {
        _chamber.ambushActive = false;
        _chamber.ambushCleared = true;
        _progress = _progress.copyWith(
          archipelagoShards: _progress.archipelagoShards + 40,
          clearedAmbushChamberIds: <String>{
            ..._progress.clearedAmbushChamberIds,
            _chamber.spec.id,
          },
        );
        DungeonAudioService.instance.play(DungeonSfxCue.victoryFanfare);
        _emitBurst(_player.centerX, _player.centerY, SpriteCastPalette.endesga32[11], count: 18);
        _pixelfxVfx.spawnRuneUnlock(x: _player.centerX, y: _player.centerY);
        _awardHeroXp(55);
        _showToast('TRIAL OF RESOLVE CONQUERED! +40 SHARDS & +55 HERO XP!', duration: 3.2);
        unawaited(_persistProgress());
      }
    }
  }

  bool _isBoundActionHeld(String action) {
    for (final k in _heldKeys) {
      if (_settings.matchesKey(action, k)) return true;
    }
    return false;
  }

  DungeonPlayerInput _consumeCurrentFrameInput() {
    var mx = _touchMoveX;
    var my = _touchMoveY;
    if (_isBoundActionHeld(DungeonBindAction.moveLeft)) {
      mx = -1.0;
    } else if (_isBoundActionHeld(DungeonBindAction.moveRight)) {
      mx = 1.0;
    }
    if (_isBoundActionHeld(DungeonBindAction.moveUp)) {
      my = -1.0;
    } else if (_isBoundActionHeld(DungeonBindAction.moveDown)) {
      my = 1.0;
    }

    final jumpHeld = _touchJumpHeld ||
        _isBoundActionHeld(DungeonBindAction.jump) ||
        _heldKeys.contains(LogicalKeyboardKey.keyZ);
    final healHeld = _touchBindHeld ||
        _isBoundActionHeld(DungeonBindAction.bind) ||
        _heldKeys.contains(LogicalKeyboardKey.keyQ);

    final snapshot = DungeonPlayerInput(
      moveX: mx,
      moveY: my,
      jumpHeld: jumpHeld,
      jumpJustPressed: _queuedJumpPress,
      jumpJustReleased: _queuedJumpRelease,
      dashJustPressed: _queuedDashPress,
      slashJustPressed: _queuedSlashPress,
      skillJustPressed: _queuedSkillPress,
      grappleJustPressed: _queuedGrapplePress,
      healHeld: healHeld,
      interactJustPressed: _queuedInteractPress,
    );

    _queuedJumpPress = false;
    _queuedJumpRelease = false;
    _queuedDashPress = false;
    _queuedSlashPress = false;
    _queuedSkillPress = false;
    _queuedGrapplePress = false;
    _queuedInteractPress = false;
    return snapshot;
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  EVENT HANDLERS (SFX, PARTICLES, LOOT, BOSS SEALS & CLOUD REWARDS)
  // ═══════════════════════════════════════════════════════════════════════════

  void _handlePhysicsEvents(List<DungeonPhysicsEvent> events) {
    for (final ev in events) {
      switch (ev.kind) {
        case DungeonPhysicsEventKind.jumped:
        case DungeonPhysicsEventKind.doubleJumped:
          DungeonAudioService.instance.play(DungeonSfxCue.jump);
          _emitBurst(ev.x, ev.y, SpriteCastPalette.endesga32[2], count: 5);
          break;
        case DungeonPhysicsEventKind.wallJumped:
          DungeonAudioService.instance.play(DungeonSfxCue.wallJump);
          _emitBurst(ev.x, ev.y, SpriteCastPalette.endesga32[20], count: 6);
          break;
        case DungeonPhysicsEventKind.landed:
          DungeonAudioService.instance.play(DungeonSfxCue.land);
          _emitBurst(ev.x, ev.y, SpriteCastPalette.endesga32[2], count: 4);
          _pixelfxVfx.spawnFloorShockwave(
            x: ev.x,
            groundY: ev.y,
            color: SpriteCastPalette.endesga32[2],
            maxRadiusX: 14.0,
          );
          break;
        case DungeonPhysicsEventKind.hardLanded:
          DungeonAudioService.instance.play(DungeonSfxCue.land);
          _camera.addShake(2.8 * _settings.screenShakeScale);
          _emitBurst(ev.x, ev.y, SpriteCastPalette.endesga32[2], count: 9);
          _pixelfxVfx.spawnFloorShockwave(
            x: ev.x,
            groundY: ev.y,
            color: SpriteCastPalette.endesga32[10],
            maxRadiusX: 28.0,
          );
          break;
        case DungeonPhysicsEventKind.footstepDust:
          _emitBurst(ev.x, ev.y, SpriteCastPalette.endesga32[2], count: 2);
          break;
        case DungeonPhysicsEventKind.meteorLanded:
          DungeonAudioService.instance.play(DungeonSfxCue.crateShatter);
          DungeonAudioService.instance.play(DungeonSfxCue.slashFinisher);
          if (_settings.hapticsEnabled) {
            HapticFeedback.heavyImpact();
          }
          _camera.addShake(6.4 * _settings.screenShakeScale);
          _pixelfxVfx.spawnSlamQuake(
            x: ev.x,
            y: ev.y,
            groundY: ev.y,
            color: SpriteCastPalette.endesga32[9],
          );
          final meteorEvs = <DungeonCombatEvent>[];
          _combat.triggerMeteorLandingImpact(
            player: _player,
            chamber: _chamber,
            progress: _progress,
            targets: _enemyManager.aliveCombatTargets,
            events: meteorEvs,
          );
          _handleCombatEvents(meteorEvs);
          break;
        case DungeonPhysicsEventKind.trapDartFired:
          DungeonAudioService.instance.play(DungeonSfxCue.slashLight);
          final dir = ev.amount >= 0 ? 1 : -1;
          _combat.projectiles.add(
            DungeonProjectile(
              id: 'trap_dart_${_trapDartSeq++}',
              isPlayerOwned: false,
              deflectable: true,
              x: ev.x,
              y: ev.y,
              vx: dir * 155.0,
              vy: 0.0,
              radius: 3.5,
              damage: 1,
              color: SpriteCastPalette.endesga32[8],
              remainingLifeSec: 2.2,
            ),
          );
          break;
        case DungeonPhysicsEventKind.dashed:
          DungeonAudioService.instance.play(DungeonSfxCue.silkDash);
          _emitBurst(ev.x, ev.y, SpriteCastPalette.endesga32[18], count: 8);
          break;
        case DungeonPhysicsEventKind.pogoBounced:
          DungeonAudioService.instance.play(DungeonSfxCue.pogoBounce);
          _emitBurst(ev.x, ev.y, SpriteCastPalette.endesga32[11], count: 7);
          _pixelfxVfx.spawnFloorShockwave(
            x: ev.x,
            groundY: ev.y,
            color: SpriteCastPalette.endesga32[11],
            maxRadiusX: 20.0,
          );
          break;
        case DungeonPhysicsEventKind.grappleStarted:
          DungeonAudioService.instance.play(DungeonSfxCue.grappleZip);
          break;
        case DungeonPhysicsEventKind.grappleReleased:
          break;
        case DungeonPhysicsEventKind.hazardHit:
          DungeonAudioService.instance.play(DungeonSfxCue.playerHurt);
          _camera.addShake(4.2 * _settings.screenShakeScale);
          _emitBurst(ev.x, ev.y, SpriteCastPalette.endesga32[8], count: 9);
          break;
        case DungeonPhysicsEventKind.crumbleCollapsed:
          DungeonAudioService.instance.play(DungeonSfxCue.crateShatter);
          _emitBurst(ev.x, ev.y, SpriteCastPalette.woodMid, count: 6);
          break;
        case DungeonPhysicsEventKind.lootCollected:
          DungeonAudioService.instance.play(DungeonSfxCue.lootPickup);
          Color burstColor = SpriteCastPalette.endesga32[11];
          if (ev.lootKind == DungeonLootKind.archipelagoShard && ev.amount > 0) {
            _progress = _progress.copyWith(
              archipelagoShards: _progress.archipelagoShards + ev.amount,
            );
          } else if (ev.lootKind == DungeonLootKind.resolveOrb) {
            burstColor = SpriteCastPalette.endesga32[12];
            _combat.floatingNumbers.add(
              FloatingCombatNumber(
                text: '+${math.max(1, ev.amount)} HP',
                color: burstColor,
                x: ev.x,
                y: ev.y - 6.0,
              ),
            );
          } else if (ev.lootKind == DungeonLootKind.silkMote) {
            burstColor = SpriteCastPalette.endesga32[18];
            _combat.floatingNumbers.add(
              FloatingCombatNumber(
                text: '+${ev.amount} SILK',
                color: burstColor,
                x: ev.x,
                y: ev.y - 6.0,
              ),
            );
          }
          _player.pickupPopTimer = 0.14;
          _emitBurst(ev.x, ev.y, burstColor, count: 6);
          _pixelfxVfx.spawnPickupGlint(x: ev.x, y: ev.y, color: burstColor);
          break;
        case DungeonPhysicsEventKind.waystoneLit:
          DungeonAudioService.instance.play(DungeonSfxCue.silkBindHeal);
          _waystoneChamberId = _chamber.spec.id;
          _waystoneCol = (ev.x / kDungeonTileSize).floor();
          _waystoneRow = (ev.y / kDungeonTileSize).floor();
          _emitBurst(ev.x, ev.y, SpriteCastPalette.endesga32[18], count: 14);
          _pixelfxVfx.spawnWaystoneBeam(
            x: ev.x,
            y: ev.y,
            groundY: ev.y,
          );
          _showToast('WAYSTONE LIT — MID-CHAMBER CHECKPOINT SAVED!', duration: 2.6);
          break;
        case DungeonPhysicsEventKind.plateGateUnlocked:
          DungeonAudioService.instance.play(DungeonSfxCue.gateUnlock);
          _camera.addShake(2.6 * _settings.screenShakeScale);
          _emitBurst(ev.x, ev.y, SpriteCastPalette.endesga32[18], count: 14);
          _pixelfxVfx.spawnRuneUnlock(x: ev.x, y: ev.y);
          _awardHeroXp(30);
          _showToast('COUNTERWEIGHT PLATE TRIGGERED — VAULT UNLOCKED!', duration: 2.8);
          break;
        case DungeonPhysicsEventKind.timedGateClosed:
          DungeonAudioService.instance.play(DungeonSfxCue.shieldClang);
          _showToast('TIMED GATE SEALED — STRIKE THE BRASS BELL AGAIN!', duration: 2.2);
          break;
      }
    }
  }

  void _handleCombatEvents(List<DungeonCombatEvent> events) {
    for (final ev in events) {
      if (ev.shakeIntensity > 0.0) {
        _camera.addShake(ev.shakeIntensity * _settings.screenShakeScale);
      }
      switch (ev.kind) {
        case DungeonCombatEventKind.slashSwung:
          DungeonAudioService.instance.play(
            ev.value >= 2 ? DungeonSfxCue.slashFinisher : DungeonSfxCue.slashLight,
          );
          final latestSlash = _combat.activeSlashes.isNotEmpty
              ? _combat.activeSlashes.last
              : null;
          _pixelfxVfx.spawnSlashArc(
            x: ev.x,
            y: ev.y,
            facing: _player.facing,
            isFinisher: ev.value >= 2,
            sheetKey: latestSlash?.pixelfxSheetKey ?? 'sword_slash',
            groundY: _player.bottom,
            glowColor: latestSlash?.arcColor ?? _progress.bladeTier.slashArcColor,
          );
          break;
        case DungeonCombatEventKind.enemyHit:
          DungeonAudioService.instance.play(DungeonSfxCue.enemyHit);
          _emitBurst(ev.x, ev.y, SpriteCastPalette.endesga32[11], count: 7);
          _pixelfxVfx.spawnHitImpact(
            x: ev.x,
            y: ev.y,
            color: _progress.bladeTier.slashArcColor,
            isCritOrKill: ev.value >= 26,
          );
          break;
        case DungeonCombatEventKind.enemyBlockedByShield:
          DungeonAudioService.instance.play(DungeonSfxCue.shieldClang);
          _emitBurst(ev.x, ev.y, SpriteCastPalette.endesga32[20], count: 6);
          _pixelfxVfx.spawnHitImpact(
            x: ev.x,
            y: ev.y,
            color: SpriteCastPalette.endesga32[20],
          );
          break;
        case DungeonCombatEventKind.enemyDefeated:
          DungeonAudioService.instance.play(DungeonSfxCue.enemyHit);
          _emitBurst(ev.x, ev.y, SpriteCastPalette.endesga32[9], count: 12);
          _pixelfxVfx.spawnHitImpact(
            x: ev.x,
            y: ev.y,
            color: SpriteCastPalette.endesga32[11],
            isCritOrKill: true,
          );
          _pixelfxVfx.spawnDebrisShatter(
            x: ev.x,
            y: ev.y,
            color: SpriteCastPalette.endesga32[9],
            shadeColor: SpriteCastPalette.endesga32[7],
            count: 7,
          );
          final missionUpdate = _missionTracker.recordEnemyDefeated(
            actNumber: _chamber.spec.actNumber,
            progress: _progress,
          );
          _progress = missionUpdate.progress;
          if (missionUpdate.completedMission != null) {
            final m = missionUpdate.completedMission!;
            DungeonAudioService.instance.play(DungeonSfxCue.victoryFanfare);
            _awardHeroXp(45);
            _triggerMilestone(
              title: 'MISSION COMPLETE!',
              subtitle: m.completionToast,
              accentColor: const Color(0xFF63C74D),
              icon: Icons.flag_rounded,
            );
            _showToast(m.completionToast, duration: 3.6);
            unawaited(_persistProgress());
            unawaited(LobbyDataService.instance.awardDungeonXp(m.rewardXp));
          }
          break;
        case DungeonCombatEventKind.skillCast:
          DungeonAudioService.instance.play(DungeonSfxCue.skillCast);
          _emitBurst(ev.x, ev.y, SpriteCastPalette.endesga32[18], count: 10);
          _pixelfxVfx.spawnFloorShockwave(
            x: ev.x,
            groundY: _player.bottom,
            color: SpriteCastPalette.endesga32[18],
            maxRadiusX: 34.0,
          );
          break;
        case DungeonCombatEventKind.parrySuccess:
          DungeonAudioService.instance.play(DungeonSfxCue.parryGoldenClang);
          if (_settings.hapticsEnabled) {
            HapticFeedback.heavyImpact();
          }
          _emitBurst(ev.x, ev.y, SpriteCastPalette.endesga32[11], count: 14);
          _pixelfxVfx.spawnGoldenParry(
            x: ev.x,
            y: ev.y,
            groundY: _player.bottom,
          );
          break;
        case DungeonCombatEventKind.bindStarted:
          _emitBurst(ev.x, ev.y, SpriteCastPalette.endesga32[12], count: 5);
          break;
        case DungeonCombatEventKind.bindCompleted:
          DungeonAudioService.instance.play(DungeonSfxCue.silkBindHeal);
          _emitBurst(ev.x, ev.y, SpriteCastPalette.endesga32[12], count: 12);
          _pixelfxVfx.spawnFloorShockwave(
            x: ev.x,
            groundY: _player.bottom,
            color: SpriteCastPalette.endesga32[12],
            maxRadiusX: 28.0,
          );
          break;
        case DungeonCombatEventKind.bindInterrupted:
          break;
        case DungeonCombatEventKind.projectileDeflected:
          DungeonAudioService.instance.play(DungeonSfxCue.projectileDeflect);
          _emitBurst(ev.x, ev.y, SpriteCastPalette.endesga32[18], count: 8);
          _pixelfxVfx.spawnGoldenParry(x: ev.x, y: ev.y);
          break;
        case DungeonCombatEventKind.playerDamaged:
          DungeonAudioService.instance.play(DungeonSfxCue.playerHurt);
          if (_settings.hapticsEnabled) {
            HapticFeedback.mediumImpact();
          }
          _emitBurst(ev.x, ev.y, SpriteCastPalette.endesga32[8], count: 10);
          _pixelfxVfx.spawnHitImpact(
            x: ev.x,
            y: ev.y,
            color: SpriteCastPalette.endesga32[8],
            isCritOrKill: true,
          );
          break;
        case DungeonCombatEventKind.crateBroken:
          DungeonAudioService.instance.play(DungeonSfxCue.crateShatter);
          _emitBurst(ev.x, ev.y, SpriteCastPalette.woodLight, count: 8);
          _pixelfxVfx.spawnDebrisShatter(
            x: ev.x,
            y: ev.y,
            color: SpriteCastPalette.woodLight,
            shadeColor: SpriteCastPalette.woodDark,
            count: 9,
          );
          if (ev.tileKey != null) {
            final normalizedKey = ev.tileKey!.contains(':')
                ? ev.tileKey!
                : '${_chamber.spec.id}:${ev.tileKey}';
            _progress = _progress.copyWith(
              clearedBreakableKeys: <String>{
                ..._progress.clearedBreakableKeys,
                normalizedKey,
              },
            );
            unawaited(_persistProgress());
          }
          break;
        case DungeonCombatEventKind.crystalMined:
          DungeonAudioService.instance.play(DungeonSfxCue.crystalMine);
          _emitBurst(ev.x, ev.y, SpriteCastPalette.endesga32[18], count: 8);
          _pixelfxVfx.spawnDebrisShatter(
            x: ev.x,
            y: ev.y,
            color: SpriteCastPalette.endesga32[18],
            shadeColor: SpriteCastPalette.endesga32[16],
            count: 8,
          );
          if (ev.tileKey != null) {
            final coordKey = ev.tileKey!.contains(':')
                ? ev.tileKey!.substring(ev.tileKey!.indexOf(':') + 1)
                : ev.tileKey!;
            final br = _chamber.breakables[coordKey];
            if (br != null && br.brokenOrTriggered) {
              final normalizedKey = ev.tileKey!.contains(':')
                  ? ev.tileKey!
                  : '${_chamber.spec.id}:${ev.tileKey}';
              _progress = _progress.copyWith(
                clearedBreakableKeys: <String>{
                  ..._progress.clearedBreakableKeys,
                  normalizedKey,
                },
              );
              unawaited(_persistProgress());
            }
          }
          break;
        case DungeonCombatEventKind.secretWallBroken:
          if (ev.value > 0) {
            DungeonAudioService.instance.play(DungeonSfxCue.secretDiscovered);
            _emitBurst(ev.x, ev.y, SpriteCastPalette.endesga32[11], count: 14);
            _pixelfxVfx.spawnHitImpact(
              x: ev.x,
              y: ev.y,
              color: SpriteCastPalette.endesga32[11],
              isCritOrKill: true,
            );
            _pixelfxVfx.spawnDebrisShatter(
              x: ev.x,
              y: ev.y,
              color: SpriteCastPalette.endesga32[22],
              shadeColor: SpriteCastPalette.endesga32[24],
              count: 12,
            );
            _showToast('SECRET PASSAGE DISCOVERED!');
          }
          if (ev.tileKey != null) {
            // `dungeon_combat.dart` already formats `tileKey` as `${chamber.spec.id}:col_row`
            final normalizedKey = ev.tileKey!.contains(':')
                ? ev.tileKey!
                : '${_chamber.spec.id}:${ev.tileKey}';
            _progress = _progress.copyWith(
              brokenSecretKeys: <String>{
                ..._progress.brokenSecretKeys,
                normalizedKey,
              },
            );
            if (ev.value > 0) {
              unawaited(_persistProgress());
            }
          }
          break;
        case DungeonCombatEventKind.gateUnlocked:
          DungeonAudioService.instance.play(DungeonSfxCue.gateUnlock);
          _pixelfxVfx.spawnRuneUnlock(x: ev.x, y: ev.y);
          _showToast('CHARTER GATE UNLOCKED!');
          _progress = _progress.copyWith(
            unlockedGateChamberIds: <String>{
              ..._progress.unlockedGateChamberIds,
              _chamber.spec.id,
            },
          );
          unawaited(_persistProgress());
          break;
        case DungeonCombatEventKind.pogoLanternStruck:
          DungeonAudioService.instance.play(DungeonSfxCue.pogoBounce);
          _emitBurst(ev.x, ev.y, SpriteCastPalette.endesga32[11], count: 7);
          break;
        case DungeonCombatEventKind.timedGateOpened:
          DungeonAudioService.instance.play(DungeonSfxCue.gateUnlock);
          _pixelfxVfx.spawnRuneUnlock(x: ev.x, y: ev.y);
          _camera.addShake(2.2 * _settings.screenShakeScale);
          _emitBurst(ev.x, ev.y, SpriteCastPalette.endesga32[11], count: 14);
          _showToast('BRASS BELL RUNG — SPRINT THROUGH THE TIMED GATE! (11s)', duration: 2.6);
          break;
      }
    }
  }

  void _handleEnemyEvents(List<DungeonEnemyEvent> events) {
    for (final ev in events) {
      if (ev.sfx != null) DungeonAudioService.instance.play(ev.sfx!);
      if (ev.shakeIntensity > 0.0) {
        _camera.addShake(ev.shakeIntensity * _settings.screenShakeScale);
      }
      if (ev.vfxKey != null) {
        _pixelfxVfx.spawnVfxByKey(
          ev.vfxKey!,
          ev.x,
          ev.y,
          groundY: ev.y + 8.0,
        );
      }

      if (ev.kind == DungeonEnemyEventKind.enemyDefeated) {
        final arch = lookupDungeonArchetype(ev.archetypeId);
        _awardHeroXp(ev.isFirstClear ? (arch?.xpReward ?? 24) : 6);
        if (ev.isFirstClear && ev.entityId.isNotEmpty) {
          final spawnKey = '${_chamber.spec.id}:${ev.entityId}';
          if (!_progress.clearedEnemySpawnKeys.contains(spawnKey)) {
            _progress = _progress.copyWith(
              clearedEnemySpawnKeys: <String>{
                ..._progress.clearedEnemySpawnKeys,
                spawnKey,
              },
            );
            unawaited(_persistProgress());
          }
        }
      } else if (ev.kind == DungeonEnemyEventKind.enemyAttacked &&
          ev.vfxKey == null &&
          ev.shakeIntensity >= 2.2) {
        _pixelfxVfx.spawnFloorShockwave(
          x: ev.x,
          groundY: ev.y + 8.0,
          color: SpriteCastPalette.endesga32[9],
          maxRadiusX: 38.0,
        );
      } else if (ev.kind == DungeonEnemyEventKind.bossPhaseChanged &&
          ev.message != null) {
        _showToast(ev.message!, duration: 2.2);
        _emitBurst(ev.x, ev.y, SpriteCastPalette.endesga32[9], count: 16);
        if (ev.vfxKey == null) {
          _pixelfxVfx.spawnBossPhaseBurst(x: ev.x, y: ev.y, groundY: ev.y + 12.0);
        }
      } else if (ev.kind == DungeonEnemyEventKind.bossStaggered) {
        _showToast('STAGGERED! TAP THE CONSTITUTIONAL COUNTER-BREAK!', duration: 3.4);
        _emitBurst(ev.x, ev.y, SpriteCastPalette.endesga32[11], count: 16);
        _pixelfxVfx.spawnGoldenParry(x: ev.x, y: ev.y, groundY: ev.y + 12.0);
      } else if (ev.kind == DungeonEnemyEventKind.counterBreakSucceeded) {
        _pixelfxVfx.spawnHitImpact(
          x: ev.x,
          y: ev.y,
          color: SpriteCastPalette.endesga32[11],
          isCritOrKill: true,
        );
        _pixelfxVfx.spawnFloorShockwave(
          x: ev.x,
          groundY: ev.y + 12.0,
          color: SpriteCastPalette.endesga32[18],
          maxRadiusX: 52.0,
        );
      } else if (ev.kind == DungeonEnemyEventKind.bossDefeated) {
        _emitBurst(ev.x, ev.y, SpriteCastPalette.endesga32[11], count: 24);
        _pixelfxVfx.spawnGoldenParry(x: ev.x, y: ev.y, groundY: ev.y + 12.0);
        _pixelfxVfx.spawnDebrisShatter(
          x: ev.x,
          y: ev.y,
          color: SpriteCastPalette.endesga32[11],
          shadeColor: SpriteCastPalette.endesga32[10],
          count: 14,
        );
        unawaited(_onBossVanquished(ev));
      }
    }
  }

  Future<void> _onBossVanquished(DungeonEnemyEvent ev) async {
    final bossId = ev.archetypeId;
    final act = actSpecForNumber(_chamber.spec.actNumber);
    final isActEraBoss = act.bossId == bossId;

    // Rival Mateo encounters track defeat by spawn entityId (`a2_c4_rival_mateo`, `a5_c4_mateo_bunker`)
    // so defeating Mateo in Act II neither awards Act II's Charter Seal prematurely nor skips his Act V rematch!
    if (!isActEraBoss) {
      final nextDefeated = <String>{..._progress.defeatedBossIds, ev.entityId};
      _progress = _progress.copyWith(defeatedBossIds: nextDefeated);
      await _persistProgress();
      try {
        await LobbyDataService.instance.awardDungeonXp(95);
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _showToast('RIVAL MATEO BESTED! +95 PORTAL XP!', duration: 3.4);
      });
      return;
    }

    final nextSkills = Set<DungeonSilkSkillId>.from(_progress.unlockedSkills);
    String skillBanner = '';
    if (act.unlockedSkillOnClear != null) {
      if (nextSkills.add(act.unlockedSkillOnClear!)) {
        skillBanner =
            ' • UNLOCKED ${silkSkillSpecFor(act.unlockedSkillOnClear!).name.toUpperCase()}!';
      }
    }

    final nextDefeated = <String>{..._progress.defeatedBossIds, bossId};
    _progress = _progress.copyWith(
      defeatedBossIds: nextDefeated,
      unlockedSkills: nextSkills,
    );
    _awardHeroXp(160);
    _triggerMilestone(
      title: 'CHARTER SEAL EARNED!',
      subtitle: '${act.charterSealName}$skillBanner',
      accentColor: const Color(0xFFFEE761),
      icon: Icons.workspace_premium_rounded,
    );
    await _persistProgress();

    // Award Charter Seal Portal XP & Badge!
    final totalEraSeals = kDungeonActWorlds
        .where((a) => nextDefeated.contains(a.bossId))
        .length;
    final clearedFinalBoss = bossId == 'boss_sovereign_guardian';

    try {
      await LobbyDataService.instance.awardSovereignCharterSealReward(
        sealId: 'act${act.actNumber}_seal',
        sealName: act.charterSealName,
        sealIcon: clearedFinalBoss ? '👑' : '⚖️',
        sealColor: 0xFFFEAE34,
        totalSealsEarned: totalEraSeals,
        completedAllSevenAltar: clearedFinalBoss,
      );
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _showToast('${act.charterSealName.toUpperCase()} EARNED!$skillBanner', duration: 3.8);
      final postSceneId = 'story_post_$bossId';
      if (!_progress.completedStoryBeatIds.contains(postSceneId) &&
          storySceneById(postSceneId) != null) {
        _playStoryScene(
          postSceneId,
          onComplete: clearedFinalBoss
              ? () => _setShellMode(_DungeonShellMode.altarVictory)
              : null,
        );
      } else if (clearedFinalBoss) {
        _setShellMode(_DungeonShellMode.altarVictory);
      }
    });
  }

  void _emitBurst(double x, double y, Color color, {int count = 6}) {
    if (_particles.length > 90) {
      _particles.removeRange(0, math.min(count, _particles.length));
    }
    for (var i = 0; i < count; i++) {
      final angle = _rng.nextDouble() * math.pi * 2.0;
      final spd = 28.0 + _rng.nextDouble() * 88.0;
      _particles.add(
        DungeonParticle(
          x: x,
          y: y,
          vx: math.cos(angle) * spd,
          vy: math.sin(angle) * spd - 24.0,
          size: 1.8 + _rng.nextDouble() * 1.8,
          color: color,
          lifeSec: 0.25 + _rng.nextDouble() * 0.28,
        ),
      );
    }
  }

  void _stepParticles(double dt) {
    for (var i = _particles.length - 1; i >= 0; i--) {
      final p = _particles[i];
      p.ageSec += dt;
      if (p.isExpired) {
        _particles.removeAt(i);
        continue;
      }
      p.vy += 320.0 * p.gravityScale * dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  INTERACTABLES: BENCH, PORTAL, CHEST & SALIGANG TALA LORE TABLET
  // ═══════════════════════════════════════════════════════════════════════════

  _NearbyInteraction? _detectNearbyInteraction() {
    final pCol = (_player.centerX / kDungeonTileSize).floor();
    final pRow = (_player.centerY / kDungeonTileSize).floor();

    // 1. Check Room Exits first (portals 'P')
    for (final ex in _chamber.spec.exits) {
      if ((ex.col - pCol).abs() <= 1 && (ex.row - pRow).abs() <= 2) {
        final bossBlocking = ex.requiresBossDefeat &&
            _chamber.spec.bossId != null &&
            !_progress.defeatedBossIds.contains(_chamber.spec.bossId);
        return _NearbyInteraction(
          kind: 'portal',
          label: bossBlocking ? 'DEFEAT BOSS TO UNLOCK' : ex.label,
          col: ex.col,
          row: ex.row,
          exit: ex,
        );
      }
    }

    // 1.5 Check Friendly Filipino NPCs & Captive Citizens in the chamber!
    for (final npc in npcsForChamber(_chamber.spec.id)) {
      if ((npc.col - pCol).abs() <= 2 && (npc.row - pRow).abs() <= 2) {
        final isCaptiveBound = npc.role == DungeonNpcRole.captiveCitizen &&
            !_progress.rescuedNpcIds.contains(npc.id);
        return _NearbyInteraction(
          kind: 'npc',
          label: isCaptiveBound
              ? 'RESCUE ${npc.name.toUpperCase()}'
              : 'SPEAK TO ${npc.name.toUpperCase()}',
          col: npc.col,
          row: npc.row,
          npc: npc,
        );
      }
    }

    // 2. Scan nearby tiles for Campfire Bench ('B'), Chest ('K'), or Lore Tablet ('L')
    for (var r = pRow - 1; r <= pRow + 1; r++) {
      for (var c = pCol - 1; c <= pCol + 1; c++) {
        final t = _chamber.effectiveTileAt(c, r);
        if (t == DungeonTileType.campfireBench) {
          return _NearbyInteraction(
            kind: 'bench',
            label: 'REST & FORGE AT BENCH',
            col: c,
            row: r,
          );
        }
        if (t == DungeonTileType.treasureChest) {
          final chestKey = '${_chamber.spec.id}:${c}_$r';
          if (!_progress.openedChestIds.contains(chestKey)) {
            return _NearbyInteraction(
              kind: 'chest',
              label: 'OPEN RELIC CHEST',
              col: c,
              row: r,
              refId: chestKey,
            );
          }
        }
        if (t == DungeonTileType.loreTablet) {
          final loreId = _chamber.spec.loreIdAt(c, r);
          if (loreId != null) {
            return _NearbyInteraction(
              kind: 'lore',
              label: 'READ SALIGANG TALA',
              col: c,
              row: r,
              refId: loreId,
            );
          }
        }
      }
    }
    return null;
  }

  void _executeInteraction(_NearbyInteraction inter) {
    switch (inter.kind) {
      case 'bench':
        DungeonAudioService.instance.play(DungeonSfxCue.silkBindHeal);
        _player.resolveHp = _progress.effectiveMaxResolveMasks;
        _player.maxResolveHp = _progress.effectiveMaxResolveMasks;
        _player.civicSilk = _progress.effectiveMaxSilk;
        _player.maxCivicSilk = _progress.effectiveMaxSilk;
        _progress = _progress.copyWith(
          checkpointChamberId: _chamber.spec.id,
          checkpointCol: inter.col,
          checkpointRow: inter.row,
        );
        unawaited(_persistProgress());
        setState(() => _setShellMode(_DungeonShellMode.benchModal));
        break;

      case 'portal':
        final ex = inter.exit;
        if (ex == null) return;
        if (ex.requiresBossDefeat &&
            _chamber.spec.bossId != null &&
            !_progress.defeatedBossIds.contains(_chamber.spec.bossId)) {
          DungeonAudioService.instance.play(DungeonSfxCue.shieldClang);
          _showToast('Vanquish the Era Boss to open this portal!');
          return;
        }
        DungeonAudioService.instance.play(DungeonSfxCue.gateUnlock);
        _loadChamber(
          chamberId: ex.targetRoomId,
          spawnCol: ex.targetSpawnCol,
          spawnRow: ex.targetSpawnRow,
          triggerStoryBeat: true,
        );
        _showToast(_chamber.spec.title, duration: 2.0);
        setState(() {});
        break;

      case 'chest':
        final chestKey = inter.refId;
        if (chestKey == null || _progress.openedChestIds.contains(chestKey)) return;
        final rewardId = _chamber.spec.chestRewardIdAt(inter.col, inter.row);
        final reward = rewardId != null ? kDungeonChestRewards[rewardId] : null;
        final nextCharms = Set<String>.from(_progress.unlockedCharmIds);
        if (reward?.unlockCharmId != null) nextCharms.add(reward!.unlockCharmId!);
        _progress = _progress.copyWith(
          archipelagoShards: _progress.archipelagoShards + (reward?.shards ?? 35),
          unlockedCharmIds: nextCharms,
          bonusMaxResolveMasks: math.min(
            4,
            _progress.bonusMaxResolveMasks +
                ((reward?.grantsResolveMaskShard ?? false) ? 1 : 0),
          ),
          bonusMaxSilk: math.min(
            60,
            _progress.bonusMaxSilk +
                ((reward?.grantsSilkSpoolBoost ?? false) ? 15 : 0),
          ),
          elixirCount: math.min(
            DungeonBenchLogic.kMaxElixirs,
            _progress.elixirCount + (reward?.bonusElixirs ?? 0),
          ),
          openedChestIds: <String>{..._progress.openedChestIds, chestKey},
        );
        _player.maxResolveHp = _progress.effectiveMaxResolveMasks;
        _player.maxCivicSilk = _progress.effectiveMaxSilk;
        DungeonAudioService.instance.play(DungeonSfxCue.victoryFanfare);
        _emitBurst(
          inter.col * kDungeonTileSize + 8,
          inter.row * kDungeonTileSize + 8,
          SpriteCastPalette.endesga32[11],
          count: 16,
        );
        _showToast(reward != null ? '${reward.title}: ${reward.description}' : '+35 Shards!', duration: 3.4);
        unawaited(_persistProgress());
        break;

      case 'lore':
        final lore = inter.refId != null ? kDungeonLoreTablets[inter.refId] : null;
        if (lore != null) {
          DungeonAudioService.instance.play(DungeonSfxCue.secretDiscovered);
          if (!_progress.discoveredLoreIds.contains(lore.id)) {
            _progress = _progress.copyWith(
              discoveredLoreIds: <String>{
                ..._progress.discoveredLoreIds,
                lore.id,
              },
            );
            unawaited(_persistProgress());
          }
          setState(() {
            _activeLoreTablet = lore;
            _setShellMode(_DungeonShellMode.loreModal);
          });
        }
        break;

      case 'npc':
        final npc = inter.npc;
        if (npc == null) return;
        final res = _missionTracker.interactWithNpc(
          npc: npc,
          progress: _progress,
        );
        _progress = res.progress;
        if (res.newlyRescued) {
          DungeonAudioService.instance.play(DungeonSfxCue.victoryFanfare);
          _emitBurst(
            npc.worldCenterX,
            npc.worldBottomY - 8.0,
            SpriteCastPalette.endesga32[12],
            count: 16,
          );
          _pixelfxVfx.spawnGoldenParry(
            x: npc.worldCenterX,
            y: npc.worldBottomY - 8.0,
            groundY: npc.worldBottomY,
          );
          unawaited(_persistProgress());
        } else {
          DungeonAudioService.instance.play(DungeonSfxCue.lootPickup);
        }
        if (res.completedMission != null) {
          final m = res.completedMission!;
          _showToast(m.completionToast, duration: 3.6);
          unawaited(_persistProgress());
          unawaited(LobbyDataService.instance.awardDungeonXp(m.rewardXp));
        }
        setState(() {
          _activeNpc = npc;
          _justRescuedActiveNpc = res.newlyRescued;
          _setShellMode(_DungeonShellMode.npcDialogueModal);
        });
        break;
    }
  }

  void _drinkResolveElixir() {
    if (_progress.elixirCount <= 0 || _player.resolveHp >= _player.maxResolveHp) {
      return;
    }
    DungeonAudioService.instance.play(DungeonSfxCue.silkBindHeal);
    setState(() {
      _progress = _progress.copyWith(elixirCount: _progress.elixirCount - 1);
      _player.resolveHp = math.min(_player.maxResolveHp, _player.resolveHp + 3);
      _emitBurst(_player.centerX, _player.centerY, SpriteCastPalette.endesga32[12], count: 12);
      _showToast('ELIXIR RESTORED +3 RESOLVE!', duration: 1.6);
    });
    unawaited(_persistProgress());
  }

  void _handleKeyEvent(KeyEvent event) {
    final key = event.logicalKey;
    if (event is KeyDownEvent) {
      final wasHeld = _heldKeys.contains(key);
      _heldKeys.add(key);
      if (wasHeld) return;

      if (key == LogicalKeyboardKey.escape) {
        // Strictly guard Escape so it NEVER bypasses `defeated` (double 20% death penalty!),
        // `title`, `storyScene`, or `altarVictory`!
        switch (_shellMode) {
          case _DungeonShellMode.playing:
            setState(() => _setShellMode(_DungeonShellMode.paused));
            break;
          case _DungeonShellMode.paused:
          case _DungeonShellMode.benchModal:
          case _DungeonShellMode.mapOverlay:
          case _DungeonShellMode.loreModal:
          case _DungeonShellMode.npcDialogueModal:
            setState(() => _setShellMode(_DungeonShellMode.playing));
            break;
          case _DungeonShellMode.settingsModal:
            setState(() => _setShellMode(_returnModeFromSettings));
            break;
          case _DungeonShellMode.title:
          case _DungeonShellMode.defeated:
          case _DungeonShellMode.storyScene:
          case _DungeonShellMode.altarVictory:
            break;
        }
        return;
      }
      if (_settings.matchesKey(DungeonBindAction.openMap, key) &&
          (_shellMode == _DungeonShellMode.playing ||
              _shellMode == _DungeonShellMode.mapOverlay)) {
        setState(() {
          _setShellMode(
            _shellMode == _DungeonShellMode.mapOverlay
                ? _DungeonShellMode.playing
                : _DungeonShellMode.mapOverlay,
          );
        });
        return;
      }
      if (_shellMode != _DungeonShellMode.playing) return;

      if (_settings.matchesKey(DungeonBindAction.jump, key) ||
          key == LogicalKeyboardKey.keyZ) {
        _queuedJumpPress = true;
      } else if (_settings.matchesKey(DungeonBindAction.dash, key) ||
          key == LogicalKeyboardKey.keyC) {
        _queuedDashPress = true;
      } else if (_settings.matchesKey(DungeonBindAction.slash, key) ||
          key == LogicalKeyboardKey.keyX) {
        _queuedSlashPress = true;
      } else if (_settings.matchesKey(DungeonBindAction.skill, key) ||
          key == LogicalKeyboardKey.keyV) {
        _queuedSkillPress = true;
      } else if (_settings.matchesKey(DungeonBindAction.hook, key) ||
          key == LogicalKeyboardKey.keyF) {
        _queuedGrapplePress = true;
      } else if (_settings.matchesKey(DungeonBindAction.interact, key)) {
        _queuedInteractPress = true;
      }
    } else if (event is KeyUpEvent) {
      _heldKeys.remove(key);
      if (_settings.matchesKey(DungeonBindAction.jump, key) ||
          key == LogicalKeyboardKey.keyZ) {
        _queuedJumpRelease = true;
      }
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  UI SHELL BUILDER
  // ═══════════════════════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    final counterBreak = _enemyManager.activeCounterBreakPrompt;

    return KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: Scaffold(
        backgroundColor: SpriteCastPalette.ink,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // 1. Live 352×198 Pixel-Perfect Dungeon Canvas (Decoupled 60 FPS Repaint!)
            if (_shellMode != _DungeonShellMode.title)
              RepaintBoundary(
                child: CustomPaint(
                  size: Size.infinite,
                  painter: DungeonWorldPainter(
                    repaint: _canvasRepaintTick,
                    chamber: _chamber,
                    player: _player,
                    combat: _combat,
                    progress: _progress,
                    camera: _camera,
                    worldTimeSec: _worldTimeSec,
                    worldTimeGetter: () => _worldTimeSec,
                    entitiesGetter: () => _enemyManager.buildRenderSpecs(),
                    particles: _particles,
                    grappleAnchorGetter: () => _highlightedGrapple,
                    playerAvatarSheet: _playerAvatarSheet,
                    pixelfxVfx: _pixelfxVfx,
                    highGlowQuality: _settings.highGlowQuality,
                  ),
                ),
              ),

            // 1b. Cinematic Silksong-Style Boss Arena Intro Title Banner!
            if (_shellMode == _DungeonShellMode.playing &&
                _bossIntroTitle != null &&
                _bossIntroTimer > 0.0)
              IgnorePointer(
                child: DungeonBossIntroBanner(
                  eraTag: _bossIntroEraTag ?? 'ERA BOSS ENCOUNTER',
                  bossTitle: _bossIntroTitle!,
                  bossSubtitle: _bossIntroSubtitle ?? '',
                  remainingSec: _bossIntroTimer,
                  totalSec: _kBossIntroDuration,
                ),
              ),

            // 2. Title & Act Select Screen
            if (_shellMode == _DungeonShellMode.title) _buildTitleOverlay(),

            // 3. Diegetic Top HUD + Mission Tracker + Active Boss Bar + Puzzle/Ambush Pills
            if (_shellMode == _DungeonShellMode.playing)
              Align(
                alignment: Alignment.topCenter,
                child: DungeonDiegeticHud(
                  player: _player,
                  progress: _progress,
                  chamber: _chamber.spec,
                  activeBoss: _enemyManager.activeBoss,
                  timedGateRemainingSec: _chamber.timedGateTimer,
                  ambushBannerText: _chamber.ambushActive
                      ? 'TRIAL OF RESOLVE • WAVE ${_chamber.ambushWaveIndex + 1}/${_chamber.spec.ambushWaves.length}'
                      : null,
                  missionStatusText: _missionTracker.buildHudStatusLine(
                    _chamber.spec.actNumber,
                    _progress,
                  ),
                  onOpenMap: () => setState(
                    () => _setShellMode(_DungeonShellMode.mapOverlay),
                  ),
                  onOpenSettings: () => setState(() {
                    _returnModeFromSettings = _DungeonShellMode.playing;
                    _setShellMode(_DungeonShellMode.settingsModal);
                  }),
                  onTogglePause: () => setState(
                    () => _setShellMode(_DungeonShellMode.paused),
                  ),
                  onUseElixir: _drinkResolveElixir,
                ),
              ),

            // 4. Toast Banner (Secrets, Seals, Chamber Names)
            if (_shellMode == _DungeonShellMode.playing && _toastMessage != null)
              Positioned(
                top: 96,
                left: 16,
                right: 16,
                child: IgnorePointer(
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: SpriteCastPalette.ink.withValues(alpha: 0.90),
                        border: Border.all(
                          color: SpriteCastPalette.endesga32[11],
                          width: 1.4,
                        ),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        _toastMessage!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFFFEE761),
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

            // 5. Staggered Constitutional Counter-Break 1-Tap Overlay!
            if (_shellMode == _DungeonShellMode.playing && counterBreak != null)
              Positioned(
                left: 0,
                right: 0,
                bottom: 138,
                child: Center(
                  child: DungeonCounterBreakOverlay(
                    prompt: counterBreak,
                    onChooseOption: (idx) {
                      final ev = _enemyManager.resolveCounterBreak(
                        chosenOptionIndex: idx,
                        player: _player,
                        combat: _combat,
                        progress: _progress,
                      );
                      if (ev != null) {
                        _handleEnemyEvents(<DungeonEnemyEvent>[ev]);
                        if (ev.kind == DungeonEnemyEventKind.counterBreakSucceeded &&
                            !_progress.counterBreakXpClaimedBossIds
                                .contains(ev.archetypeId)) {
                          _progress = _progress.copyWith(
                            counterBreakXpClaimedBossIds: <String>{
                              ..._progress.counterBreakXpClaimedBossIds,
                              ev.archetypeId,
                            },
                          );
                          unawaited(_persistProgress());
                          unawaited(LobbyDataService.instance.awardDungeonXp(75));
                        }
                      }
                      setState(() {});
                    },
                  ),
                ),
              ),

            // 5b. Interactive Story Cutscene & Character Portrait Dialogue Modal!
            if (_shellMode == _DungeonShellMode.storyScene &&
                _activeStoryScene != null)
              DungeonStoryOverlayModal(
                key: ValueKey<String>(_activeStoryScene!.id),
                scene: _activeStoryScene!,
                heroNickname: widget.playerNickname,
                onComplete: _finishActiveStoryScene,
              ),

            // 6. Ergonomic Mobile Touch Controls (Left D-Pad + Right Silksong Arc)
            if (_shellMode == _DungeonShellMode.playing)
              _buildMobileTouchControls(),

            // 7. Bahay-Pulungan Bench Sanctuary Modal
            if (_shellMode == _DungeonShellMode.benchModal)
              DungeonBenchSanctuaryModal(
                initialProgress: _progress,
                currentChamberId: _chamber.spec.id,
                currentActNumber: _chamber.spec.actNumber,
                onProgressChanged: (updated) {
                  setState(() {
                    _progress = updated;
                    _player.maxResolveHp = updated.effectiveMaxResolveMasks;
                    _player.resolveHp =
                        _player.resolveHp.clamp(1, _player.maxResolveHp);
                    _player.maxCivicSilk = updated.effectiveMaxSilk;
                  });
                  unawaited(_persistProgress());
                },
                onAwardPortalXp: (xp) =>
                    unawaited(LobbyDataService.instance.awardDungeonXp(xp)),
                onFastTravelToBench: (benchChamberId) {
                  final spec = lookupDungeonChamber(benchChamberId);
                  setState(() => _setShellMode(_DungeonShellMode.playing));
                  _loadChamber(
                    chamberId: spec.id,
                    spawnCol: spec.defaultSpawnCol,
                    spawnRow: spec.defaultSpawnRow,
                    restoreFullVitals: true,
                  );
                  _showToast('WARPED TO ${spec.title.toUpperCase()}');
                },
                onClose: () =>
                    setState(() => _setShellMode(_DungeonShellMode.playing)),
              ),

            // 8. Standalone Cartographer World Map Overlay
            if (_shellMode == _DungeonShellMode.mapOverlay)
              DungeonBenchSanctuaryModal(
                initialProgress: _progress,
                currentChamberId: _chamber.spec.id,
                currentActNumber: _chamber.spec.actNumber,
                initialTabIndex: 3,
                onProgressChanged: (updated) {
                  setState(() => _progress = updated);
                  unawaited(_persistProgress());
                },
                onFastTravelToBench: (benchChamberId) {
                  final spec = lookupDungeonChamber(benchChamberId);
                  setState(() => _setShellMode(_DungeonShellMode.playing));
                  _loadChamber(
                    chamberId: spec.id,
                    spawnCol: spec.defaultSpawnCol,
                    spawnRow: spec.defaultSpawnRow,
                    restoreFullVitals: true,
                  );
                },
                onClose: () =>
                    setState(() => _setShellMode(_DungeonShellMode.playing)),
              ),

            // 9. Lore Tablet Modal
            if (_shellMode == _DungeonShellMode.loreModal &&
                _activeLoreTablet != null)
              _buildLoreTabletOverlay(_activeLoreTablet!),

            // 9b. Friendly Filipino NPC Story & Liberation Dialogue Modal
            if (_shellMode == _DungeonShellMode.npcDialogueModal &&
                _activeNpc != null)
              DungeonNpcDialogueModal(
                npc: _activeNpc!,
                mission: missionForAct(_activeNpc!.actNumber),
                progress: _progress,
                currentKills: _missionTracker.killsForAct(
                  _activeNpc!.actNumber,
                  _progress,
                ),
                justRescued: _justRescuedActiveNpc,
                onClose: () => setState(() {
                  _activeNpc = null;
                  _justRescuedActiveNpc = false;
                  _setShellMode(_DungeonShellMode.playing);
                }),
              ),

            // 9c. Interactive Touch Mapper, Keybind & Audio Settings Studio
            if (_shellMode == _DungeonShellMode.settingsModal)
              DungeonSettingsStudioModal(
                initialProfile: _settings,
                onChanged: (updated) {
                  setState(() => _settings = updated);
                  DungeonAudioService.instance.applyVolumes(
                    musicVolume: updated.musicVolume,
                    sfxVolume: updated.sfxVolume,
                  );
                  unawaited(updated.persist(widget.session.id));
                },
                onClose: () => setState(
                  () => _setShellMode(_returnModeFromSettings),
                ),
              ),

            // 10. Pause Menu
            if (_shellMode == _DungeonShellMode.paused) _buildPauseOverlay(),

            // 11. Defeated -> Rise at Sanctuary Bench Overlay
            if (_shellMode == _DungeonShellMode.defeated) _buildDefeatedOverlay(),

            // 12. Altar of the 1987 Charter Victory Finale
            if (_shellMode == _DungeonShellMode.altarVictory)
              _buildAltarVictoryOverlay(),

            // 13. Non-Blocking Unscaled-Time Milestone Celebration Banner!
            if (_milestoneTitle != null)
              DungeonMilestoneBannerOverlay(
                key: ValueKey<int>(_milestoneSeq),
                title: _milestoneTitle!,
                subtitle: _milestoneSubtitle ?? '',
                accentColor: _milestoneColor,
                icon: _milestoneIcon,
                onFinished: () {
                  if (mounted) {
                    setState(() {
                      _milestoneTitle = null;
                      _milestoneSubtitle = null;
                    });
                  }
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTitleOverlay() {
    final sealsCount = kDungeonActWorlds
        .where((a) => _progress.defeatedBossIds.contains(a.bossId))
        .length;

    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 680),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFF1F2238),
              border: Border.all(
                color: SpriteCastPalette.endesga32[10],
                width: 2.2,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    // Student's Custom School Lobby Character Preview!
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: SpriteCastPalette.ink,
                        border: Border.all(color: SpriteCastPalette.endesga32[18]),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: PixelAvatarPreview(
                        look: _playerLook,
                        facing: AvatarFacing.right,
                        animateWalk: true,
                        scale: 1.35,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'CHRONICLES OF THE SOVEREIGN',
                            style: TextStyle(
                              color: Color(0xFFFEE761),
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.0,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Hero: ${widget.playerNickname} • 2D Action-Platformer Dungeon',
                            style: const TextStyle(
                              color: Color(0xFF2CE8F5),
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              _StatChip('SEALS $sealsCount/7', const Color(0xFFFEAE34)),
                              _StatChip(
                                'MAP ${_progress.discoveredChamberIds.length}/35',
                                const Color(0xFF2CE8F5),
                              ),
                              _StatChip(
                                _progress.bladeTier.displayName.toUpperCase(),
                                _progress.bladeTier.slashArcColor,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: SpriteCastPalette.endesga32[10],
                          foregroundColor: SpriteCastPalette.ink,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: () {
                          setState(() => _setShellMode(_DungeonShellMode.playing));
                          _loadChamber(
                            chamberId: _progress.checkpointChamberId,
                            spawnCol: _progress.checkpointCol,
                            spawnRow: _progress.checkpointRow,
                            restoreFullVitals: true,
                            triggerStoryBeat: true,
                          );
                          setState(() {});
                        },
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: const Text(
                          'CONTINUE AT SANCTUARY BENCH',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF2CE8F5),
                        side: const BorderSide(color: Color(0xFF2CE8F5)),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                      ),
                      onPressed: () => setState(() {
                        _returnModeFromSettings = _DungeonShellMode.title;
                        _setShellMode(_DungeonShellMode.settingsModal);
                      }),
                      icon: const Icon(Icons.tune_rounded, size: 16),
                      label: const Text(
                        'CONTROLS',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFEAD4AA),
                        side: const BorderSide(color: Color(0xFF5A6988)),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.school_rounded, size: 16),
                      label: const Text(
                        'SCHOOL',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'SELECT HISTORICAL DUNGEON ACT (7 BIOMES • 35 CHAMBERS)',
                    style: TextStyle(
                      color: Color(0xFFC0CBDC),
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: kDungeonActWorlds.map((act) {
                    final unlocked = act.actNumber == 1 ||
                        _progress.defeatedBossIds.contains(
                          actSpecForNumber(act.actNumber - 1).bossId,
                        ) ||
                        _progress.discoveredChamberIds.contains(act.entryChamberId);
                    final cleared = _progress.defeatedBossIds.contains(act.bossId);
                    return ActionChip(
                      backgroundColor: cleared
                          ? SpriteCastPalette.endesga32[14]
                          : (unlocked
                              ? const Color(0xFF262B44)
                              : SpriteCastPalette.ink),
                      side: BorderSide(
                        color: cleared
                            ? SpriteCastPalette.endesga32[11]
                            : (unlocked
                                ? SpriteCastPalette.endesga32[18]
                                : SpriteCastPalette.endesga32[23]),
                      ),
                      label: Text(
                        'ACT ${act.actNumber}: ${act.eraYear}${cleared ? ' ✓' : ''}',
                        style: TextStyle(
                          color: unlocked ? Colors.white : const Color(0xFF5A6988),
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      onPressed: unlocked
                          ? () {
                              final entry = lookupDungeonChamber(act.entryChamberId);
                              setState(() => _setShellMode(_DungeonShellMode.playing));
                              _loadChamber(
                                chamberId: entry.id,
                                spawnCol: entry.defaultSpawnCol,
                                spawnRow: entry.defaultSpawnRow,
                                restoreFullVitals: true,
                                triggerStoryBeat: true,
                              );
                              _showToast('ACT ${act.actNumber}: ${act.title.toUpperCase()}');
                              setState(() {});
                            }
                          : null,
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMobileTouchControls() {
    final activeSkill = silkSkillSpecFor(_progress.activeSkill);
    final canGrapple = _highlightedGrapple != null;
    final scale = _settings.buttonScale;

    Positioned placeControl({
      required String id,
      required double diameter,
      required double screenW,
      required double screenH,
      required Widget child,
    }) {
      final norm = _settings.normalizedTouchPos(id);
      final left =
          (norm.dx * screenW - diameter * 0.5).clamp(6.0, screenW - diameter - 6.0);
      final top =
          (norm.dy * screenH - diameter * 0.5).clamp(48.0, screenH - diameter - 6.0);
      return Positioned(
        left: left,
        top: top,
        child: Opacity(
          opacity: _settings.buttonOpacity,
          child: child,
        ),
      );
    }

    return SafeArea(
      top: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;
          final stickSize = (126.0 * scale).clamp(92.0, 168.0);
          final slashSize = (58.0 * scale).clamp(42.0, 78.0);
          final jumpSize = (54.0 * scale).clamp(40.0, 74.0);
          final midSize = (46.0 * scale).clamp(34.0, 64.0);
          final auxSize = (42.0 * scale).clamp(32.0, 58.0);

          return Stack(
            fit: StackFit.expand,
            children: [
              // 1. 360° Virtual Analog Joystick Wheel (Customizable position, scale & deadzone!)
              placeControl(
                id: 'joystick',
                diameter: stickSize,
                screenW: w,
                screenH: h,
                child: DungeonVirtualJoystickWheel(
                  size: stickSize,
                  deadzone: _settings.joystickDeadzone,
                  onChanged: (vec) {
                    _touchMoveX = vec.dx;
                    _touchMoveY = vec.dy;
                  },
                ),
              ),

              // 2. Center Dynamic Context INTERACT Button (Gilded Floating Diamond Plaque!)
              if (_nearbyInteract != null)
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 18),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => _queuedInteractPress = true,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: <Color>[
                                Color(0xFFFEE761),
                                Color(0xFFD88B28),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: const Color(0xFFFFF8D6),
                              width: 1.6,
                            ),
                            boxShadow: const <BoxShadow>[
                              BoxShadow(
                                color: Color(0x99FEAE34),
                                blurRadius: 12,
                                spreadRadius: 0.5,
                              ),
                              BoxShadow(
                                color: Color(0xAA000000),
                                blurRadius: 6,
                                offset: Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.touch_app_rounded,
                                size: 15,
                                color: Color(0xFF181425),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _nearbyInteract!.label.toUpperCase(),
                                style: const TextStyle(
                                  color: Color(0xFF181425),
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

              // 3. Sculpted Metallic Obsidian-and-Brass Action & Skill Arc (`_SovereignActionButton`)
              placeControl(
                id: DungeonBindAction.bind,
                diameter: auxSize,
                screenW: w,
                screenH: h,
                child: _SovereignActionButton(
                  size: auxSize,
                  label: 'BIND',
                  icon: Icons.spa_rounded,
                  color: SpriteCastPalette.endesga32[12],
                  ringProgress: _combat.isChannelingBind
                      ? _combat.bindProgress
                      : (_player.civicSilk >= 35.0 ? 1.0 : 0.0),
                  isHighlighted: _combat.isChannelingBind,
                  onHoldChanged: (down) => _touchBindHeld = down,
                ),
              ),
              placeControl(
                id: DungeonBindAction.hook,
                diameter: auxSize,
                screenW: w,
                screenH: h,
                child: _SovereignActionButton(
                  size: auxSize,
                  label: 'HOOK',
                  icon: Icons.phishing_rounded,
                  color: (canGrapple ||
                          _progress.hasCharacterSkill(
                              DungeonCharacterSkillId.hookAttack))
                      ? SpriteCastPalette.endesga32[18]
                      : SpriteCastPalette.endesga32[22],
                  isHighlighted: canGrapple,
                  ringProgress: canGrapple ? 1.0 : 0.0,
                  onTapDown: () => _queuedGrapplePress = true,
                ),
              ),
              placeControl(
                id: DungeonBindAction.skill,
                diameter: midSize,
                screenW: w,
                screenH: h,
                child: _SovereignActionButton(
                  size: midSize,
                  label: 'SKILL',
                  icon: Icons.auto_awesome_rounded,
                  color: activeSkill.fxColor,
                  ringProgress: (_player.civicSilk / activeSkill.silkCost)
                      .clamp(0.0, 1.0),
                  isHighlighted: _player.civicSilk >= activeSkill.silkCost,
                  onTapDown: () => _queuedSkillPress = true,
                ),
              ),
              placeControl(
                id: DungeonBindAction.dash,
                diameter: midSize,
                screenW: w,
                screenH: h,
                child: _SovereignActionButton(
                  size: midSize,
                  label: 'DASH',
                  icon: Icons.flash_on_rounded,
                  color: SpriteCastPalette.endesga32[10],
                  ringProgress: _player.dashCooldownTimer <= 0.0
                      ? 1.0
                      : (1.0 -
                              (_player.dashCooldownTimer /
                                  _physics.tunables.dashCooldownSec))
                          .clamp(0.0, 1.0),
                  isHighlighted: _player.dashCooldownTimer <= 0.0,
                  onTapDown: () => _queuedDashPress = true,
                ),
              ),
              placeControl(
                id: DungeonBindAction.slash,
                diameter: slashSize,
                screenW: w,
                screenH: h,
                child: _SovereignActionButton(
                  size: slashSize,
                  label: _progress.equippedWeapon.isRangedBow ? 'SHOOT' : 'SLASH',
                  icon: _progress.equippedWeapon.isRangedBow
                      ? Icons.gps_fixed_rounded
                      : Icons.hardware_rounded,
                  color: _progress.equippedWeapon.accentColor,
                  isPrimary: true,
                  isHighlighted: true,
                  onTapDown: () => _queuedSlashPress = true,
                ),
              ),
              placeControl(
                id: DungeonBindAction.jump,
                diameter: jumpSize,
                screenW: w,
                screenH: h,
                child: _SovereignActionButton(
                  size: jumpSize,
                  label: 'JUMP',
                  icon: Icons.keyboard_double_arrow_up_rounded,
                  color: SpriteCastPalette.endesga32[18],
                  isPrimary: true,
                  isHighlighted: _player.isGrounded || _player.doubleJumpAvailable,
                  onHoldChanged: (down) {
                    _touchJumpHeld = down;
                    if (down) {
                      _queuedJumpPress = true;
                    } else {
                      _queuedJumpRelease = true;
                    }
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildLoreTabletOverlay(DungeonLoreTabletSpec lore) {
    return Material(
      color: SpriteCastPalette.ink.withValues(alpha: 0.86),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 460),
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFF1F2238),
            border: Border.all(color: SpriteCastPalette.endesga32[18], width: 2),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                lore.eraTag.toUpperCase(),
                style: const TextStyle(
                  color: Color(0xFF2CE8F5),
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                lore.title,
                style: const TextStyle(
                  color: Color(0xFFFEE761),
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                lore.body,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                lore.constitutionLink,
                style: const TextStyle(
                  color: Color(0xFF63C74D),
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SpriteCastPalette.endesga32[18],
                    foregroundColor: SpriteCastPalette.ink,
                  ),
                  onPressed: () =>
                      setState(() => _setShellMode(_DungeonShellMode.playing)),
                  child: const Text(
                    'CONTINUE',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPauseOverlay() {
    return Material(
      color: SpriteCastPalette.ink.withValues(alpha: 0.85),
      child: Center(
        child: Container(
          width: 300,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFF1F2238),
            border: Border.all(color: SpriteCastPalette.endesga32[10], width: 2),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'CHRONICLES PAUSED',
                style: TextStyle(
                  color: Color(0xFFFEE761),
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SpriteCastPalette.endesga32[10],
                    foregroundColor: SpriteCastPalette.ink,
                  ),
                  onPressed: () => setState(
                    () => _setShellMode(_DungeonShellMode.playing),
                  ),
                  child: const Text('RESUME ADVENTURE', style: TextStyle(fontWeight: FontWeight.w900)),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF2CE8F5),
                    side: const BorderSide(color: Color(0xFF2CE8F5)),
                  ),
                  onPressed: () => setState(() {
                    _returnModeFromSettings = _DungeonShellMode.paused;
                    _setShellMode(_DungeonShellMode.settingsModal);
                  }),
                  icon: const Icon(Icons.tune_rounded, size: 16),
                  label: const Text('CONTROLS & AUDIO STUDIO'),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
                  onPressed: () => setState(
                    () => _setShellMode(_DungeonShellMode.title),
                  ),
                  child: const Text('ACT SELECT / TITLE'),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFFEAD4AA)),
                  onPressed: () async {
                    await _persistProgress();
                    if (mounted) Navigator.of(context).pop();
                  },
                  child: const Text('SAVE & RETURN TO SCHOOL'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDefeatedOverlay() {
    final hasLocalWaystone = _waystoneChamberId != null &&
        _waystoneCol != null &&
        _waystoneRow != null &&
        lookupDungeonChamber(_waystoneChamberId!).actNumber ==
            _chamber.spec.actNumber;

    return Material(
      color: SpriteCastPalette.ink.withValues(alpha: 0.90),
      child: Center(
        child: Container(
          width: 340,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF261823),
            border: Border.all(color: SpriteCastPalette.endesga32[8], width: 2),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'RESOLVE SHATTERED',
                style: TextStyle(
                  color: Color(0xFFE43B44),
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              // Permanent 20% Commodity Loss Warning Plaque
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xAA3A0C16),
                  border: Border.all(
                    color: const Color(0xFFE43B44),
                    width: 1.3,
                  ),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Column(
                  children: [
                    const Text(
                      '20% COMMODITIES PERMANENTLY LOST',
                      style: TextStyle(
                        color: Color(0xFFFF7A85),
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '- $_lastDeathLostShards Shards  •  - $_lastDeathLostElixirs Elixirs',
                      style: const TextStyle(
                        color: Color(0xFFFEE761),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Your Weapons, Charms, Character Skills, Hero Level, and Charter Seals remain safe. Rekindle at your last lit Waystone or Sanctuary Bench!',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFFEAD4AA), fontSize: 10.5),
              ),
              const SizedBox(height: 16),
              if (hasLocalWaystone) ...[
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SpriteCastPalette.endesga32[18],
                      foregroundColor: SpriteCastPalette.ink,
                    ),
                    onPressed: () {
                      setState(() => _setShellMode(_DungeonShellMode.playing));
                      _loadChamber(
                        chamberId: _waystoneChamberId!,
                        spawnCol: _waystoneCol!,
                        spawnRow: _waystoneRow!,
                        restoreFullVitals: true,
                      );
                      setState(() {});
                    },
                    child: const Text(
                      'RISE AT LIT WAYSTONE',
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SpriteCastPalette.endesga32[10],
                    foregroundColor: SpriteCastPalette.ink,
                  ),
                  onPressed: () {
                    setState(() => _setShellMode(_DungeonShellMode.playing));
                    _loadChamber(
                      chamberId: _progress.checkpointChamberId,
                      spawnCol: _progress.checkpointCol,
                      spawnRow: _progress.checkpointRow,
                      restoreFullVitals: true,
                    );
                    setState(() {});
                  },
                  child: const Text(
                    'RISE AT SANCTUARY BENCH',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAltarVictoryOverlay() {
    return Material(
      color: SpriteCastPalette.ink.withValues(alpha: 0.92),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 460),
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: const Color(0xFF1F2238),
            border: Border.all(color: SpriteCastPalette.endesga32[11], width: 2.5),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.workspace_premium_rounded,
                color: Color(0xFFFEE761),
                size: 46,
              ),
              const SizedBox(height: 8),
              const Text(
                'SOVEREIGNTY CROWNED — 1987 CHARTER RESTORED!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFFFEE761),
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '${widget.playerNickname}, you conquered all 7 Historical Era Dungeons, forged ${_progress.bladeTier.displayName}, and earned the Master Historian Crown + +200 Portal XP!',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SpriteCastPalette.endesga32[10],
                      foregroundColor: SpriteCastPalette.ink,
                    ),
                    onPressed: () =>
                        setState(() => _setShellMode(_DungeonShellMode.playing)),
                    child: const Text(
                      'KEEP EXPLORING',
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFEAD4AA),
                    ),
                    onPressed: () async {
                      await _persistProgress();
                      if (mounted) Navigator.of(context).pop();
                    },
                    child: const Text('RETURN TO SCHOOL'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final Color color;
  const _StatChip(this.label, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

/// Sculpted metallic obsidian-and-brass mobile touch button (`_SovereignActionButton`)
/// with custom vector icons, tactile `0.90×` scale press flare, inner radial bevel,
/// and live radial cooldown / silk-ready / channel progress ring!
class _SovereignActionButton extends StatefulWidget {
  final double size;
  final String label;
  final IconData icon;
  final Color color;
  final bool isPrimary;
  final bool isHighlighted;
  final double ringProgress; // 0.0..1.0 radial progress sweep
  final VoidCallback? onTapDown;
  final ValueChanged<bool>? onHoldChanged;

  const _SovereignActionButton({
    required this.size,
    required this.label,
    required this.icon,
    required this.color,
    this.isPrimary = false,
    this.isHighlighted = false,
    this.ringProgress = 0.0,
    this.onTapDown,
    this.onHoldChanged,
  });

  @override
  State<_SovereignActionButton> createState() => _SovereignActionButtonState();
}

class _SovereignActionButtonState extends State<_SovereignActionButton> {
  bool _pressed = false;

  void _setPressed(bool down) {
    if (_pressed != down) {
      setState(() => _pressed = down);
    }
    if (down) {
      widget.onTapDown?.call();
    }
    widget.onHoldChanged?.call(down);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.color;
    final glowAlpha = _pressed
        ? 0.55
        : (widget.isHighlighted ? 0.30 : 0.12);
    final iconSize = (widget.size * 0.34).clamp(13.0, 24.0);
    final labelSize = (widget.size * 0.155).clamp(7.2, 10.2);

    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? 0.90 : 1.0,
        duration: const Duration(milliseconds: 65),
        curve: Curves.easeOutCubic,
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: CustomPaint(
            painter: _SovereignButtonRingPainter(
              color: c,
              ringProgress: widget.ringProgress,
              isPressed: _pressed,
              isPrimary: widget.isPrimary,
            ),
            child: Container(
              margin: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  center: const Alignment(-0.25, -0.35),
                  radius: 0.95,
                  colors: <Color>[
                    _pressed
                        ? c.withValues(alpha: 0.42)
                        : const Color(0xE0262D4B),
                    const Color(0xF00E1222),
                  ],
                ),
                border: Border.all(
                  color: _pressed
                      ? Colors.white
                      : (widget.isPrimary
                          ? c
                          : c.withValues(alpha: 0.80)),
                  width: widget.isPrimary ? 2.0 : 1.5,
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: c.withValues(alpha: glowAlpha),
                    blurRadius: _pressed ? 14 : 8,
                    spreadRadius: _pressed ? 1.0 : 0.0,
                  ),
                  const BoxShadow(
                    color: Color(0xAA000000),
                    blurRadius: 6,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    widget.icon,
                    size: iconSize,
                    color: _pressed ? Colors.white : c,
                  ),
                  const SizedBox(height: 1),
                  Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.clip,
                    style: TextStyle(
                      color: _pressed
                          ? Colors.white
                          : c.withValues(alpha: 0.95),
                      fontSize: labelSize,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.4,
                      height: 1.0,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SovereignButtonRingPainter extends CustomPainter {
  final Color color;
  final double ringProgress;
  final bool isPressed;
  final bool isPrimary;

  const _SovereignButtonRingPainter({
    required this.color,
    required this.ringProgress,
    required this.isPressed,
    required this.isPrimary,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final r = size.width * 0.49;

    // Subtle outer brass bevel halo
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = (isPrimary
                ? const Color(0xFFFEE761)
                : color)
            .withValues(alpha: isPressed ? 0.85 : 0.28),
    );

    // Live radial cooldown / silk-ready / bind-channel sweep arc!
    if (ringProgress > 0.01) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: r),
        -math.pi * 0.5,
        math.pi * 2.0 * ringProgress.clamp(0.0, 1.0),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..color = isPressed ? Colors.white : color,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SovereignButtonRingPainter oldDelegate) =>
      oldDelegate.ringProgress != ringProgress ||
      oldDelegate.isPressed != isPressed ||
      oldDelegate.color != color;
}

/// Multi-touch-safe 360° Virtual Analog Joystick Wheel (`craft-game-floors` UI Floor).
///
/// Tracks a single dedicated `pointer` ID via [Listener] so holding & swirling
/// the left thumb never conflicts with simultaneous right-thumb `SLASH` / `JUMP` / `DASH` taps.
class DungeonVirtualJoystickWheel extends StatefulWidget {
  final double size;
  final double deadzone;
  final ValueChanged<Offset> onChanged;

  const DungeonVirtualJoystickWheel({
    super.key,
    this.size = 124.0,
    this.deadzone = 0.14,
    required this.onChanged,
  });

  @override
  State<DungeonVirtualJoystickWheel> createState() =>
      _DungeonVirtualJoystickWheelState();
}

class _DungeonVirtualJoystickWheelState
    extends State<DungeonVirtualJoystickWheel> {
  int? _activePointerId;
  Offset _knobOffset = Offset.zero; // px from wheel center
  Offset _outputVector = Offset.zero; // normalized [-1..1] after deadzone

  double get _maxKnobRadius => widget.size * 0.31;

  void _updateFromLocalPosition(Offset localPos) {
    final center = Offset(widget.size * 0.5, widget.size * 0.5);
    final rawDelta = localPos - center;
    final dist = rawDelta.distance;
    final maxR = _maxKnobRadius;

    final clampedDelta = dist <= maxR || dist == 0.0
        ? rawDelta
        : Offset(rawDelta.dx / dist * maxR, rawDelta.dy / dist * maxR);

    final normMag = (clampedDelta.distance / maxR).clamp(0.0, 1.0);
    Offset nextVec = Offset.zero;
    if (normMag > widget.deadzone && dist > 0.0) {
      final rescaled =
          ((normMag - widget.deadzone) / (1.0 - widget.deadzone)).clamp(0.0, 1.0);
      nextVec = Offset(
        (rawDelta.dx / dist) * rescaled,
        (rawDelta.dy / dist) * rescaled,
      );
    }

    setState(() {
      _knobOffset = clampedDelta;
      _outputVector = nextVec;
    });
    widget.onChanged(nextVec);
  }

  void _resetStick() {
    if (_activePointerId == null && _knobOffset == Offset.zero) return;
    setState(() {
      _activePointerId = null;
      _knobOffset = Offset.zero;
      _outputVector = Offset.zero;
    });
    widget.onChanged(Offset.zero);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (event) {
        if (_activePointerId != null) return;
        _activePointerId = event.pointer;
        _updateFromLocalPosition(event.localPosition);
      },
      onPointerMove: (event) {
        if (event.pointer != _activePointerId) return;
        _updateFromLocalPosition(event.localPosition);
      },
      onPointerUp: (event) {
        if (event.pointer != _activePointerId) return;
        _resetStick();
      },
      onPointerCancel: (event) {
        if (event.pointer != _activePointerId) return;
        _resetStick();
      },
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: CustomPaint(
          painter: _JoystickWheelPainter(
            knobOffset: _knobOffset,
            outputVector: _outputVector,
            isActive: _activePointerId != null,
          ),
        ),
      ),
    );
  }
}

class _JoystickWheelPainter extends CustomPainter {
  final Offset knobOffset;
  final Offset outputVector;
  final bool isActive;

  const _JoystickWheelPainter({
    required this.knobOffset,
    required this.outputVector,
    required this.isActive,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final outerR = size.width * 0.46;
    final innerTrackR = size.width * 0.31;

    // 1. Recessed obsidian outer wheel well + beveled brass/slate rim + subtle inner radial gradient
    final outerRect = Rect.fromCircle(center: center, radius: outerR);
    canvas.drawCircle(
      center,
      outerR,
      Paint()
        ..shader = const RadialGradient(
          colors: <Color>[Color(0xD8202740), Color(0xEC0C0F1D)],
        ).createShader(outerRect),
    );
    canvas.drawCircle(
      center,
      outerR,
      Paint()
        ..color = isActive
            ? const Color(0xFFFEE761)
            : const Color(0xFFD89C3E).withValues(alpha: 0.78)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
    canvas.drawCircle(
      center,
      innerTrackR,
      Paint()
        ..color = const Color(0xFF4C5980).withValues(alpha: 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // 2. Crisp 8-way Sovereign Compass Rose ticks around the rim
    final tickPaint = Paint()
      ..color = const Color(0xFFD89C3E).withValues(alpha: 0.65)
      ..strokeWidth = 1.4;
    for (var i = 0; i < 8; i++) {
      final a = i * (math.pi / 4.0);
      final r0 = (i.isEven ? outerR - 7.5 : outerR - 4.5);
      canvas.drawLine(
        Offset(center.dx + math.cos(a) * r0, center.dy + math.sin(a) * r0),
        Offset(
          center.dx + math.cos(a) * (outerR - 1.8),
          center.dy + math.sin(a) * (outerR - 1.8),
        ),
        tickPaint,
      );
    }

    // 3. Directional Aim Rim Arc (Gold/Emerald Up-Slash, Crimson/Amber Down-Pogo, Cyan Run!)
    if (outputVector.distance > 0.05) {
      final angle = math.atan2(outputVector.dy, outputVector.dx);
      final Color aimColor;
      if (outputVector.dy < -0.55) {
        aimColor = SpriteCastPalette.endesga32[12]; // Up-Slash / Climb
      } else if (outputVector.dy > 0.55) {
        aimColor = SpriteCastPalette.endesga32[9]; // Downward Pogo-Slash
      } else {
        aimColor = SpriteCastPalette.endesga32[18]; // Horizontal Sprint
      }

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: outerR - 1.0),
        angle - 0.52,
        1.04,
        false,
        Paint()
          ..color = aimColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2
          ..strokeCap = StrokeCap.round,
      );

      // Subtle silk tether from center to thumb puck
      canvas.drawLine(
        center,
        center + knobOffset,
        Paint()
          ..color = aimColor.withValues(alpha: 0.55)
          ..strokeWidth = 2.4,
      );
    }

    // 4. Spring-Centered Beveled Thumb Puck + Sovereign Star Emblem
    final puckCenter = center + knobOffset;
    final puckR = size.width * 0.175;
    // Drop shadow
    canvas.drawCircle(
      puckCenter + const Offset(0, 2.0),
      puckR + 1.0,
      Paint()..color = SpriteCastPalette.ink.withValues(alpha: 0.75),
    );
    // Puck body + crisp border
    canvas.drawCircle(
      puckCenter,
      puckR,
      Paint()
        ..color = isActive
            ? const Color(0xFF262B44)
            : const Color(0xFF1F2238),
    );
    canvas.drawCircle(
      puckCenter,
      puckR,
      Paint()
        ..color = isActive
            ? SpriteCastPalette.endesga32[18]
            : SpriteCastPalette.endesga32[10]
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    // Inner Sovereign diamond/star core
    final starCol = isActive
        ? SpriteCastPalette.endesga32[11]
        : SpriteCastPalette.endesga32[2];
    final diamond = Path()
      ..moveTo(puckCenter.dx, puckCenter.dy - 5.5)
      ..lineTo(puckCenter.dx + 5.5, puckCenter.dy)
      ..lineTo(puckCenter.dx, puckCenter.dy + 5.5)
      ..lineTo(puckCenter.dx - 5.5, puckCenter.dy)
      ..close();
    canvas.drawPath(diamond, Paint()..color = starCol);
  }

  @override
  bool shouldRepaint(covariant _JoystickWheelPainter oldDelegate) {
    return oldDelegate.knobOffset != knobOffset ||
        oldDelegate.isActive != isActive;
  }
}

/// Dramatic Silksong-style Boss Arena Intro Title Banner (`craft-game-floors` UI Floor).
///
/// Appears briefly (`2.2s`) upon stepping into an undefeated Boss or Rival Arena,
/// framing the viewport with non-blocking letterbox heraldry and gilded rule lines.
class DungeonBossIntroBanner extends StatelessWidget {
  final String eraTag;
  final String bossTitle;
  final String bossSubtitle;
  final double remainingSec;
  final double totalSec;

  const DungeonBossIntroBanner({
    super.key,
    required this.eraTag,
    required this.bossTitle,
    required this.bossSubtitle,
    this.remainingSec = 1.5,
    this.totalSec = 2.2,
  });

  @override
  Widget build(BuildContext context) {
    final elapsed = (totalSec - remainingSec).clamp(0.0, totalSec);
    final fadeIn = (elapsed / 0.28).clamp(0.0, 1.0);
    final fadeOut = (remainingSec / 0.42).clamp(0.0, 1.0);
    final opacity = math.min(fadeIn, fadeOut).clamp(0.0, 1.0);

    return Opacity(
      opacity: opacity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Subtle top & bottom cinema framing bars
          Align(
            alignment: Alignment.topCenter,
            child: Container(
              height: 18,
              color: SpriteCastPalette.ink.withValues(alpha: 0.72),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              height: 18,
              color: SpriteCastPalette.ink.withValues(alpha: 0.72),
            ),
          ),
          // Center-lower heraldic title plaque
          Align(
            alignment: const Alignment(0.0, 0.34),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: SpriteCastPalette.ink.withValues(alpha: 0.88),
                    border: Border.symmetric(
                      horizontal: BorderSide(
                        color: SpriteCastPalette.endesga32[10],
                        width: 2.0,
                      ),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        eraTag,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: SpriteCastPalette.endesga32[18],
                          fontSize: 9.5,
                          letterSpacing: 1.6,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        bossTitle,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: SpriteCastPalette.endesga32[11],
                          fontSize: 17,
                          letterSpacing: 1.4,
                          fontWeight: FontWeight.w900,
                          shadows: const [
                            Shadow(
                              color: Colors.black,
                              offset: Offset(1.5, 1.5),
                            ),
                          ],
                        ),
                      ),
                      if (bossSubtitle.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Container(
                          width: 140,
                          height: 1.2,
                          color: SpriteCastPalette.endesga32[10]
                              .withValues(alpha: 0.75),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          bossSubtitle,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: SpriteCastPalette.endesga32[2],
                            fontSize: 10.5,
                            letterSpacing: 1.1,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
