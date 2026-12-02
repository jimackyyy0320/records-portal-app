import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/portal_models.dart';
import '../theme/portal_theme.dart';
import 'dungeon/dungeon_screen.dart';
import 'lobby_agency_agents.dart';
import 'lobby_audio_service.dart';
import 'lobby_data_service.dart';
import 'lobby_moderation_service.dart';
import 'lobby_presence_service.dart';
import 'lobby_radio_service.dart';
import 'lobby_shop_service.dart';
import 'lobby_sports_engine.dart';
import 'lobby_sports_gear.dart';
import 'lobby_sports_lan_service.dart';
import 'school_lobby_atmosphere.dart';
import 'school_lobby_avatar.dart';
import 'school_lobby_config.dart';
import 'school_lobby_controls.dart';
import 'school_lobby_engine.dart';
import 'school_lobby_modals.dart';

/// Self-Contained 2D Pixel "Virtual School Lobby" Screen for the MIS-SHS Learner App.
/// Includes:
/// - 9 Walkable Connected Campus Rooms (Main Lobby, Academic Hallway, Grade 11 Classroom,
///   Grade 12 Classroom, Faculty Office, Sports Complex, South Promenade, Campus Park, Cafeteria)
/// - Persistent Multiplayer Shared Classroom Desks (16 Grade 11 + 16 Grade 12 desks)
/// - Device-Clock Auto-Nighttime Atmosphere & Warm Lighting
/// - Sleek Top-Left Profile HUD that opens the Dedicated Campus Menu
class SchoolLobbyScreen extends StatefulWidget {
  final UserSession session;

  const SchoolLobbyScreen({
    super.key,
    required this.session,
  });

  @override
  State<SchoolLobbyScreen> createState() => _SchoolLobbyScreenState();
}

class _SchoolLobbyScreenState extends State<SchoolLobbyScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  final FocusNode _keyboardFocusNode = FocusNode();
  final Set<LogicalKeyboardKey> _pressedKeys = <LogicalKeyboardKey>{};

  SchoolLobbyAssetBundle? _assets;
  LobbyAvatarLook _playerLook = const LobbyAvatarLook();
  String _playerNickname = '';
  ui.Image? _playerSheet;
  bool _loading = true;
  bool _onboardingPromptShown = false;

  // Room & Player state
  LobbyRoomId _currentRoom = LobbyRoomId.mainLobby;
  Offset _playerPos = kPlayerSpawnPoint;
  AvatarFacing _playerFacing = AvatarFacing.down;
  bool _playerIsWalking = false;
  PlayerRestState _playerRestState = PlayerRestState.none;
  LobbyRestSpot? _activeRestSpot;
  PlayerSportActivity _playerSportActivity = PlayerSportActivity.none;
  int _playerSportSide = 0;

  // Device-clock Auto-Nighttime & continuous 60 FPS ambient time
  double _worldTimeSec = 0.0;
  CampusDaylightMode _daylightMode = CampusDaylightMode.autoDeviceClock;
  CampusDaylightState _daylightState = CampusDaylightState.resolve();
  bool _routePaused = false;

  // Thought Bubble state (`💭`)
  String? _playerThoughtText;
  int _playerThoughtUntilMs = 0;
  final Map<String, String> _activePeerThoughts = <String, String>{};

  // Movement inputs
  Offset _joystickVector = Offset.zero;
  List<Offset> _activePath = const [];
  Offset? _tapPulseTarget;
  double _tapPulseProgress = 1.0;

  // Camera & Viewport state
  Offset _cameraCenter = kPlayerSpawnPoint;
  double _cameraZoom = 1.2;
  double _cameraRotationRad = 0.0;
  bool _userAdjustedZoom = false;
  Size _lastViewportSize = Size.zero;
  Size _lastCanvasViewportSize = Size.zero;
  bool _showMiniMap = true;
  bool _forcedLandscape = false;
  bool _showOfflineBots = false;

  // Animation, Wave & Level-Up Celebration Act state
  int _animTick = 0;
  double _animStepAccum = 0.0;
  double _daylightCheckAccum = 0.0;
  double _waveBubbleProgress = 0.0;
  int _lastKnownLevel = 1;
  bool _levelTrackerArmed = false;
  double _levelUpAnimProgress = 0.0; // 0.0 (idle) -> 1.0 over 2.6s
  int _levelUpDisplayLevel = 1;

  // Proximity state
  InteractiveZone? _highlightedZone;
  InteractiveZone? _pendingZoneToTrigger;

  // Cached per-room collision & zone lists to avoid 60 FPS GC churn
  LobbyRoomId? _cachedRoomForSolids;
  int _cachedChestCountForSolids = -1;
  int _cached2HourWindowForSolids = -1;
  List<Rect> _cachedSolids = const [];
  List<InteractiveZone> _cachedZones = const [];

  /// Lightweight VSync repaint trigger for `SchoolLobbyCanvasPainter` so smooth
  /// walking, camera panning, and autonomous AI teachers repaint ONLY the canvas
  /// without rebuilding the entire HUD widget tree every frame!
  final ValueNotifier<int> _worldRepaintTick = ValueNotifier<int>(0);

  Ticker? _gameTicker;
  Duration _lastTickElapsed = Duration.zero;
  bool _appPaused = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _playerNickname = widget.session.name;
    _restoreLobbyOrientations();
    _initLobby();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final shouldPause = state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached;
    if (shouldPause) {
      _appPaused = true;
      _pressedKeys.clear();
      _lastTickElapsed = Duration.zero;
      _gameTicker?.muted = true;
    } else if (state == AppLifecycleState.resumed) {
      _appPaused = false;
      _lastTickElapsed = Duration.zero;
      _gameTicker?.muted = _routePaused;
      if (mounted) {
        _daylightState = CampusDaylightState.resolve(mode: _daylightMode);
        _worldRepaintTick.value++;
      }
    }
  }

  void _onVSyncTick(Duration elapsed) {
    if (_lastTickElapsed == Duration.zero) {
      _lastTickElapsed = elapsed;
      _onGameTick(1.0 / 60.0);
      return;
    }
    final deltaMicros = (elapsed - _lastTickElapsed).inMicroseconds;
    _lastTickElapsed = elapsed;
    if (deltaMicros <= 0) return;
    final dt = (deltaMicros / 1000000.0).clamp(0.001, 0.05);
    _onGameTick(dt);
  }

  void _restoreLobbyOrientations() {
    if (_forcedLandscape) {
      SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    } else {
      SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.portraitUp,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    }
  }

  Future<void> _initLobby() async {
    await LobbyAudioService.instance.initialize();
    await LobbyRadioService.instance.initialize();
    await LobbyDataService.instance.init(
      widget.session.id,
      session: widget.session,
    );
    // Asynchronously sync active subjects from MIS Control Sheet & Google Drive Reviewer Folder
    unawaited(
      LobbyDataService.instance.syncDriveReviewersForSession(widget.session),
    );
    // Sync persistent multiplayer Grade 11 & Grade 12 claimed desk designs
    unawaited(
      LobbyDataService.instance.refreshClassroomDesksFromServer(),
    );
    _daylightState = CampusDaylightState.resolve(mode: _daylightMode);

    final rawSavedLook = await AvatarSpriteCache.instance.loadSavedLook(
      widget.session.id,
      isFaculty: widget.session.isFaculty,
    );
    final savedLook = LobbyShopService.instance.sanitizeLookForUnlocked(
      rawSavedLook,
      isFaculty: widget.session.isFaculty,
    );
    final savedNickname = await AvatarSpriteCache.instance.loadSavedNickname(
      widget.session.id,
      fallbackName: widget.session.name,
    );
    final completedOnboarding = await AvatarSpriteCache.instance
        .hasCompletedOnboarding(widget.session.id);
    final sheet =
        await AvatarSpriteCache.instance.resolveLookSpriteSheet(savedLook);
    final bundle = await SchoolLobbyAssetBundle.load();

    if (!mounted) return;
    setState(() {
      _playerLook = savedLook;
      _playerNickname = savedNickname;
      _playerSheet = sheet;
      _assets = bundle;
      _loading = false;
    });

    // Wire casual P2P Sports Complex match celebration (strictly 0 XP — casual fun only!)
    LobbySportsMatchService.instance.configureLocalIdentity(
      userId: widget.session.id,
      nickname: savedNickname,
      look: savedLook,
    );
    LobbySportsMatchService.instance.onLocalMatchFinished =
        (finishedMatch, localWon) {
      if (!mounted) return;
      final msg = localWon
          ? '🏆 Victory in ${finishedMatch.mode.label}! Great match!'
          : '🤝 Good game in ${finishedMatch.mode.label}! Tap Rematch to play again!';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor:
              localWon ? const Color(0xFF065F46) : const Color(0xFF1E3A8A),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
    };

    // Arm Level-Up Celebration listener (triggers PixelFX Level-Up Character Act on any level gain!)
    _lastKnownLevel = LobbyDataService.instance.progress.level;
    _levelTrackerArmed = true;
    LobbyDataService.instance.addListener(_onLobbyProgressChanged);

    // Start live cross-device multiplayer presence & synchronization
    unawaited(
      LobbyPresenceService.instance.startPresence(
        session: widget.session,
        nickname: savedNickname,
        look: savedLook,
        equippedBadgeIcon:
            LobbyDataService.instance.progress.equippedBadge?.badgeIcon,
        initialRoom: _currentRoom,
        initialPos: _playerPos,
      ),
    );

    // Start VSync game loop measuring true elapsed delta-time (smooth on 30/60/90/120 Hz!)
    _lastTickElapsed = Duration.zero;
    _gameTicker = createTicker(_onVSyncTick)
      ..muted = _appPaused || _routePaused
      ..start();

    // Trigger First-Time Avatar & Nickname Creation Onboarding if first entry!
    if (!completedOnboarding && !_onboardingPromptShown) {
      _onboardingPromptShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _openAvatarCustomizer(isFirstTimeOnboarding: true);
        }
      });
    }
  }

  void _onLobbyProgressChanged() {
    if (!_levelTrackerArmed || !mounted) return;
    final prog = LobbyDataService.instance.progress;
    if (prog.level > _lastKnownLevel) {
      final newLv = prog.level;
      _lastKnownLevel = newLv;
      _levelUpDisplayLevel = newLv;
      _levelUpAnimProgress = 0.001;
      HapticFeedback.heavyImpact();
      LobbyAudioService.instance.playLevelUpFanfare();
      _worldRepaintTick.value++;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '🌟 LEVEL UP! You reached Level $newLv — ${prog.rankEmoji} ${prog.rankTitle}!',
          ),
          backgroundColor: const Color(0xFFB45309),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
    } else if (prog.level < _lastKnownLevel) {
      _lastKnownLevel = prog.level;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    LobbyDataService.instance.removeListener(_onLobbyProgressChanged);
    LobbySportsMatchService.instance.onLocalMatchFinished = null;
    LobbySportsMatchService.instance.leaveCurrentMatch();
    LobbySportsLanService.instance.stopDiscoveryListener();
    unawaited(LobbySportsLanService.instance.stopLanSession());
    LobbyPresenceService.instance.stopPresence();
    LobbyRadioService.instance.setLocalListening(false);
    _gameTicker?.stop();
    _gameTicker?.dispose();
    _gameTicker = null;
    _worldRepaintTick.dispose();
    _keyboardFocusNode.dispose();
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    super.dispose();
  }

  void _toggleOrientationLock(bool isCurrentlyLandscape) {
    HapticFeedback.selectionClick();
    if (isCurrentlyLandscape) {
      _forcedLandscape = false;
      // Restore full auto-rotation instead of hard-locking portrait-only!
      SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.portraitUp,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    } else {
      _forcedLandscape = true;
      SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    }
  }

  void _enterRoom(LobbyRoomId targetRoom, {Offset? spawnOverride}) {
    HapticFeedback.mediumImpact();
    LobbyAudioService.instance.playDoorTransition();
    _pressedKeys.clear();
    if (_currentRoom == LobbyRoomId.sportsComplex &&
        targetRoom != LobbyRoomId.sportsComplex) {
      LobbySportsMatchService.instance.leaveCurrentMatch();
    }
    final spawn = spawnOverride ?? targetRoom.defaultSpawn;
    setState(() {
      _currentRoom = targetRoom;
      _playerPos = spawn;
      _playerFacing = AvatarFacing.down;
      _playerIsWalking = false;
      _playerRestState = PlayerRestState.none;
      _activeRestSpot = null;
      _playerSportActivity = PlayerSportActivity.none;
      _playerSportSide = 0;
      _activePath = const [];
      _highlightedZone = null;
      _pendingZoneToTrigger = null;
      _cameraCenter =
          _clampCameraToWorld(spawn, _lastViewportSize, _cameraZoom);
    });
    if (targetRoom.isClassroom) {
      unawaited(LobbyDataService.instance.refreshClassroomDesksFromServer());
    }
    LobbyPresenceService.instance.updateLocalPlayerState(
      room: targetRoom,
      position: spawn,
      velocity: Offset.zero,
      facing: AvatarFacing.down,
      isWalking: false,
      restState: PlayerRestState.none,
      sportActivityId: '',
      sportCourtSide: 0,
      forceImmediateBroadcast: true,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${targetRoom.iconEmoji} Entered ${targetRoom.title}',
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(milliseconds: 1400),
      ),
    );
  }

  /// Finds the nearest [LobbyRestSpot] in `_currentRoom` within `115px` of `_playerPos`
  /// (or returns `_activeRestSpot` if the player is currently sitting/napping/sleeping on one).
  LobbyRestSpot? _findNearbyRestSpot() {
    if (_playerRestState.isResting && _activeRestSpot != null) {
      return _activeRestSpot;
    }
    LobbyRestSpot? best;
    var bestDist = 115.0;
    for (final spot in restSpotsForRoom(_currentRoom)) {
      final d = (_playerPos - spot.position).distance;
      if (d <= bestDist) {
        bestDist = d;
        best = spot;
      }
    }
    return best;
  }

  /// Explicitly claimed classroom desk spot ID for the local student (null if none claimed yet).
  String? get _myAssignedDeskSpotId => normalizeLegacyDeskSpotId(
        LobbyDataService.instance.progress.assignedDeskSpotId,
      );

  /// Returns the display name of another student who owns [deskSpotId] (online OR persisted).
  String? _ownerNameOfDesk(String deskSpotId) {
    final normalized = normalizeLegacyDeskSpotId(deskSpotId) ?? deskSpotId;
    final myId = widget.session.id.trim().toLowerCase();
    for (final rp in LobbyPresenceService.instance.allRemotePlayers) {
      if (rp.userId.trim().toLowerCase() == myId) continue;
      final theirDesk = normalizeLegacyDeskSpotId(rp.deskSpotId);
      if (theirDesk == normalized) return rp.nickname;
    }
    final persisted =
        LobbyDataService.instance.claimedDesksBySpotId[normalized];
    if (persisted != null &&
        persisted.userId.trim().toLowerCase() != myId) {
      return persisted.nickname;
    }
    return null;
  }

  void _refreshZoneCacheNow() {
    _cachedZones = buildActiveInteractiveZones(
      LobbyDataService.instance.subjectChests,
      room: _currentRoom,
      localAssignedDeskSpotId: _myAssignedDeskSpotId,
    );
    _worldRepaintTick.value++;
  }

  void _leaveSportActivity() {
    if (!_playerSportActivity.isPlaying) return;
    HapticFeedback.selectionClick();
    setState(() {
      _playerSportActivity = PlayerSportActivity.none;
      _playerSportSide = 0;
    });
    LobbyPresenceService.instance.updateLocalPlayerState(
      sportActivityId: '',
      sportCourtSide: 0,
      forceImmediateBroadcast: true,
    );
  }

  void _setPlayerRestState(
    PlayerRestState nextState, {
    LobbyRestSpot? snapToSpot,
  }) {
    HapticFeedback.selectionClick();

    if (!nextState.isResting) {
      LobbyAudioService.instance.playSitOrRest();
      setState(() {
        if (_activeRestSpot != null) {
          _playerPos = _activeRestSpot!.standPosition;
          _activeRestSpot = null;
        }
        _playerRestState = PlayerRestState.none;
        _playerSportActivity = PlayerSportActivity.none;
        _playerSportSide = 0;
      });
      LobbyPresenceService.instance.updateLocalPlayerState(
        position: _playerPos,
        facing: _playerFacing,
        isWalking: _playerIsWalking,
        restState: _playerRestState,
        sportActivityId: '',
        sportCourtSide: 0,
        forceImmediateBroadcast: true,
      );
      return;
    }

    final spot = snapToSpot ?? _findNearbyRestSpot();
    if (spot == null) {
      LobbyAudioService.instance.playQuizWrong();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '🪑 Walk up to or tap any chair, bench, or desk to sit, nap, or sleep!',
          ),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    // Enforce Personal Student Classroom Table Exclusive Lock!
    if (!canStudentSitAtSpot(
      spotId: spot.id,
      studentId: widget.session.id,
      preferredDeskSpotId:
          LobbyDataService.instance.progress.assignedDeskSpotId,
      isFaculty: widget.session.isFaculty,
    )) {
      final ownerName = _ownerNameOfDesk(spot.id);
      LobbyAudioService.instance.playQuizWrong();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ownerName != null
                ? '🔒 This desk belongs to $ownerName! Tap an open desk to claim yours.'
                : '🪑 Tap Interact on this desk to claim it as your Personal Desk first!',
          ),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
      return;
    }

    var effectiveState = nextState;
    if (effectiveState == PlayerRestState.sleeping && !spot.canSleepFlat) {
      effectiveState = PlayerRestState.napping;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '😪 Chairs & desks support Sitting or Desk Naps. Find a bench or sofa to lay down & Sleep!',
          ),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 2),
        ),
      );
    }

    LobbyAudioService.instance.playSitOrRest();
    setState(() {
      _activeRestSpot = spot;
      _playerPos = spot.position;
      _playerFacing = spot.facing;
      _playerRestState = effectiveState;
      _playerSportActivity = PlayerSportActivity.none;
      _playerSportSide = 0;
      _activePath = const [];
      _playerIsWalking = false;
    });
    LobbyPresenceService.instance.updateLocalPlayerState(
      position: _playerPos,
      facing: _playerFacing,
      isWalking: _playerIsWalking,
      restState: _playerRestState,
      sportActivityId: '',
      sportCourtSide: 0,
      forceImmediateBroadcast: true,
    );
  }

  Future<void> _openThoughtBubbleModal({LobbyPeerStudent? peer}) async {
    _pressedKeys.clear();
    // Check if there is a nearby live online player or peer student even if not explicitly passed
    LobbyPeerStudent? targetPeer = peer;
    if (targetPeer == null) {
      for (final rp in LobbyPresenceService.instance.playersForRoom(_currentRoom)) {
        if ((_playerPos - rp.currentPos).distance <= 140.0) {
          targetPeer = LobbyPeerStudent(
            id: 'live_${rp.userId}',
            name: rp.nickname,
            roleTag: rp.isFaculty ? 'Live Teacher 🟢' : 'Live Classmate 🟢',
            presetName: rp.look.presetName,
            room: _currentRoom,
            x: rp.currentPos.dx,
            y: rp.currentPos.dy,
            defaultThought:
                rp.thoughtText ?? 'Online in ${_currentRoom.shortLabel}',
            sampleReplies: const [],
          );
          break;
        }
      }
    }
    if (targetPeer == null && _showOfflineBots) {
      for (final p in peersForRoom(_currentRoom)) {
        if ((_playerPos - p.position).distance <= 120.0) {
          targetPeer = p;
          break;
        }
      }
    }

    final result = await showThoughtBubbleComposerModal(
      context: context,
      playerName: _playerNickname,
      isFaculty: widget.session.isFaculty,
      currentRoom: _currentRoom,
      nearbyPeer: targetPeer,
      currentThought: _playerThoughtText,
    );
    if (!mounted || result == null) return;

    if (result.trim().isEmpty) {
      setState(() {
        _playerThoughtText = null;
        _playerThoughtUntilMs = 0;
      });
      LobbyPresenceService.instance.updateLocalPlayerState(
        thoughtText: '',
        thoughtUntilMs: 0,
        forceImmediateBroadcast: true,
      );
      return;
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final clean = result.trim();
    setState(() {
      _playerThoughtText = clean;
      _playerThoughtUntilMs = nowMs + 14000; // Visible for 14 seconds
    });

    LobbyPresenceService.instance.updateLocalPlayerState(
      thoughtText: clean,
      thoughtUntilMs: _playerThoughtUntilMs,
      forceImmediateBroadcast: true,
    );

    LobbyDataService.instance.recordThoughtBubble(
      senderName: _playerNickname,
      senderRole: widget.session.isFaculty ? 'Teacher' : 'Student',
      roomName: _currentRoom.shortLabel,
      text: clean,
      isFromPeer: false,
    );

    // If an offline practice classmate peer is nearby, let them respond with a friendly Thought Bubble!
    if (targetPeer != null && targetPeer.sampleReplies.isNotEmpty) {
      final peerObj = targetPeer;
      Future.delayed(const Duration(milliseconds: 900), () {
        if (!mounted) return;
        final reply = peerObj.sampleReplies[
            DateTime.now().second % peerObj.sampleReplies.length];
        setState(() {
          _activePeerThoughts[peerObj.id] = reply;
        });
        LobbyDataService.instance.recordThoughtBubble(
          senderName: peerObj.name,
          senderRole: peerObj.roleTag,
          roomName: _currentRoom.shortLabel,
          text: reply.replaceFirst('💭 ', ''),
          isFromPeer: true,
        );
      });
    }
  }

  Offset _clampCameraToWorld(Offset target, Size viewportSize, double zoom) {
    if (viewportSize.isEmpty) return target;
    final bounds = _currentRoom.roomBounds;
    final halfViewW = (viewportSize.width / 2) / zoom;
    final halfViewH = (viewportSize.height / 2) / zoom;

    double clampedX;
    if (halfViewW * 2 >= bounds.width) {
      clampedX = bounds.center.dx;
    } else {
      clampedX = target.dx.clamp(bounds.left + halfViewW, bounds.right - halfViewW);
    }

    double clampedY;
    if (halfViewH * 2 >= bounds.height + 64) {
      clampedY = bounds.center.dy;
    } else {
      clampedY = target.dy.clamp(
        math.max(halfViewH, bounds.top - 48),
        math.min(kLobbyWorldHeight - halfViewH, bounds.bottom + 24),
      );
    }

    return Offset(clampedX, clampedY);
  }

  Offset _screenInputToWorldInput(Offset screenVec, double rotRad) {
    if (rotRad.abs() <= 0.001 || screenVec == Offset.zero) return screenVec;
    final c = math.cos(-rotRad);
    final s = math.sin(-rotRad);
    return Offset(
      screenVec.dx * c - screenVec.dy * s,
      screenVec.dx * s + screenVec.dy * c,
    );
  }

  Offset _readKeyboardVector() {
    var dx = 0.0;
    var dy = 0.0;
    if (_pressedKeys.contains(LogicalKeyboardKey.keyA) ||
        _pressedKeys.contains(LogicalKeyboardKey.arrowLeft)) {
      dx -= 1.0;
    }
    if (_pressedKeys.contains(LogicalKeyboardKey.keyD) ||
        _pressedKeys.contains(LogicalKeyboardKey.arrowRight)) {
      dx += 1.0;
    }
    if (_pressedKeys.contains(LogicalKeyboardKey.keyW) ||
        _pressedKeys.contains(LogicalKeyboardKey.arrowUp)) {
      dy -= 1.0;
    }
    if (_pressedKeys.contains(LogicalKeyboardKey.keyS) ||
        _pressedKeys.contains(LogicalKeyboardKey.arrowDown)) {
      dy += 1.0;
    }
    if (dx == 0.0 && dy == 0.0) return Offset.zero;
    final len = Offset(dx, dy).distance;
    return Offset(dx / len, dy / len);
  }

  AvatarFacing _facingFromVector(Offset v, AvatarFacing fallback) {
    if (v.distanceSquared < 0.001) return fallback;
    if (v.dx.abs() >= v.dy.abs()) {
      return v.dx >= 0 ? AvatarFacing.right : AvatarFacing.left;
    } else {
      return v.dy >= 0 ? AvatarFacing.down : AvatarFacing.up;
    }
  }

  /// Moves the player by [delta] against [solids] with:
  /// 1. Compact `roomBounds` perimeter clamping
  /// 2. Slimmer ankle hitbox (`20x12 px`) so narrow chair/table gaps are never a trap
  /// 3. **Anti-Stuck Depenetration Protocol**: if `current` already overlaps any solid,
  ///    pushes the player out along the shortest escape vector or allows any movement
  ///    that increases distance from the overlapping solid's center!
  /// 4. **Furniture Anti-Bump Beveled Corner-Sliding** (`±18px` perpendicular whiskers).
  Offset _moveWithSlidingCollision(
      Offset current, Offset delta, List<Rect> solids) {
    final bounds = _currentRoom.roomBounds;
    final minX = bounds.left + 16.0;
    final maxX = bounds.right - 16.0;
    final minY = bounds.top + 8.0;
    final maxY = bounds.bottom - 12.0;

    var nextX = (current.dx + delta.dx).clamp(minX, maxX);
    var nextY = (current.dy + delta.dy).clamp(minY, maxY);

    Rect footBoxAt(double x, double y) => Rect.fromCenter(
          center: Offset(x, y),
          width: 20.0,
          height: 12.0,
        );

    bool collidesAt(double x, double y) {
      final fb = footBoxAt(x, y);
      for (final s in solids) {
        if (fb.overlaps(s)) return true;
      }
      return false;
    }

    // Anti-Stuck Depenetration: if the player is ALREADY overlapping a solid at `current`,
    // find the nearest non-colliding radial point or allow movement away from the solid center!
    if (collidesAt(current.dx, current.dy)) {
      if (!collidesAt(nextX, nextY)) {
        return Offset(nextX, nextY);
      }
      for (var radius = 6.0; radius <= 48.0; radius += 6.0) {
        for (var angle = 0.0; angle < math.pi * 2; angle += math.pi / 4) {
          final ex = (current.dx + math.cos(angle) * radius).clamp(minX, maxX);
          final ey = (current.dy + math.sin(angle) * radius).clamp(minY, maxY);
          if (!collidesAt(ex, ey)) {
            return Offset(ex, ey);
          }
        }
      }
      return Offset(nextX, nextY);
    }

    const whiskers = <double>[6.0, -6.0, 12.0, -12.0, 18.0, -18.0, 24.0, -24.0];

    if (collidesAt(nextX, current.dy)) {
      var slidCornerY = false;
      if (delta.dx.abs() > 0.05) {
        for (final wy in whiskers) {
          final probeY = (current.dy + wy).clamp(minY, maxY);
          if (!collidesAt(nextX, probeY)) {
            final nudge =
                wy.sign * math.min(delta.dx.abs() * 0.95, wy.abs());
            final candidateY = (current.dy + nudge).clamp(minY, maxY);
            if (!collidesAt(current.dx, candidateY)) {
              nextY = candidateY;
              if (collidesAt(nextX, nextY)) {
                nextX = current.dx;
              }
              slidCornerY = true;
              break;
            }
          }
        }
      }
      if (!slidCornerY) {
        nextX = current.dx;
      }
    }

    if (collidesAt(nextX, nextY)) {
      var slidCornerX = false;
      if (delta.dy.abs() > 0.05) {
        for (final wx in whiskers) {
          final probeX = (current.dx + wx).clamp(minX, maxX);
          if (!collidesAt(probeX, nextY)) {
            final nudge =
                wx.sign * math.min(delta.dy.abs() * 0.95, wx.abs());
            final candidateX = (current.dx + nudge).clamp(minX, maxX);
            if (!collidesAt(candidateX, current.dy)) {
              nextX = candidateX;
              if (collidesAt(nextX, nextY)) {
                nextY = current.dy;
              }
              slidCornerX = true;
              break;
            }
          }
        }
      }
      if (!slidCornerX) {
        nextY = current.dy;
      }
    }
    return Offset(nextX, nextY);
  }

  void _onGameTick(double dt) {
    if (!mounted || _loading || _routePaused) return;

    _worldTimeSec += dt;
    final service = LobbyDataService.instance;
    final chests = service.subjectChests;
    final current2HrWindow =
        DateTime.now().millisecondsSinceEpoch ~/ (2 * 60 * 60 * 1000);

    if (_cachedRoomForSolids != _currentRoom ||
        _cachedChestCountForSolids != chests.length ||
        _cached2HourWindowForSolids != current2HrWindow) {
      _cachedRoomForSolids = _currentRoom;
      _cachedChestCountForSolids = chests.length;
      _cached2HourWindowForSolids = current2HrWindow;
      _cachedSolids = buildLobbySolids(chests, room: _currentRoom);
      _cachedZones = buildActiveInteractiveZones(
        chests,
        room: _currentRoom,
        localAssignedDeskSpotId: _myAssignedDeskSpotId,
      );
    }
    final sportsSvc = LobbySportsMatchService.instance;
    final activeSportsMatch = _currentRoom == LobbyRoomId.sportsComplex
        ? sportsSvc.localActiveMatch
        : null;
    final lockedCourtSolids = _currentRoom == LobbyRoomId.sportsComplex
        ? sportsSvc.lockedCourtSolidsForUser(widget.session.id)
        : const <Rect>[];
    // Bug #6 fix: if a bystander is standing inside a court when another group starts a match,
    // smoothly step them out to the nearest clear sideline so they never get trapped!
    if (activeSportsMatch == null && lockedCourtSolids.isNotEmpty) {
      for (final lockedRect in lockedCourtSolids) {
        if (lockedRect.contains(_playerPos)) {
          final dTop = (_playerPos.dy - lockedRect.top).abs();
          final dBot = (lockedRect.bottom - _playerPos.dy).abs();
          final dRight = (lockedRect.right - _playerPos.dx).abs();
          if (dTop <= dBot && dTop <= dRight) {
            _playerPos = Offset(_playerPos.dx, lockedRect.top - 22.0);
          } else if (dBot <= dRight) {
            _playerPos = Offset(_playerPos.dx, lockedRect.bottom + 22.0);
          } else {
            _playerPos = Offset(lockedRect.right + 22.0, _playerPos.dy);
          }
          _activePath = const [];
          break;
        }
      }
    }
    final solids = lockedCourtSolids.isEmpty
        ? _cachedSolids
        : <Rect>[..._cachedSolids, ...lockedCourtSolids];

    // Refresh device-clock daylight/nighttime state every ~30 real seconds
    var daylightPhaseChanged = false;
    _daylightCheckAccum += dt;
    if (_daylightCheckAccum >= 30.0) {
      _daylightCheckAccum = 0.0;
      final nextLight = CampusDaylightState.resolve(mode: _daylightMode);
      if (nextLight.periodLabel != _daylightState.periodLabel ||
          (nextLight.nightFactor - _daylightState.nightFactor).abs() > 0.02) {
        _daylightState = nextLight;
        daylightPhaseChanged = true;
      }
    }

    // 1. Determine movement vector: Keyboard / Joystick overrides Tap-to-Walk path.
    //    During Vertical Sports Match View, rotate screen-space joystick/WASD by `-_cameraRotationRad`
    //    so UP always moves toward the net and LEFT/RIGHT always move screen-left/screen-right!
    final kbVec = _readKeyboardVector();
    final manualVec =
        _joystickVector != Offset.zero ? _joystickVector : kbVec;
    final sportsWorldMove = activeSportsMatch != null
        ? _screenInputToWorldInput(manualVec, _cameraRotationRad)
        : Offset.zero;

    // 1a. Tick 60 FPS Unity-grade 2.5D Casual Sports Complex Match Engine!
    final sportsMoved = _currentRoom == LobbyRoomId.sportsComplex &&
        sportsSvc.tick(
          dt,
          localMoveInput: sportsWorldMove,
        );

    var moveDelta = Offset.zero;
    var walking = false;
    var sportEnded = false;

    if (activeSportsMatch != null) {
      // While participating in a Sports Court match, player movement is controlled
      // strictly inside their team's court half by `LobbySportsMatchService`!
      final mySlot = sportsSvc.localPlayerSlot;
      if (mySlot != null) {
        _playerPos = mySlot.pos;
        _playerFacing = mySlot.facing;
        walking = mySlot.isWalking;
      }
      _activePath = const [];
      _pendingZoneToTrigger = null;
      _playerRestState = PlayerRestState.none;
      _activeRestSpot = null;
    } else if (manualVec != Offset.zero) {
      // Automatically dismount onto `standPosition` if the player was sitting/napping/sleeping
      if (_playerRestState.isResting) {
        if (_activeRestSpot != null) {
          _playerPos = _activeRestSpot!.standPosition;
          _activeRestSpot = null;
        }
        _playerRestState = PlayerRestState.none;
      }
      if (_playerSportActivity.isPlaying) {
        _playerSportActivity = PlayerSportActivity.none;
        _playerSportSide = 0;
        sportEnded = true;
      }
      _activePath = const [];
      _pendingZoneToTrigger = null;
      moveDelta = manualVec * (kPlayerMoveSpeed * dt);
      _playerFacing = _facingFromVector(manualVec, _playerFacing);
      walking = true;
    } else if (_activePath.isNotEmpty) {
      if (_playerRestState.isResting) {
        if (_activeRestSpot != null) {
          _playerPos = _activeRestSpot!.standPosition;
          _activeRestSpot = null;
        }
        _playerRestState = PlayerRestState.none;
      }
      if (_playerSportActivity.isPlaying) {
        _playerSportActivity = PlayerSportActivity.none;
        _playerSportSide = 0;
        sportEnded = true;
      }
      final target = _activePath.first;
      final toTarget = target - _playerPos;
      final dist = toTarget.distance;
      final stepDist = kPlayerMoveSpeed * dt;

      if (dist <= stepDist + 2.0) {
        _playerPos = _moveWithSlidingCollision(_playerPos, toTarget, solids);
        _activePath = _activePath.sublist(1);
        walking = _activePath.isNotEmpty;
      } else {
        final dir = toTarget / dist;
        moveDelta = dir * stepDist;
        _playerFacing = _facingFromVector(dir, _playerFacing);
        walking = true;
      }
    }

    if (moveDelta != Offset.zero) {
      final prev = _playerPos;
      _playerPos = _moveWithSlidingCollision(_playerPos, moveDelta, solids);
      if ((_playerPos - prev).distanceSquared < 0.05 &&
          _activePath.isNotEmpty) {
        _activePath = const [];
        walking = false;
      }
    }

    if (walking) {
      LobbyAudioService.instance.playStep();
    }

    final wasWalking = _playerIsWalking;
    _playerIsWalking = walking;

    // 2. Responsive HD Sports Camera Rig (Portrait = Vertical Court View `±90°`;
    //    Landscape = Full-Widescreen Horizontal Broadcast View `0°` so courts NEVER shrink!):
    final prevCamera = _cameraCenter;
    final prevZoom = _cameraZoom;
    final prevRot = _cameraRotationRad;
    final activeCanvasSize = _lastCanvasViewportSize.isEmpty
        ? _lastViewportSize
        : _lastCanvasViewportSize;
    double smoothAlpha(double base60HzAlpha) =>
        (1.0 - math.pow(1.0 - base60HzAlpha, dt * 60.0))
            .toDouble()
            .clamp(0.02, 1.0);
    if (activeSportsMatch != null && !activeCanvasSize.isEmpty) {
      final isLandCanvas = activeCanvasSize.width > activeCanvasSize.height;
      final localTeam = sportsSvc.localPlayerSlot?.team ?? 0;

      if (isLandCanvas) {
        // LANDSCAPE WIDESCREEN: Keep horizontal (`0°`) so the ENTIRE court fills the wide screen huge & HD!
        _cameraRotationRad =
            ui.lerpDouble(_cameraRotationRad, 0.0, smoothAlpha(0.24))!;
        if (_cameraRotationRad.abs() <= 0.004) _cameraRotationRad = 0.0;

        final court = activeSportsMatch.courtBounds.inflate(16.0);
        final availW = math.max(240.0, activeCanvasSize.width - 26.0);
        final availH = math.max(170.0, activeCanvasSize.height - 14.0);
        final fitX = availW / court.width;
        final fitY = availH / court.height;
        final targetCourtZoom = math.min(fitX, fitY).clamp(1.02, 2.65);

        _cameraZoom =
            ui.lerpDouble(_cameraZoom, targetCourtZoom, smoothAlpha(0.16))!;
        _cameraCenter =
            Offset.lerp(_cameraCenter, court.center, smoothAlpha(0.18)) ??
                court.center;
      } else {
        // PORTRAIT PHONE: Smooth Vertical Court View (`±90°`, YOUR team always at the bottom facing UP!)
        final targetRot = localTeam == 1 ? (math.pi / 2) : (-math.pi / 2);
        _cameraRotationRad =
            ui.lerpDouble(_cameraRotationRad, targetRot, smoothAlpha(0.22))!;

        final court = activeSportsMatch.courtBounds.inflate(22.0);
        const bottomControlsReservePx = 118.0;
        final availW = math.max(170.0, activeCanvasSize.width - 14.0);
        final availH = math.max(
          180.0,
          activeCanvasSize.height - bottomControlsReservePx - 10.0,
        );
        // In Vertical View (`±90°`), world `court.height` spans Screen Width and `court.width` spans Screen Height!
        final fitX = availW / court.height;
        final fitY = availH / court.width;
        final targetCourtZoom = math.min(fitX, fitY).clamp(0.88, 2.50);

        final worldUp = Offset(
          -math.sin(targetRot),
          -math.cos(targetRot),
        );
        final shiftWorld = (bottomControlsReservePx * 0.45) / targetCourtZoom;
        final targetCenter = court.center - worldUp * shiftWorld;
        _cameraZoom =
            ui.lerpDouble(_cameraZoom, targetCourtZoom, smoothAlpha(0.16))!;
        _cameraCenter =
            Offset.lerp(_cameraCenter, targetCenter, smoothAlpha(0.18)) ??
                targetCenter;
      }
    } else {
      if (_cameraRotationRad.abs() > 0.004) {
        _cameraRotationRad =
            ui.lerpDouble(_cameraRotationRad, 0.0, smoothAlpha(0.22))!;
        if (_cameraRotationRad.abs() <= 0.004) _cameraRotationRad = 0.0;
      }
      if (!_userAdjustedZoom && !_lastViewportSize.isEmpty) {
        final isLand = _lastViewportSize.width > _lastViewportSize.height;
        final shortest =
            math.min(_lastViewportSize.width, _lastViewportSize.height);
        final normalZoom = isLand
            ? (shortest < 420 ? 1.18 : 1.28)
            : (shortest < 380 ? 1.05 : 1.15);
        _cameraZoom =
            ui.lerpDouble(_cameraZoom, normalZoom, smoothAlpha(0.14))!;
      }
      final desiredCamera =
          _clampCameraToWorld(_playerPos, _lastViewportSize, _cameraZoom);
      _cameraCenter =
          Offset.lerp(_cameraCenter, desiredCamera, smoothAlpha(0.16)) ??
              desiredCamera;
    }
    final cameraMoved = (_cameraCenter - prevCamera).distanceSquared > 0.04 ||
        (_cameraZoom - prevZoom).abs() > 0.002 ||
        (_cameraRotationRad - prevRot).abs() > 0.002;

    // 3. Advance fixed 10 FPS sprite animation cadence (refresh-rate independent!) & visual effects
    var animChanged = false;
    _animStepAccum += dt;
    while (_animStepAccum >= 0.1) {
      _animStepAccum -= 0.1;
      _animTick++;
      animChanged = true;
    }
    if (_tapPulseProgress < 1.0) {
      _tapPulseProgress = (_tapPulseProgress + dt * 2.2).clamp(0.0, 1.0);
      animChanged = true;
    }
    if (_waveBubbleProgress > 0.0) {
      _waveBubbleProgress = (_waveBubbleProgress + dt * 0.9).clamp(0.0, 1.0);
      if (_waveBubbleProgress >= 1.0) {
        _waveBubbleProgress = 0.0;
      }
      animChanged = true;
    }

    // Advance 60 FPS Unity + PixelFX Character Level-Up Celebration Act (2.6s duration!)
    if (_levelUpAnimProgress > 0.0) {
      _levelUpAnimProgress = (_levelUpAnimProgress + dt / 2.6).clamp(0.0, 1.0);
      if (_levelUpAnimProgress >= 1.0) {
        _levelUpAnimProgress = 0.0;
      }
      animChanged = true;
    }

    // Auto-expire & clear held food/drink treats over time so they disappear cleanly for everyone!
    var treatExpiredNow = false;
    if (service.progress.activeTreatId != null &&
        service.progress.activeTreatId!.isNotEmpty) {
      if (!service.progress.hasActiveTreat) {
        treatExpiredNow = true;
        unawaited(service.clearExpiredTreatIfNeeded());
        animChanged = true;
      } else {
        // Keep animating gradual sip/bite depletion cleanly
        animChanged = true;
      }
    }

    // Expire player Thought Bubble after timer
    if (_playerThoughtText != null &&
        _playerThoughtUntilMs > 0 &&
        DateTime.now().millisecondsSinceEpoch >= _playerThoughtUntilMs) {
      _playerThoughtText = null;
      _playerThoughtUntilMs = 0;
      animChanged = true;
    }

    // 3b. Advance 60 FPS remote player position interpolation (with obstacle clamping) & sync local player state
    final remoteMoved = LobbyPresenceService.instance.tickInterpolation(
      dt,
      _currentRoom,
      roomSolids: solids,
    );
    // 3c. Advance 60 FPS autonomous walking & talking AI Subject Teachers + Staff NPCs (`msitarzewski/agency-agents`)
    final agentsMoved = LobbyAgencyAgentsService.instance.tick(
      dt,
      room: _currentRoom,
      playerPos: _playerPos,
    );
    if (agentsMoved) {
      _cachedZones = buildActiveInteractiveZones(
        chests,
        room: _currentRoom,
        localAssignedDeskSpotId: _myAssignedDeskSpotId,
      );
    }

    final liveVelocity =
        (walking && dt > 0.0001) ? (moveDelta / dt) : Offset.zero;
    LobbyPresenceService.instance.updateLocalPlayerState(
      nickname: _playerNickname,
      look: _playerLook,
      equippedBadgeIcon: service.progress.equippedBadge?.badgeIcon,
      room: _currentRoom,
      position: _playerPos,
      velocity: liveVelocity,
      facing: _playerFacing,
      isWalking: _playerIsWalking,
      restState: _playerRestState,
      sportActivityId:
          _playerSportActivity.isPlaying ? _playerSportActivity.name : '',
      sportCourtSide: _playerSportSide,
      activeTreatId:
          service.progress.hasActiveTreat ? service.progress.activeTreatId : '',
      thoughtText: _playerThoughtText,
      thoughtUntilMs: _playerThoughtUntilMs,
      forceImmediateBroadcast: sportEnded || treatExpiredNow,
    );

    // 4. Update nearest InteractiveZone within radius in `_currentRoom`
    final allZones = _cachedZones;
    InteractiveZone? nearest;
    var bestDist = 999999.0;
    for (final z in allZones) {
      if (!_showOfflineBots && z.kind == InteractiveZoneKind.peerStudent) {
        continue;
      }
      final d = (_playerPos - z.center).distance;
      if (d <= z.radius && d < bestDist) {
        bestDist = d;
        nearest = z;
      }
    }

    // Also include live online players in `_currentRoom` as interactive proximity targets!
    for (final rp in LobbyPresenceService.instance.playersForRoom(_currentRoom)) {
      final d = (_playerPos - rp.currentPos).distance;
      if (d <= 115.0 && d < bestDist) {
        bestDist = d;
        nearest = InteractiveZone(
          id: 'zone_live_${rp.userId}',
          label: 'Chat with ${rp.nickname} 💭',
          subtitle: rp.isFaculty
              ? 'Live Online Teacher — Tap to send Thought Bubble!'
              : 'Live Online Classmate — Tap to send Thought Bubble!',
          kind: InteractiveZoneKind.peerStudent,
          x: rp.currentPos.dx,
          y: rp.currentPos.dy,
          radius: 115.0,
          accentColor: rp.isFaculty ? 0xFFFACC15 : 0xFF10B981,
          room: _currentRoom,
          peerStudentId: 'live_${rp.userId}',
        );
      }
    }

    final zoneChanged = _highlightedZone?.id != nearest?.id;
    _highlightedZone = nearest;

    // 4b. Auto-trigger `_pendingZoneToTrigger` ONLY when actually within reach (no distant teleport!)
    if (_pendingZoneToTrigger != null) {
      var pending = _pendingZoneToTrigger!;
      for (final z in allZones) {
        if (z.id == pending.id) {
          pending = z;
          _pendingZoneToTrigger = z;
          break;
        }
      }
      final distToPending = (_playerPos - pending.center).distance;
      if (distToPending <= pending.radius + 16.0) {
        _pendingZoneToTrigger = null;
        _activePath = const [];
        _playerIsWalking = false;
        _highlightedZone = pending;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _triggerInteract();
          }
        });
      } else if (_activePath.isEmpty) {
        // Blocked or path interrupted before reaching destination — cancel cleanly
        _pendingZoneToTrigger = null;
      }
    }

    final hasAmbient60FpsScene = _currentRoom == LobbyRoomId.park ||
        _currentRoom == LobbyRoomId.sportsComplex ||
        _playerSportActivity.isPlaying ||
        _playerRestState.isResting ||
        sportsMoved ||
        _daylightState.isNight;

    if (zoneChanged || (wasWalking != walking) || sportEnded || daylightPhaseChanged) {
      // Only rebuild HUD widget tree when proximity target, walk, sport, or daylight phase changes
      setState(() {});
    } else if (walking ||
        cameraMoved ||
        animChanged ||
        remoteMoved ||
        agentsMoved ||
        hasAmbient60FpsScene) {
      // 60 FPS canvas-only repaint (zero full-screen HUD widget rebuilds!)
      _worldRepaintTick.value++;
    }
  }

  void _handleCanvasTapUp(TapUpDetails details, Size viewportSize) {
    // Ignore tap-to-walk on the canvas while inside an active Sports Court match!
    if (LobbySportsMatchService.instance.isLocalPlayerInMatch) return;
    _keyboardFocusNode.requestFocus();
    final local = details.localPosition;
    final worldX =
        (local.dx - viewportSize.width / 2) / _cameraZoom + _cameraCenter.dx;
    final worldY =
        (local.dy - viewportSize.height / 2) / _cameraZoom + _cameraCenter.dy;
    final worldTap = Offset(worldX, worldY);

    // 1. Check if the user tapped on ANY interactive zone (furniture, desk, NPC, door, shop, radio, group study)
    InteractiveZone? tappedZone;
    var bestTapDist = 999999.0;
    for (final z in _cachedZones) {
      if (!_showOfflineBots && z.kind == InteractiveZoneKind.peerStudent) {
        continue;
      }
      final hitRadius = math.max(54.0, z.radius * 0.65);
      final d = (worldTap - z.center).distance;
      if (d <= hitRadius && d < bestTapDist) {
        bestTapDist = d;
        tappedZone = z;
      }
    }

    // If user tapped a zone and is already within reach, trigger it immediately!
    if (tappedZone != null &&
        (_playerPos - tappedZone.center).distance <= tappedZone.radius + 16.0) {
      _pendingZoneToTrigger = null;
      _highlightedZone = tappedZone;
      _triggerInteract();
      return;
    }

    // Also if user tapped the currently highlighted zone within range, trigger it immediately!
    if (_highlightedZone != null &&
        (worldTap - _highlightedZone!.center).distance <=
            _highlightedZone!.radius * 0.85) {
      _pendingZoneToTrigger = null;
      _triggerInteract();
      return;
    }

    final startPos = (_playerRestState.isResting && _activeRestSpot != null)
        ? _activeRestSpot!.standPosition
        : _playerPos;
    final chests = LobbyDataService.instance.subjectChests;
    final baseSolids = buildLobbySolids(chests, room: _currentRoom);
    final solids = _currentRoom == LobbyRoomId.sportsComplex
        ? <Rect>[
            ...baseSolids,
            ...LobbySportsMatchService.instance
                .lockedCourtSolidsForUser(widget.session.id),
          ]
        : baseSolids;
    final nav = LobbyNavGrid(
      cols: kLobbyCols,
      rows: kLobbyRows,
      solids: solids,
    );

    // If user tapped a distant interactive zone (chair, desk, NPC, door, shop), walk right up to it and auto-trigger!
    Offset goalPoint = worldTap;
    if (tappedZone != null) {
      if (tappedZone.kind == InteractiveZoneKind.restSpot &&
          tappedZone.restSpotId != null) {
        final spots = restSpotsForRoom(_currentRoom)
            .where((r) => r.id == tappedZone!.restSpotId)
            .toList();
        if (spots.isNotEmpty) {
          goalPoint = spots.first.standPosition;
        } else {
          goalPoint = tappedZone.center;
        }
      } else {
        goalPoint = tappedZone.center;
      }
    }

    final path = nav.findPath(startPos, goalPoint);
    setState(() {
      _tapPulseTarget = worldTap;
      _tapPulseProgress = 0.0;
      _pendingZoneToTrigger = tappedZone;
      _playerSportActivity = PlayerSportActivity.none;
      _playerSportSide = 0;
      if (path.isNotEmpty) {
        if (_activeRestSpot != null) {
          _playerPos = _activeRestSpot!.standPosition;
          _activeRestSpot = null;
        }
        _playerRestState = PlayerRestState.none;
        _activePath = path;
      } else if (tappedZone != null &&
          (_playerPos - tappedZone.center).distance <= tappedZone.radius + 20.0) {
        // Direct fallback ONLY when already adjacent
        _highlightedZone = tappedZone;
        _pendingZoneToTrigger = null;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _triggerInteract();
        });
      } else {
        _pendingZoneToTrigger = null;
      }
    });
  }

  Future<void> _openAvatarCustomizer(
      {bool isFirstTimeOnboarding = false}) async {
    _pressedKeys.clear();
    final equippedBadgeIcon =
        LobbyDataService.instance.progress.equippedBadge?.badgeIcon;
    final result = await showLobbyAvatarCustomizerModal(
      context: context,
      initialLook: _playerLook,
      initialNickname: _playerNickname,
      isFaculty: widget.session.isFaculty,
      studentId: widget.session.id,
      equippedBadgeIcon: equippedBadgeIcon,
      isFirstTimeOnboarding: isFirstTimeOnboarding,
    );
    if (result != null && mounted) {
      final safeLook = LobbyShopService.instance.sanitizeLookForUnlocked(
        result.look,
        isFaculty: widget.session.isFaculty,
      );
      await AvatarSpriteCache.instance.saveLook(widget.session.id, safeLook);
      await AvatarSpriteCache.instance
          .saveNickname(widget.session.id, result.nickname);
      await AvatarSpriteCache.instance
          .markOnboardingCompleted(widget.session.id);

      final newSheet =
          await AvatarSpriteCache.instance.resolveLookSpriteSheet(safeLook);
      if (mounted) {
        setState(() {
          _playerLook = safeLook;
          _playerNickname = result.nickname;
          _playerSheet = newSheet;
        });
        LobbyPresenceService.instance.updateLocalPlayerState(
          nickname: result.nickname,
          look: safeLook,
          equippedBadgeIcon: equippedBadgeIcon,
          forceImmediateBroadcast: true,
        );
      }
    }
  }

  Future<void> _openCampusShop({String? initialCategory}) async {
    _pressedKeys.clear();
    final updatedLook = await showCampusShopModal(
      context: context,
      currentLook: _playerLook,
      isFaculty: widget.session.isFaculty,
      initialCategory: initialCategory,
      studentId: widget.session.id,
      studentName: _playerNickname,
    );
    if (!mounted) return;
    _refreshZoneCacheNow();
    if (updatedLook != null) {
      final safeLook = LobbyShopService.instance.sanitizeLookForUnlocked(
        updatedLook,
        isFaculty: widget.session.isFaculty,
      );
      await AvatarSpriteCache.instance.saveLook(widget.session.id, safeLook);
      final newSheet =
          await AvatarSpriteCache.instance.resolveLookSpriteSheet(safeLook);
      if (mounted) {
        setState(() {
          _playerLook = safeLook;
          _playerSheet = newSheet;
        });
        LobbyPresenceService.instance.updateLocalPlayerState(
          look: safeLook,
          forceImmediateBroadcast: true,
        );
      }
    } else {
      LobbyPresenceService.instance.updateLocalPlayerState(
        forceImmediateBroadcast: true,
      );
    }
  }

  Future<void> _openCampusRadio() async {
    _pressedKeys.clear();
    await showCampusRadioModal(
      context: context,
      playerName: _playerNickname,
      onStationBroadcastChanged: () {
        LobbyPresenceService.instance.broadcastCampusRadioOrModerationUpdate();
      },
    );
  }

  Future<void> _openTeacherModeration() async {
    _pressedKeys.clear();
    await showTeacherModerationModal(
      context: context,
      teacherName: _playerNickname,
      currentRoom: _currentRoom,
      onModerationChanged: () {
        LobbyPresenceService.instance.broadcastCampusRadioOrModerationUpdate();
      },
    );
  }

  Future<void> _openSovereignStoryMode() async {
    _pressedKeys.clear();
    _routePaused = true;
    _lastTickElapsed = Duration.zero;
    _gameTicker?.muted = true;
    final wasRadioListening = LobbyRadioService.instance.isListeningLocally;
    if (wasRadioListening) {
      LobbyRadioService.instance.setLocalListening(false);
    }
    LobbyPresenceService.instance.setPausedForOverlay(true);
    HapticFeedback.heavyImpact();
    LobbyAudioService.instance.playGbaEncounterSwirl();
    // Lock Landscape cleanly before entering Story Mode so all 6 dungeon touch controls fit uncramped!
    await SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    try {
      await Navigator.of(context).push(
        PageRouteBuilder<void>(
          transitionDuration: const Duration(milliseconds: 420),
          pageBuilder: (ctx, anim, secAnim) => FadeTransition(
            opacity: anim,
            child: SovereignDungeonScreen(
              session: widget.session,
              playerNickname: _playerNickname,
              playerLook: _playerLook,
            ),
          ),
        ),
      );
    } finally {
      _routePaused = false;
      _lastTickElapsed = Duration.zero;
      _gameTicker?.muted = _appPaused;
      _restoreLobbyOrientations();
      LobbyPresenceService.instance.setPausedForOverlay(false);
      if (wasRadioListening && mounted) {
        LobbyRadioService.instance.setLocalListening(true);
      }
    }
    if (mounted) {
      setState(() {});
    }
  }

  void _triggerWave() {
    HapticFeedback.lightImpact();
    LobbyAudioService.instance.playWaveEmote();
    setState(() {
      _waveBubbleProgress = 0.01;
    });
    LobbyPresenceService.instance.updateLocalPlayerState(
      triggerWave: true,
      forceImmediateBroadcast: true,
    );
  }

  Future<void> _openSportsMatchModal({PlayerSportActivity? initialSport}) async {
    _pressedKeys.clear();
    await showSportsMatchSetupModal(
      context: context,
      localUserId: widget.session.id,
      localNickname: _playerNickname,
      localLook: _playerLook,
      initialSport: initialSport,
      onOpenGearShop: () {
        final cat = initialSport == PlayerSportActivity.tableTennis
            ? 'sport_table_tennis'
            : (initialSport == PlayerSportActivity.sepakTakraw
                ? 'sport_sepak_takraw'
                : 'sport_badminton');
        _openCampusShop(initialCategory: cat);
      },
    );
  }

  Future<void> _openTreatVendor(String vendorKind) async {
    _pressedKeys.clear();
    final bought = await showCampusTreatVendorModal(
      context: context,
      vendorKind: vendorKind,
      isFaculty: widget.session.isFaculty,
    );
    if (bought == null || !mounted) return;
    HapticFeedback.mediumImpact();
    LobbyAudioService.instance.playShopPurchase();
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final msg = '${bought.emoji} Enjoying ${bought.name}!';
    setState(() {
      _playerThoughtText = msg;
      _playerThoughtUntilMs = nowMs + 12000;
    });
    LobbyPresenceService.instance.updateLocalPlayerState(
      thoughtText: msg,
      thoughtUntilMs: nowMs + 12000,
      activeTreatId: bought.id,
      forceImmediateBroadcast: true,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _triggerInteract() async {
    final zone = _highlightedZone;
    if (zone == null) return;
    _pressedKeys.clear();

    switch (zone.kind) {
      case InteractiveZoneKind.doorPortal:
        if (zone.targetRoom != null) {
          _enterRoom(zone.targetRoom!, spawnOverride: zone.targetSpawn);
        }
        break;
      case InteractiveZoneKind.sportsCourt:
        final spot = findSportsCourtSpotById(zone.id);
        if (spot == null) break;
        final sports = LobbySportsMatchService.instance;
        if (sports.isCourtLockedForUser(spot.sport, widget.session.id)) {
          final currentMatch = sports.matchForCourt(spot.sport);
          LobbyAudioService.instance.playQuizWrong();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '🔒 This ${spot.sport.label} court is currently in use (${currentMatch?.rosterSummary ?? 'Live Match'})! Rest on the benches until they finish.',
              ),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 3),
            ),
          );
          break;
        }
        await _openSportsMatchModal(initialSport: spot.sport);
        break;
      case InteractiveZoneKind.streetVendorHotdog:
        await _openTreatVendor('hotdog');
        break;
      case InteractiveZoneKind.streetVendorPalamig:
        await _openTreatVendor('palamig');
        break;
      case InteractiveZoneKind.cafeteriaWardrobe:
        await _openCampusShop(initialCategory: 'outfit');
        break;
      case InteractiveZoneKind.cafeteriaDeskUpgrades:
        await _openCampusShop(initialCategory: 'table_chair');
        break;
      case InteractiveZoneKind.restSpot:
        final spot = restSpotsForRoom(_currentRoom).firstWhere(
          (r) => r.id == zone.restSpotId,
          orElse: () => LobbyRestSpot(
            id: 'fallback',
            label: zone.label,
            room: _currentRoom,
            x: zone.x,
            y: zone.y,
          ),
        );
        if (!canStudentSitAtSpot(
          spotId: spot.id,
          studentId: widget.session.id,
          preferredDeskSpotId:
              LobbyDataService.instance.progress.assignedDeskSpotId,
          isFaculty: widget.session.isFaculty,
        )) {
          final ownerName = _ownerNameOfDesk(spot.id);
          if (ownerName != null) {
            LobbyAudioService.instance.playQuizWrong();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  '🔒 This desk belongs to $ownerName! Claim an open desk in Grade 11 or Grade 12 Classroom instead.',
                ),
                behavior: SnackBarBehavior.floating,
                duration: const Duration(seconds: 3),
              ),
            );
            break;
          }
          // Desk is unoccupied — let the student claim it as their own personal desk!
          final deskGeo = classroomDeskGeometryForSpotId(spot.id);
          final claimLabel = deskGeo?.shortLabel ?? spot.label;
          final claimed = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              backgroundColor: const Color(0xFF0F172A),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: const BorderSide(color: Color(0xFFFACC15), width: 1.4),
              ),
              title: Text(
                '🪑 Claim $claimLabel?',
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                ),
              ),
              content: Text(
                'Claim $claimLabel as your personal desk? All your SpriteCast table designs will appear here for every classmate — even when you are in another room!',
                style: GoogleFonts.inter(color: Colors.white70, fontSize: 13),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: const Text('Cancel',
                      style: TextStyle(color: Colors.white60)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFACC15),
                    foregroundColor: Colors.black,
                  ),
                  onPressed: () => Navigator.of(ctx).pop(true),
                  child: const Text('Claim My Desk',
                      style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ],
            ),
          );
          if (claimed == true && mounted) {
            await LobbyDataService.instance.claimPersonalClassroomDesk(
              deskSpotId: spot.id,
              nickname: _playerNickname,
            );
            _refreshZoneCacheNow();
            LobbyPresenceService.instance.broadcastDeskOrDecorUpdate();
            LobbyAudioService.instance.playShopPurchase();
            _setPlayerRestState(PlayerRestState.sitting, snapToSpot: spot);
            if (!mounted) break;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('⭐ $claimLabel is now your Personal Desk!'),
                backgroundColor: const Color(0xFF065F46),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
          break;
        }
        final isPersonalTable = spot.id == _myAssignedDeskSpotId;
        final isGroupStudySeat = groupStudySpaceForRoom(_currentRoom)
            .seatSpotIds
            .contains(spot.id);
        final chosenRest = await showRestSpotActionModal(
          context: context,
          spotLabel: spot.label,
          currentState: _playerRestState,
          canSleepFlat: spot.canSleepFlat,
          isPersonalClassroomTable: isPersonalTable,
          isGroupStudySpace: isGroupStudySeat,
          onDecorateTable: isPersonalTable
              ? () => _openCampusShop(initialCategory: 'table_chair')
              : null,
          onOpenGroupChat:
              isGroupStudySeat ? () => _openThoughtBubbleModal() : null,
        );
        if (chosenRest != null && mounted) {
          _setPlayerRestState(chosenRest, snapToSpot: spot);
        }
        break;
      case InteractiveZoneKind.peerStudent:
        final pid = zone.peerStudentId ?? '';
        if (pid.startsWith('live_')) {
          final liveUid = pid.substring(5);
          final rpList = LobbyPresenceService.instance
              .playersForRoom(_currentRoom)
              .where((p) => p.userId == liveUid)
              .toList();
          if (rpList.isNotEmpty) {
            final rp = rpList.first;
            await _openThoughtBubbleModal(
              peer: LobbyPeerStudent(
                id: 'live_${rp.userId}',
                name: rp.nickname,
                roleTag:
                    rp.isFaculty ? 'Live Teacher 🟢' : 'Live Classmate 🟢',
                presetName: rp.look.presetName,
                room: _currentRoom,
                x: rp.currentPos.dx,
                y: rp.currentPos.dy,
                defaultThought:
                    rp.thoughtText ?? 'Online in ${_currentRoom.shortLabel}',
                sampleReplies: const [],
              ),
            );
            break;
          }
        }
        final peer = peersForRoom(_currentRoom).firstWhere(
          (p) => p.id == zone.peerStudentId,
          orElse: () => kLobbyPeerStudents.first,
        );
        await _openThoughtBubbleModal(peer: peer);
        break;
      case InteractiveZoneKind.questCounter:
        await showQuestCounterModal(
          context: context,
          isFaculty: widget.session.isFaculty,
          userName: _playerNickname,
        );
        break;
      case InteractiveZoneKind.subjectChest:
        if (zone.subjectChestId != null) {
          LobbyAudioService.instance.playChestOpen();
          await showSubjectChestModal(
            context: context,
            chestId: zone.subjectChestId!,
            isFaculty: widget.session.isFaculty,
          );
        }
        break;
      case InteractiveZoneKind.smallMysteryChest:
        LobbyAudioService.instance.playChestOpen();
        await showSmallMysteryChestModal(
          context: context,
          smallChestId: zone.id,
          smallChestLabel: zone.label,
          playerName: _playerNickname,
        );
        break;
      case InteractiveZoneKind.teacherCorner:
        await showTeacherCornerModal(
          context: context,
          isFaculty: widget.session.isFaculty,
          userName: _playerNickname,
        );
        break;
      case InteractiveZoneKind.bulletinBoard:
        await showBulletinBoardModal(context: context);
        break;
      case InteractiveZoneKind.studentLounge:
        final roomSpots = restSpotsForRoom(_currentRoom);
        final groupSeatIds =
            groupStudySpaceForRoom(_currentRoom).seatSpotIds.toSet();
        final groupSpots = roomSpots
            .where((r) =>
                groupSeatIds.contains(r.id) ||
                r.id.contains('group') ||
                r.id.contains('lounge'))
            .toList();
        LobbyRestSpot loungeSpot = _findNearbyRestSpot() ??
            (groupSpots.isNotEmpty ? groupSpots.first : roomSpots.first);
        if (groupSpots.isNotEmpty) {
          groupSpots.sort((a, b) => (_playerPos - a.position)
              .distance
              .compareTo((_playerPos - b.position).distance));
          loungeSpot = groupSpots.first;
        }
        final chosenRest = await showRestSpotActionModal(
          context: context,
          spotLabel: zone.label,
          currentState: _playerRestState,
          canSleepFlat: loungeSpot.canSleepFlat,
          isGroupStudySpace: true,
          onOpenGroupChat: () => _openThoughtBubbleModal(),
        );
        if (chosenRest != null && mounted) {
          _setPlayerRestState(chosenRest, snapToSpot: loungeSpot);
        }
        break;
      case InteractiveZoneKind.reviewerTreasureArea:
        _triggerWave();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '💎 Walk through the East Hallway into Grade 11 or Grade 12 Classroom to open your ${LobbyDataService.instance.subjectChests.length} Reviewer Chest(s)!',
            ),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
        break;
      case InteractiveZoneKind.vendingMachine:
        await _openTreatVendor('cafeteria');
        break;
      case InteractiveZoneKind.classroomPodium:
        if (widget.session.isFaculty) {
          await showTeacherLinkManagerModal(
            context: context,
            teacherName: _playerNickname,
          );
        } else {
          await showCharacterProgressModal(
            context: context,
            playerName: _playerNickname,
            isFaculty: false,
          );
        }
        break;
      case InteractiveZoneKind.campusShop:
        await _openCampusShop();
        break;
      case InteractiveZoneKind.radioBase:
        await _openCampusRadio();
        break;
      case InteractiveZoneKind.storyBookshelfPortal:
        await _openSovereignStoryMode();
        break;
    }
  }

  void _guideToDestination(Offset target, String destinationName) {
    HapticFeedback.selectionClick();
    final startPos = (_playerRestState.isResting && _activeRestSpot != null)
        ? _activeRestSpot!.standPosition
        : _playerPos;
    final chests = LobbyDataService.instance.subjectChests;
    final baseSolids = buildLobbySolids(chests, room: _currentRoom);
    final solids = _currentRoom == LobbyRoomId.sportsComplex
        ? <Rect>[
            ...baseSolids,
            ...LobbySportsMatchService.instance
                .lockedCourtSolidsForUser(widget.session.id),
          ]
        : baseSolids;
    final nav = LobbyNavGrid(
      cols: kLobbyCols,
      rows: kLobbyRows,
      solids: solids,
    );
    final path = nav.findPath(startPos, target);
    setState(() {
      _tapPulseTarget = target;
      _tapPulseProgress = 0.0;
      _pendingZoneToTrigger = null;
      _playerSportActivity = PlayerSportActivity.none;
      _playerSportSide = 0;
      if (path.isNotEmpty) {
        if (_activeRestSpot != null) {
          _playerPos = _activeRestSpot!.standPosition;
          _activeRestSpot = null;
        }
        _playerRestState = PlayerRestState.none;
        _activePath = path;
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '🧭 Guiding you along the walk path to $destinationName...',
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(milliseconds: 1600),
      ),
    );
  }

  void _showGuidedWayfinderMenu() {
    _pressedKeys.clear();
    final chests = LobbyDataService.instance.subjectChests;
    final zones = buildActiveInteractiveZones(
      chests,
      room: _currentRoom,
      localAssignedDeskSpotId: _myAssignedDeskSpotId,
    );
    final destinations = zones
        .where((z) => z.kind != InteractiveZoneKind.restSpot)
        .toList();

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.78,
        ),
        margin: const EdgeInsets.all(14),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFF0F172A),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: const Color(0xFFFACC15).withValues(alpha: 0.75),
            width: 1.6,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text('🧭', style: TextStyle(fontSize: 22)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Room Wayfinder (${_currentRoom.shortLabel})',
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Tap any nearby station or door to highlight the walk path!',
                        style: GoogleFonts.inter(
                          color: Colors.white70,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  icon: const Icon(Icons.close_rounded, color: Colors.white70),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: destinations.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, idx) {
                  final z = destinations[idx];
                  final accent = Color(z.accentColor);
                  return ListTile(
                    dense: true,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: accent.withValues(alpha: 0.55)),
                    ),
                    tileColor: const Color(0xFF1E293B),
                    leading: Icon(Icons.near_me_rounded, color: accent),
                    title: Text(
                      z.label,
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      z.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        color: Colors.white60,
                        fontSize: 11,
                      ),
                    ),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFACC15).withValues(alpha: 0.20),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: const Color(0xFFFACC15)),
                      ),
                      child: const Text(
                        'Guide Me ➔',
                        style: TextStyle(
                          color: Color(0xFFFDE047),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    onTap: () {
                      Navigator.of(ctx).pop();
                      _guideToDestination(z.center, z.label);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Dedicated Campus Menu opened exclusively by tapping the Top-Left Profile HUD.
  /// Houses all profile, social, audio, lighting, faculty, and exit controls without
  /// cluttering the live gameplay screen — and preserves physical walking (no fast travel).
  void _showDedicatedCampusMenu() {
    _pressedKeys.clear();
    HapticFeedback.selectionClick();
    final screenSize = MediaQuery.sizeOf(context);
    final isLandscape = screenSize.width > screenSize.height;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => ListenableBuilder(
        listenable: Listenable.merge([
          LobbyDataService.instance,
          LobbyPresenceService.instance,
          LobbyAudioService.instance,
          LobbyRadioService.instance,
        ]),
        builder: (innerCtx, _) {
          final progress = LobbyDataService.instance.progress;
          final totalOnline = LobbyPresenceService.instance.totalOnlineCount;
          final isSfxMuted = LobbyAudioService.instance.isMuted;
          final isRadioOn = LobbyRadioService.instance.isListeningLocally;
          final activeStation = LobbyRadioService.instance.activeStation;
          final gradeChip = widget.session.isFaculty
              ? 'FACULTY'
              : 'GRADE ${LobbyDataService.inferStudentGradeLevel(widget.session)}';

          return Container(
            key: const ValueKey('campus_dedicated_menu_sheet'),
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(innerCtx).size.height * 0.88,
            ),
            margin: const EdgeInsets.fromLTRB(12, 20, 12, 14),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFF111827),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: const Color(0xFFFACC15).withValues(alpha: 0.72),
                width: 1.6,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.55),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header: Live Profile Identity + XP Progress
                  Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E293B),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFFFACC15),
                            width: 2.0,
                          ),
                        ),
                        child: ClipOval(
                          child: Center(
                            child: PixelAvatarPreview(
                              look: _playerLook,
                              scale: 0.85,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    _playerNickname,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.outfit(
                                      color: Colors.white,
                                      fontSize: 17.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFACC15)
                                        .withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(99),
                                    border: Border.all(
                                        color: const Color(0xFFFACC15)),
                                  ),
                                  child: Text(
                                    gradeChip,
                                    style: GoogleFonts.outfit(
                                      color: const Color(0xFFFEF08A),
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${progress.rankEmoji} LVL ${progress.level} • ${progress.availableXp} XP • ${_currentRoom.iconEmoji} ${_currentRoom.shortLabel}',
                              style: GoogleFonts.inter(
                                color: Colors.white70,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(innerCtx).pop(),
                        icon: const Icon(Icons.close_rounded,
                            color: Colors.white70),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Section 1: Campus & Social
                  _MenuSectionHeader(title: 'CAMPUS & SOCIAL'),
                  const SizedBox(height: 8),
                  LayoutBuilder(
                    builder: (lbCtx, box) {
                      final tileW = (box.maxWidth - 8) / 2;
                      return Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _CampusMenuTile(
                            width: tileW,
                            icon: Icons.bolt_rounded,
                            accent: const Color(0xFFFACC15),
                            title: 'Rank & Progress',
                            subtitle: 'LVL ${progress.level} • ${progress.xp} XP',
                            onTap: () {
                              Navigator.of(innerCtx).pop();
                              showCharacterProgressModal(
                                context: context,
                                playerName: _playerNickname,
                                isFaculty: widget.session.isFaculty,
                              );
                            },
                          ),
                          _CampusMenuTile(
                            width: tileW,
                            icon: Icons.workspace_premium_rounded,
                            accent: const Color(0xFF10B981),
                            title: 'My Badges',
                            subtitle: '${progress.earnedBadges.length} earned',
                            onTap: () {
                              Navigator.of(innerCtx).pop();
                              showMyBadgesModal(context: context);
                            },
                          ),
                          _CampusMenuTile(
                            width: tileW,
                            icon: Icons.face_retouching_natural_rounded,
                            accent: const Color(0xFF38BDF8),
                            title: 'Avatar & Name',
                            subtitle: 'Edit look & nickname',
                            onTap: () {
                              Navigator.of(innerCtx).pop();
                              _openAvatarCustomizer(
                                  isFirstTimeOnboarding: false);
                            },
                          ),
                          _CampusMenuTile(
                            width: tileW,
                            icon: Icons.people_alt_rounded,
                            accent: const Color(0xFF34D399),
                            title: 'Online Classmates',
                            subtitle: '🟢 $totalOnline on campus',
                            onTap: () {
                              Navigator.of(innerCtx).pop();
                              showOnlinePlayersModal(
                                context: context,
                                selfNickname: _playerNickname,
                                selfIsFaculty: widget.session.isFaculty,
                                currentRoom: _currentRoom,
                                showOfflineBots: _showOfflineBots,
                                onToggleOfflineBots: (val) {
                                  setState(() => _showOfflineBots = val);
                                },
                                onJoinAndGuideToPlayer: (rp) {
                                  if (rp.room == _currentRoom) {
                                    _guideToDestination(
                                      rp.currentPos,
                                      rp.nickname,
                                    );
                                  } else {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          '🚶 ${rp.nickname} is in ${rp.room.title}. Walk through the doors to visit them!',
                                        ),
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                  }
                                },
                              );
                            },
                          ),
                          _CampusMenuTile(
                            width: tileW,
                            icon: Icons.cloud_outlined,
                            accent: const Color(0xFF38BDF8),
                            title: 'Thought Chat',
                            subtitle: 'Say something nearby',
                            onTap: () {
                              Navigator.of(innerCtx).pop();
                              _openThoughtBubbleModal();
                            },
                          ),
                          _CampusMenuTile(
                            width: tileW,
                            icon: Icons.explore_rounded,
                            accent: const Color(0xFFF59E0B),
                            title: 'Room Wayfinder',
                            subtitle: 'Walk path in room',
                            onTap: () {
                              Navigator.of(innerCtx).pop();
                              _showGuidedWayfinderMenu();
                            },
                          ),
                          _CampusMenuTile(
                            width: tileW,
                            icon: Icons.radio_rounded,
                            accent: isRadioOn
                                ? const Color(0xFF10B981)
                                : const Color(0xFF06B6D4),
                            title: 'Campus Radio',
                            subtitle: isRadioOn
                                ? '${activeStation.emoji} Live ON'
                                : 'Tune in to music',
                            onTap: () {
                              Navigator.of(innerCtx).pop();
                              _openCampusRadio();
                            },
                          ),
                          _CampusMenuTile(
                            width: tileW,
                            icon: Icons.auto_stories_rounded,
                            accent: const Color(0xFFA855F7),
                            title: 'Story RPG',
                            subtitle: 'Chronicles of Sovereign',
                            onTap: () {
                              Navigator.of(innerCtx).pop();
                              _openSovereignStoryMode();
                            },
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 14),

                  // Section 2: Auto-Nighttime & Display Controls
                  _MenuSectionHeader(title: 'LIGHTING & DISPLAY'),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(_daylightState.periodEmoji,
                                style: const TextStyle(fontSize: 16)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Campus Lighting • ${_daylightState.periodLabel}',
                                style: GoogleFonts.outfit(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            _DaylightChoiceChip(
                              label: 'Auto (Device)',
                              selected: _daylightMode ==
                                  CampusDaylightMode.autoDeviceClock,
                              onTap: () {
                                setState(() {
                                  _daylightMode =
                                      CampusDaylightMode.autoDeviceClock;
                                  _daylightState = CampusDaylightState.resolve(
                                    mode: _daylightMode,
                                  );
                                });
                                _worldRepaintTick.value++;
                                (innerCtx as Element).markNeedsBuild();
                              },
                            ),
                            const SizedBox(width: 6),
                            _DaylightChoiceChip(
                              label: '☀️ Day',
                              selected:
                                  _daylightMode == CampusDaylightMode.forceDay,
                              onTap: () {
                                setState(() {
                                  _daylightMode = CampusDaylightMode.forceDay;
                                  _daylightState = CampusDaylightState.resolve(
                                    mode: _daylightMode,
                                  );
                                });
                                _worldRepaintTick.value++;
                                (innerCtx as Element).markNeedsBuild();
                              },
                            ),
                            const SizedBox(width: 6),
                            _DaylightChoiceChip(
                              label: '🌙 Night',
                              selected: _daylightMode ==
                                  CampusDaylightMode.forceNight,
                              onTap: () {
                                setState(() {
                                  _daylightMode = CampusDaylightMode.forceNight;
                                  _daylightState = CampusDaylightState.resolve(
                                    mode: _daylightMode,
                                  );
                                });
                                _worldRepaintTick.value++;
                                (innerCtx as Element).markNeedsBuild();
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _CompactToggleChip(
                          icon: isSfxMuted
                              ? Icons.volume_off_rounded
                              : Icons.volume_up_rounded,
                          label: isSfxMuted ? 'SFX Muted' : 'SFX On',
                          active: !isSfxMuted,
                          onTap: () => LobbyAudioService.instance.toggleMute(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _CompactToggleChip(
                          icon: Icons.map_rounded,
                          label: _showMiniMap ? 'Map Shown' : 'Map Hidden',
                          active: _showMiniMap,
                          onTap: () {
                            setState(() => _showMiniMap = !_showMiniMap);
                            (innerCtx as Element).markNeedsBuild();
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _CompactToggleChip(
                          icon: isLandscape
                              ? Icons.stay_current_portrait_rounded
                              : Icons.stay_current_landscape_rounded,
                          label: isLandscape ? 'Portrait' : 'Landscape',
                          active: _forcedLandscape,
                          onTap: () {
                            Navigator.of(innerCtx).pop();
                            _toggleOrientationLock(isLandscape);
                          },
                        ),
                      ),
                    ],
                  ),

                  // Section 3: Faculty Controls
                  if (widget.session.isFaculty) ...[
                    const SizedBox(height: 14),
                    _MenuSectionHeader(title: 'FACULTY TOOLS'),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _CompactToggleChip(
                            icon: Icons.shield_rounded,
                            label: 'Moderation',
                            active: true,
                            onTap: () {
                              Navigator.of(innerCtx).pop();
                              _openTeacherModeration();
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _CompactToggleChip(
                            icon: Icons.link_rounded,
                            label: 'Links',
                            active: true,
                            onTap: () {
                              Navigator.of(innerCtx).pop();
                              showTeacherLinkManagerModal(
                                context: context,
                                teacherName: _playerNickname,
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _CompactToggleChip(
                            icon: Icons.add_task_rounded,
                            label: '+ Activity',
                            active: true,
                            onTap: () {
                              Navigator.of(innerCtx).pop();
                              showPostActivityModal(
                                context: context,
                                postedBy: _playerNickname,
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ],

                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFFCA5A5),
                        side: const BorderSide(color: Color(0xFFEF4444)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () {
                        Navigator.of(innerCtx).pop();
                        Navigator.of(context).pop();
                      },
                      icon: const Icon(Icons.logout_rounded, size: 18),
                      label: Text(
                        'Exit Virtual School to Portal',
                        style: GoogleFonts.outfit(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = LobbyDataService.instance;
    final progress = service.progress;
    final equippedBadgeIcon = progress.equippedBadge?.badgeIcon;
    final screenSize = MediaQuery.sizeOf(context);
    final isLandscape = screenSize.width > screenSize.height;

    if (_lastViewportSize != screenSize) {
      _lastViewportSize = screenSize;
      if (!_userAdjustedZoom) {
        final shortest = math.min(screenSize.width, screenSize.height);
        _cameraZoom = isLandscape
            ? (shortest < 420 ? 1.18 : 1.28)
            : (shortest < 380 ? 1.05 : 1.15);
      }
      _cameraCenter =
          _clampCameraToWorld(_playerPos, screenSize, _cameraZoom);
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final smallChestRemainingSec = <String, int>{
      for (final z in INTERACTIVE_ZONES)
        if (z.kind == InteractiveZoneKind.smallMysteryChest)
          z.id: service.smallChestRemainingSeconds(z.id, nowMs),
    };

    return ListenableBuilder(
      listenable: Listenable.merge([
        ThemeController.instance,
        service,
        LobbyPresenceService.instance,
        LobbyAudioService.instance,
        LobbyRadioService.instance,
        LobbyModerationService.instance,
        LobbySportsMatchService.instance,
      ]),
      builder: (context, _) {
        final isDarkMode = ThemeController.instance.isDarkMode;
        final remotePlayersInRoom =
            LobbyPresenceService.instance.playersForRoom(_currentRoom);
        final roomOccupancyCounts =
            LobbyPresenceService.instance.roomOccupancyCounts;
        final totalOnline = LobbyPresenceService.instance.totalOnlineCount;
        final activeAnnouncement =
            LobbyModerationService.instance.activeAnnouncement;
        final announcementSender =
            LobbyModerationService.instance.announcementSender;
        final nearbyRestSpot = _findNearbyRestSpot();
        final sportsSvc = LobbySportsMatchService.instance;
        final activeSportsMatch = _currentRoom == LobbyRoomId.sportsComplex
            ? sportsSvc.localActiveMatch
            : null;
        final pendingInvites = sportsSvc.pendingInvites;
        final gradeTag = widget.session.isFaculty
            ? 'FACULTY'
            : 'G${LobbyDataService.inferStudentGradeLevel(widget.session)}';

        return Scaffold(
          backgroundColor: const Color(0xFF090E1A),
          body: SizedBox.expand(
            child: KeyboardListener(
              focusNode: _keyboardFocusNode,
              autofocus: true,
              onKeyEvent: (event) {
                // Bug #9 fix: ignore game keys when a modal/TextField has keyboard focus!
                if (!_keyboardFocusNode.hasPrimaryFocus) return;
                if (event is KeyDownEvent) {
                  _pressedKeys.add(event.logicalKey);
                  if (activeSportsMatch != null) {
                    final screenVec = _joystickVector != Offset.zero
                        ? _joystickVector
                        : _readKeyboardVector();
                    final worldAim = _screenInputToWorldInput(
                      screenVec,
                      _cameraRotationRad,
                    );
                    if (event.logicalKey == LogicalKeyboardKey.space ||
                        event.logicalKey == LogicalKeyboardKey.keyE) {
                      sportsSvc.triggerLocalSkill(
                        skill: SportsSkillType.normal,
                        aimInput: worldAim,
                      );
                    } else if (event.logicalKey ==
                            LogicalKeyboardKey.shiftLeft ||
                        event.logicalKey == LogicalKeyboardKey.shiftRight ||
                        event.logicalKey == LogicalKeyboardKey.keyF ||
                        event.logicalKey == LogicalKeyboardKey.keyK) {
                      sportsSvc.triggerLocalSkill(
                        skill: SportsSkillType.power,
                        aimInput: worldAim,
                      );
                    } else if (event.logicalKey == LogicalKeyboardKey.keyQ ||
                        event.logicalKey == LogicalKeyboardKey.keyR) {
                      sportsSvc.triggerLocalSkill(
                        skill: SportsSkillType.special,
                        aimInput: worldAim,
                      );
                    } else if (event.logicalKey == LogicalKeyboardKey.keyC ||
                        event.logicalKey == LogicalKeyboardKey.keyL) {
                      sportsSvc.triggerLocalDash(worldAim);
                    }
                  } else if (event.logicalKey == LogicalKeyboardKey.keyE ||
                      event.logicalKey == LogicalKeyboardKey.space) {
                    _triggerInteract();
                  }
                } else if (event is KeyUpEvent) {
                  _pressedKeys.remove(event.logicalKey);
                }
              },
              child: _loading || _assets == null
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(
                              color: Color(0xFF38BDF8)),
                          const SizedBox(height: 14),
                          Text(
                            'Loading MIS-SHS Virtual School Campus...',
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    )
                  : Column(
                      children: [
                        // Dedicated High-Contrast Broadcast Scoreboard Bar strictly OUTSIDE the court viewport (ALWAYS visible, ZERO overlap!)
                        if (activeSportsMatch != null)
                          Container(
                            width: double.infinity,
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Color(0xFF0F1D3A),
                                  Color(0xFF0B1324),
                                  Color(0xFF1F160C),
                                ],
                              ),
                              border: Border(
                                bottom: BorderSide(
                                  color: Color(0xFF38BDF8),
                                  width: 1.5,
                                ),
                              ),
                            ),
                            child: SafeArea(
                              top: true,
                              bottom: false,
                              left: true,
                              right: true,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                child: ValueListenableBuilder<int>(
                                  valueListenable: _worldRepaintTick,
                                  builder: (_, __, ___) =>
                                      _SportsMatchScoreboardHud(
                                    match: activeSportsMatch,
                                    isHost: sportsSvc.isLocalHost,
                                    onOpenInviteLobby: () =>
                                        _openSportsMatchModal(
                                      initialSport: activeSportsMatch.sport,
                                    ),
                                    onRematch: () => sportsSvc.restartRematch(),
                                    onLeaveMatch: () =>
                                        sportsSvc.leaveCurrentMatch(),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        Expanded(
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              // 1. Full-Screen 2D Pixel Canvas (Vertical Court View during active Sports matches!)
                              Positioned.fill(
                                child: LayoutBuilder(
                                  builder: (context, constraints) {
                                    final viewportSize = Size(
                                      constraints.maxWidth,
                                      constraints.maxHeight,
                                    );
                                    _lastCanvasViewportSize = viewportSize;
                                    return GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTapUp: (d) =>
                                          _handleCanvasTapUp(d, viewportSize),
                                      child: ValueListenableBuilder<int>(
                                        valueListenable: _worldRepaintTick,
                                        builder: (context, _, __) =>
                                            CustomPaint(
                                          size: viewportSize,
                                          painter: SchoolLobbyCanvasPainter(
                                            repaint: _worldRepaintTick,
                                            assets: _assets!,
                                            playerSheet: _playerSheet,
                                            playerPos: _playerPos,
                                            playerFacing: _playerFacing,
                                            playerIsWalking: _playerIsWalking,
                                            animTick: _animTick,
                                            playerName: _playerNickname,
                                            isFaculty: widget.session.isFaculty,
                                            equippedBadgeIcon:
                                                equippedBadgeIcon,
                                            waveBubbleProgress:
                                                _waveBubbleProgress,
                                            cameraCenter: _cameraCenter,
                                            cameraZoom: _cameraZoom,
                                            cameraRotationRad:
                                                _cameraRotationRad,
                                            activePath: _activePath,
                                            tapPulseTarget: _tapPulseTarget,
                                            tapPulseProgress: _tapPulseProgress,
                                            highlightedZone: _highlightedZone,
                                            subjectChests:
                                                service.subjectChests,
                                            smallChestRemainingSec:
                                                smallChestRemainingSec,
                                            isDarkMode: isDarkMode,
                                            currentRoom: _currentRoom,
                                            playerRestState: _playerRestState,
                                            playerThoughtText:
                                                _playerThoughtText,
                                            activePeerThoughts:
                                                _activePeerThoughts,
                                            remotePlayers: remotePlayersInRoom,
                                            showOfflineClassmates:
                                                _showOfflineBots,
                                            roomOccupancyCounts:
                                                roomOccupancyCounts,
                                            precomputedActiveZones:
                                                _cachedZones,
                                            localAssignedDeskSpotId:
                                                _myAssignedDeskSpotId,
                                            worldTimeSec: _worldTimeSec,
                                            daylightState: _daylightState,
                                            playerSportActivity:
                                                _playerSportActivity,
                                            playerSportSide: _playerSportSide,
                                            playerTreatId:
                                                service.progress.hasActiveTreat
                                                    ? service
                                                        .progress.activeTreatId
                                                    : null,
                                            playerTreatRemainingFraction:
                                                service.progress
                                                    .treatRemainingFraction,
                                            levelUpAnimProgress:
                                                _levelUpAnimProgress,
                                            levelUpDisplayLevel:
                                                _levelUpDisplayLevel,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),

                        // 2. Clean Top-Left Profile HUD (hidden while playing an active Sports Court match so Scoreboard never overlaps on narrow phones!)
                        if (activeSportsMatch == null)
                          Positioned(
                          top: 0,
                          left: 0,
                          child: SafeArea(
                            bottom: false,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      key: const ValueKey(
                                          'lobby_profile_hud_button'),
                                      onTap: _showDedicatedCampusMenu,
                                      borderRadius: BorderRadius.circular(18),
                                      child: Container(
                                        constraints: BoxConstraints(
                                          maxWidth: math.min(
                                            255.0,
                                            screenSize.width * 0.62,
                                          ),
                                        ),
                                        padding: const EdgeInsets.fromLTRB(
                                            8, 6, 11, 6),
                                        decoration: BoxDecoration(
                                          color: const Color(0xEC111827),
                                          borderRadius:
                                              BorderRadius.circular(18),
                                          border: Border.all(
                                            color: const Color(0xFFFACC15)
                                                .withValues(alpha: 0.78),
                                            width: 1.5,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black
                                                  .withValues(alpha: 0.42),
                                              blurRadius: 12,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Container(
                                              width: 38,
                                              height: 38,
                                              decoration: BoxDecoration(
                                                color: const Color(0xFF1E293B),
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                  color:
                                                      const Color(0xFFFACC15),
                                                  width: 1.7,
                                                ),
                                              ),
                                              child: ClipOval(
                                                child: Center(
                                                  child: PixelAvatarPreview(
                                                    look: _playerLook,
                                                    scale: 0.64,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Flexible(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Flexible(
                                                        child: Text(
                                                          _playerNickname,
                                                          maxLines: 1,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          style: GoogleFonts
                                                              .outfit(
                                                            color: Colors.white,
                                                            fontSize: 12.5,
                                                            fontWeight:
                                                                FontWeight.w800,
                                                          ),
                                                        ),
                                                      ),
                                                      const SizedBox(width: 5),
                                                      Container(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                          horizontal: 5,
                                                          vertical: 1,
                                                        ),
                                                        decoration:
                                                            BoxDecoration(
                                                          color: const Color(
                                                                  0xFFFACC15)
                                                              .withValues(
                                                                  alpha: 0.2),
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(6),
                                                        ),
                                                        child: Text(
                                                          gradeTag,
                                                          style: GoogleFonts
                                                              .outfit(
                                                            color: const Color(
                                                                0xFFFEF08A),
                                                            fontSize: 9,
                                                            fontWeight:
                                                                FontWeight.w900,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 2.5),
                                                  Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Text(
                                                        'LVL ${progress.level}',
                                                        style:
                                                            GoogleFonts.outfit(
                                                          color: const Color(
                                                              0xFFFDE047),
                                                          fontSize: 9.5,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 5),
                                                      SizedBox(
                                                        width: 56,
                                                        height: 5,
                                                        child: ClipRRect(
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(99),
                                                          child:
                                                              TweenAnimationBuilder<
                                                                  double>(
                                                            tween:
                                                                Tween<double>(
                                                              begin: 0,
                                                              end: progress
                                                                  .levelProgressFraction,
                                                            ),
                                                            duration:
                                                                const Duration(
                                                              milliseconds: 300,
                                                            ),
                                                            curve: Curves
                                                                .easeOutCubic,
                                                            builder:
                                                                (_, val, __) =>
                                                                    LinearProgressIndicator(
                                                              value: val,
                                                              backgroundColor:
                                                                  Colors
                                                                      .white12,
                                                              color: const Color(
                                                                  0xFFFACC15),
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                      const SizedBox(width: 5),
                                                      Text(
                                                        '${_daylightState.periodEmoji} 🟢$totalOnline',
                                                        style:
                                                            GoogleFonts.inter(
                                                          color: Colors.white70,
                                                          fontSize: 9.5,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 1.5),
                                                  Text(
                                                    '${_currentRoom.iconEmoji} ${_currentRoom.shortLabel}',
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: GoogleFonts.inter(
                                                      color: const Color(
                                                          0xFF93C5FD),
                                                      fontSize: 9.5,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            const Icon(
                                              Icons.menu_rounded,
                                              color: Color(0xFFFACC15),
                                              size: 18,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),

                                  // Live Campus Announcement Banner (`📢`)
                                  if (activeAnnouncement != null &&
                                      activeAnnouncement.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Container(
                                      constraints: BoxConstraints(
                                        maxWidth: screenSize.width * 0.62,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF422006)
                                            .withValues(alpha: 0.94),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: const Color(0xFFFACC15),
                                          width: 1.4,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Text('📢',
                                              style: TextStyle(fontSize: 13)),
                                          const SizedBox(width: 6),
                                          Flexible(
                                            child: Text(
                                              '[$announcementSender]: $activeAnnouncement',
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.inter(
                                                color:
                                                    const Color(0xFFFEF08A),
                                                fontSize: 11,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],

                                  // Sports Complex "Invite to Play" + "🏸 Gear Shop" Quick Row
                                  if (_currentRoom ==
                                          LobbyRoomId.sportsComplex &&
                                      (activeSportsMatch == null ||
                                          activeSportsMatch.phase ==
                                              SportsMatchPhase.lobby)) ...[
                                    const SizedBox(height: 6),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: [
                                        Material(
                                          color: Colors.transparent,
                                          child: InkWell(
                                            key: const ValueKey(
                                                'sports_invite_to_play_button'),
                                            onTap: () =>
                                                _openSportsMatchModal(),
                                            borderRadius:
                                                BorderRadius.circular(14),
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 11,
                                                      vertical: 7),
                                              decoration: BoxDecoration(
                                                gradient: const LinearGradient(
                                                  colors: [
                                                    Color(0xFF0284C7),
                                                    Color(0xFF10B981),
                                                  ],
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                                border: Border.all(
                                                  color:
                                                      const Color(0xFFBAE6FD),
                                                  width: 1.3,
                                                ),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: Colors.black
                                                        .withValues(
                                                            alpha: 0.38),
                                                    blurRadius: 8,
                                                    offset: const Offset(0, 3),
                                                  ),
                                                ],
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const Icon(
                                                    Icons
                                                        .person_add_alt_1_rounded,
                                                    color: Colors.white,
                                                    size: 15,
                                                  ),
                                                  const SizedBox(width: 6),
                                                  Text(
                                                    activeSportsMatch != null
                                                        ? 'Invite / Start Match'
                                                        : 'Invite to Play',
                                                    style: GoogleFonts.outfit(
                                                      color: Colors.white,
                                                      fontSize: 11.5,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                        Material(
                                          color: Colors.transparent,
                                          child: InkWell(
                                            key: const ValueKey(
                                                'sports_gear_shop_button'),
                                            onTap: () => _openCampusShop(
                                              initialCategory:
                                                  'sport_badminton',
                                            ),
                                            borderRadius:
                                                BorderRadius.circular(14),
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 7),
                                              decoration: BoxDecoration(
                                                color: const Color(0xEB0F172A),
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                                border: Border.all(
                                                  color:
                                                      const Color(0xFFFACC15),
                                                  width: 1.3,
                                                ),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: Colors.black
                                                        .withValues(
                                                            alpha: 0.38),
                                                    blurRadius: 8,
                                                    offset: const Offset(0, 3),
                                                  ),
                                                ],
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const Text(
                                                    '🏸',
                                                    style:
                                                        TextStyle(fontSize: 13),
                                                  ),
                                                  const SizedBox(width: 5),
                                                  Text(
                                                    'Gear Shop',
                                                    style: GoogleFonts.outfit(
                                                      color: const Color(
                                                          0xFFFEF08A),
                                                      fontSize: 11.5,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],

                                  // Clean Compact Proximity Hint Banner (only when standing next to a station)
                                  if (_highlightedZone != null &&
                                      activeSportsMatch == null) ...[
                                    const SizedBox(height: 6),
                                    Container(
                                      constraints: BoxConstraints(
                                        maxWidth: screenSize.width * 0.60,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 5),
                                      decoration: BoxDecoration(
                                        color: const Color(0xE0111827),
                                        borderRadius: BorderRadius.circular(11),
                                        border: Border.all(
                                          color: Color(
                                              _highlightedZone!.accentColor),
                                          width: 1.3,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.place_rounded,
                                            color: Color(
                                                _highlightedZone!.accentColor),
                                            size: 14,
                                          ),
                                          const SizedBox(width: 5),
                                          Flexible(
                                            child: Text(
                                              _highlightedZone!.label,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.inter(
                                                color: Colors.white,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),

                        // 3. Top-Right Compact Campus Mini-Map Radar (hidden during zoomed-in Sports Court match!)
                        if (_showMiniMap && activeSportsMatch == null)
                          Positioned(
                            top: 8,
                            right: 10,
                            child: SafeArea(
                              bottom: false,
                              child: _LobbyMiniMapRadar(
                                playerPos: _playerPos,
                                subjectChests: service.subjectChests,
                                currentRoom: _currentRoom,
                                remotePlayers: remotePlayersInRoom,
                                isCompact:
                                    !isLandscape && screenSize.width < 390,
                                onTapWorldPoint: (worldTarget) {
                                  final startPos = (_playerRestState.isResting &&
                                          _activeRestSpot != null)
                                      ? _activeRestSpot!.standPosition
                                      : _playerPos;
                                  final solids = buildLobbySolids(
                                    service.subjectChests,
                                    room: _currentRoom,
                                  );
                                  final nav = LobbyNavGrid(
                                    cols: kLobbyCols,
                                    rows: kLobbyRows,
                                    solids: solids,
                                  );
                                  final path =
                                      nav.findPath(startPos, worldTarget);
                                  setState(() {
                                    _tapPulseTarget = worldTarget;
                                    _tapPulseProgress = 0.0;
                                    _pendingZoneToTrigger = null;
                                    _playerSportActivity =
                                        PlayerSportActivity.none;
                                    _playerSportSide = 0;
                                    if (path.isNotEmpty) {
                                      if (_activeRestSpot != null) {
                                        _playerPos =
                                            _activeRestSpot!.standPosition;
                                        _activeRestSpot = null;
                                      }
                                      _playerRestState = PlayerRestState.none;
                                      _activePath = path;
                                    }
                                  });
                                },
                              ),
                            ),
                          ),

                        // 3c. Incoming P2P Sports Complex Match Invite Banner (placed cleanly above bottom controls — zero overlap with Top HUD!)
                        if (pendingInvites.isNotEmpty &&
                            activeSportsMatch == null)
                          Positioned(
                            bottom: 108,
                            left: 14,
                            right: 14,
                            child: SafeArea(
                              top: false,
                              child: Center(
                                child: _IncomingSportsInviteBanner(
                                  invite: pendingInvites.first,
                                  onAccept: () {
                                    final inv = pendingInvites.first;
                                    if (_currentRoom !=
                                        LobbyRoomId.sportsComplex) {
                                      _enterRoom(LobbyRoomId.sportsComplex);
                                    }
                                    final ok = sportsSvc.acceptInvite(
                                      inv,
                                      userId: widget.session.id,
                                      nickname: _playerNickname,
                                      look: _playerLook,
                                    );
                                    if (!ok && mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Court slots are full or match already ended.',
                                          ),
                                          behavior: SnackBarBehavior.floating,
                                        ),
                                      );
                                    }
                                  },
                                  onDecline: () => sportsSvc.declineInvite(
                                    pendingInvites.first.inviteId,
                                  ),
                                ),
                              ),
                            ),
                          ),

                        // 4. Bottom-Left Virtual Touch Joystick
                        Positioned(
                          left: isLandscape ? 20 : 12,
                          bottom: isLandscape ? 18 : 16,
                          child: SafeArea(
                            top: false,
                            child: Transform.scale(
                              scale: (!isLandscape && screenSize.width < 380)
                                  ? 0.88
                                  : 1.0,
                              alignment: Alignment.bottomLeft,
                              child: SchoolLobbyVirtualJoystick(
                                onVectorChanged: (vec) {
                                  _joystickVector = vec;
                                },
                              ),
                            ),
                          ),
                        ),

                        // 5. Bottom-Right Controls: Casual Sports Action Cluster during a court match,
                        //    or standard Campus Interact / Rest / Wave / Zoom cluster while exploring!
                        Positioned(
                          right: isLandscape ? 18 : 12,
                          bottom: isLandscape ? 18 : 16,
                          child: SafeArea(
                            top: false,
                            child: Transform.scale(
                              scale: (!isLandscape && screenSize.width < 380)
                                  ? 0.88
                                  : 1.0,
                              alignment: Alignment.bottomRight,
                              child: activeSportsMatch != null
                                  ? ValueListenableBuilder<int>(
                                      valueListenable: _worldRepaintTick,
                                      builder: (_, __, ___) {
                                        final localSlot =
                                            sportsSvc.localPlayerSlot;
                                        Offset currentWorldAim() {
                                          final screenVec =
                                              _joystickVector != Offset.zero
                                                  ? _joystickVector
                                                  : _readKeyboardVector();
                                          return _screenInputToWorldInput(
                                            screenVec,
                                            _cameraRotationRad,
                                          );
                                        }

                                        return _SportsMatchActionButtons(
                                          sport: activeSportsMatch.sport,
                                          isPlaying: activeSportsMatch.phase ==
                                              SportsMatchPhase.playing,
                                          powerCooldown:
                                              localSlot?.powerCooldown ?? 0.0,
                                          specialCooldown:
                                              localSlot?.specialCooldown ?? 0.0,
                                          dashCooldown:
                                              localSlot?.dashCooldown ?? 0.0,
                                          onHit: () {
                                            HapticFeedback.lightImpact();
                                            sportsSvc.triggerLocalSkill(
                                              skill: SportsSkillType.normal,
                                              aimInput: currentWorldAim(),
                                            );
                                          },
                                          onPowerShot: () {
                                            HapticFeedback.mediumImpact();
                                            sportsSvc.triggerLocalSkill(
                                              skill: SportsSkillType.power,
                                              aimInput: currentWorldAim(),
                                            );
                                          },
                                          onSpecialSkill: () {
                                            HapticFeedback.heavyImpact();
                                            sportsSvc.triggerLocalSkill(
                                              skill: SportsSkillType.special,
                                              aimInput: currentWorldAim(),
                                            );
                                          },
                                          onDash: () {
                                            HapticFeedback.selectionClick();
                                            sportsSvc.triggerLocalDash(
                                              currentWorldAim(),
                                            );
                                          },
                                        );
                                      },
                                    )
                                  : SchoolLobbyInteractCluster(
                                      activeZone: _highlightedZone,
                                      playerRestState: _playerRestState,
                                      playerSportActivity: _playerSportActivity,
                                      nearbyRestSpot: nearbyRestSpot,
                                      onInteract: _triggerInteract,
                                      onWave: _triggerWave,
                                      onThoughtBubble: () =>
                                          _openThoughtBubbleModal(),
                                      onChangeRestState: (nextState) =>
                                          _setPlayerRestState(nextState),
                                      onLeaveSport: _leaveSportActivity,
                                      onZoomIn: () => setState(() {
                                        _userAdjustedZoom = true;
                                        _cameraZoom = (_cameraZoom + 0.18)
                                            .clamp(0.75, 2.2);
                                        _cameraCenter = _clampCameraToWorld(
                                          _playerPos,
                                          screenSize,
                                          _cameraZoom,
                                        );
                                      }),
                                      onZoomOut: () => setState(() {
                                        _userAdjustedZoom = true;
                                        _cameraZoom = (_cameraZoom - 0.18)
                                            .clamp(0.75, 2.2);
                                        _cameraCenter = _clampCameraToWorld(
                                          _playerPos,
                                          screenSize,
                                          _cameraZoom,
                                        );
                                      }),
                                    ),
                            ),
                          ),
                        ),

                        // 6. Cinematic Arcade VS Enemy Intro Overlay (`SportsMatchPhase.intro`)!
                        if (activeSportsMatch != null &&
                            activeSportsMatch.phase == SportsMatchPhase.intro)
                          Positioned.fill(
                            child: ValueListenableBuilder<int>(
                              valueListenable: _worldRepaintTick,
                              builder: (_, __, ___) => SportsEnemyIntroOverlay(
                                match: activeSportsMatch,
                                localTeam: sportsSvc.localPlayerSlot?.team ?? 0,
                                animTick: _animTick,
                                onSkip: () {
                                  HapticFeedback.selectionClick();
                                  sportsSvc.skipIntro();
                                },
                              ),
                            ),
                          ),
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }
}

class _MenuSectionHeader extends StatelessWidget {
  final String title;
  const _MenuSectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: GoogleFonts.outfit(
        color: const Color(0xFF94A3B8),
        fontSize: 10.5,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.1,
      ),
    );
  }
}

class _CampusMenuTile extends StatelessWidget {
  final double width;
  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _CampusMenuTile({
    required this.width,
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF1E293B),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: width,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: accent.withValues(alpha: 0.45),
              width: 1.1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: accent, size: 17),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        color: Colors.white60,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DaylightChoiceChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _DaylightChoiceChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? const Color(0xFFFACC15).withValues(alpha: 0.22)
                : const Color(0xFF0F172A),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? const Color(0xFFFACC15) : Colors.white12,
              width: selected ? 1.4 : 1.0,
            ),
          ),
          child: Text(
            label,
            style: GoogleFonts.outfit(
              color: selected ? const Color(0xFFFEF08A) : Colors.white70,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}

class _CompactToggleChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _CompactToggleChip({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active
          ? const Color(0xFF1E293B)
          : const Color(0xFF0F172A),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: active
                  ? const Color(0xFF34D399).withValues(alpha: 0.55)
                  : Colors.white12,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: active ? const Color(0xFF34D399) : Colors.white54,
                size: 15,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LobbyMiniMapRadar extends StatelessWidget {
  final Offset playerPos;
  final List<SubjectChest> subjectChests;
  final LobbyRoomId currentRoom;
  final List<RemoteLobbyPlayer> remotePlayers;
  final bool isCompact;
  final ValueChanged<Offset> onTapWorldPoint;

  const _LobbyMiniMapRadar({
    required this.playerPos,
    required this.subjectChests,
    required this.currentRoom,
    required this.remotePlayers,
    required this.isCompact,
    required this.onTapWorldPoint,
  });

  @override
  Widget build(BuildContext context) {
    final bounds = currentRoom.roomBounds;
    final mapW = isCompact ? 102.0 : 122.0;
    final aspect = (bounds.height / math.max(1.0, bounds.width)).clamp(0.45, 1.0);
    final mapH = mapW * aspect;

    return GestureDetector(
      onTapDown: (d) {
        final wx = (bounds.left + (d.localPosition.dx / mapW) * bounds.width)
            .clamp(bounds.left + 20.0, bounds.right - 20.0);
        final wy = (bounds.top + (d.localPosition.dy / mapH) * bounds.height)
            .clamp(bounds.top + 20.0, bounds.bottom - 20.0);
        onTapWorldPoint(Offset(wx, wy));
      },
      child: Container(
        width: mapW,
        height: mapH,
        decoration: BoxDecoration(
          color: const Color(0xFF0F172A).withValues(alpha: 0.86),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: Color(currentRoom.accentColor).withValues(alpha: 0.65),
            width: 1.4,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.45),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8.5),
          child: CustomPaint(
            size: Size(mapW, mapH),
            painter: _MiniMapRadarPainter(
              playerPos: playerPos,
              subjectChests: subjectChests,
              currentRoom: currentRoom,
              remotePlayers: remotePlayers,
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniMapRadarPainter extends CustomPainter {
  final Offset playerPos;
  final List<SubjectChest> subjectChests;
  final LobbyRoomId currentRoom;
  final List<RemoteLobbyPlayer> remotePlayers;

  const _MiniMapRadarPainter({
    required this.playerPos,
    required this.subjectChests,
    required this.currentRoom,
    required this.remotePlayers,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = currentRoom.roomBounds;
    final sx = size.width / math.max(1.0, bounds.width);
    final sy = size.height / math.max(1.0, bounds.height);

    Offset toMap(Offset world) => Offset(
          ((world.dx - bounds.left) * sx).clamp(3.0, size.width - 3.0),
          ((world.dy - bounds.top) * sy).clamp(3.0, size.height - 3.0),
        );

    // Subtle room tint
    canvas.drawRect(
      Rect.fromLTWH(2, 2, size.width - 4, size.height - 4),
      Paint()..color = Color(currentRoom.accentColor).withValues(alpha: 0.18),
    );

    // Draw guided walk paths on the Mini-Map Radar
    for (final seg in walkPathsForRoom(currentRoom)) {
      final tl = toMap(seg.rect.topLeft);
      final br = toMap(seg.rect.bottomRight);
      canvas.drawRect(
        Rect.fromLTRB(tl.dx, tl.dy, br.dx, br.dy),
        Paint()..color = const Color(0xFFFACC15).withValues(alpha: 0.28),
      );
    }

    // Draw Door markers on radar
    for (final z in staticZonesForRoom(currentRoom)) {
      if (z.kind == InteractiveZoneKind.doorPortal) {
        final pt = toMap(z.center);
        canvas.drawCircle(
          pt,
          3.0,
          Paint()..color = Color(z.accentColor),
        );
      }
    }

    // Draw Grade 11 / Grade 12 Subject Chests inside their respective classrooms
    if (currentRoom.isClassroom) {
      final gradeChests = LobbyDataService.instance
          .subjectChestsForGrade(currentRoom.classroomGradeLevel);
      for (var i = 0; i < gradeChests.length; i++) {
        final pt = toMap(subjectChestPosition(i));
        canvas.drawCircle(
          pt,
          2.6,
          Paint()..color = Color(gradeChests[i].colorValue),
        );
      }
    }

    // Live Remote Players glowing green/gold dots on Mini-Map Radar
    for (final rp in remotePlayers) {
      final pt = toMap(rp.currentPos);
      final dotColor =
          rp.isFaculty ? const Color(0xFFFACC15) : const Color(0xFF34D399);
      canvas.drawCircle(
        pt,
        4.4,
        Paint()..color = dotColor.withValues(alpha: 0.45),
      );
      canvas.drawCircle(
        pt,
        2.3,
        Paint()..color = dotColor,
      );
    }

    // Player glowing dot
    final playerPt = toMap(playerPos);
    canvas.drawCircle(
      playerPt,
      5.2,
      Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 0.40),
    );
    canvas.drawCircle(
      playerPt,
      2.8,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _MiniMapRadarPainter oldDelegate) =>
      oldDelegate.playerPos != playerPos ||
      oldDelegate.currentRoom != currentRoom ||
      oldDelegate.subjectChests.length != subjectChests.length ||
      oldDelegate.remotePlayers.length != remotePlayers.length;
}

class _SportsMatchScoreboardHud extends StatelessWidget {
  final SportsCourtMatchState match;
  final bool isHost;
  final VoidCallback onOpenInviteLobby;
  final VoidCallback onRematch;
  final VoidCallback onLeaveMatch;

  const _SportsMatchScoreboardHud({
    required this.match,
    required this.isHost,
    required this.onOpenInviteLobby,
    required this.onRematch,
    required this.onLeaveMatch,
  });

  @override
  Widget build(BuildContext context) {
    final isLan = match.connectionMode == SportsConnectionMode.localWifiLan;
    final statusText = match.phase == SportsMatchPhase.lobby
        ? 'LOBBY ${match.humanPlayerCount}/${match.mode.maxPlayers}'
        : (match.phase == SportsMatchPhase.intro
            ? '⚔️ VS INTRO'
            : (match.phase == SportsMatchPhase.finished
                ? (match.winnerTeam == 0 ? '🏆 BLUE WINS!' : '🏆 GOLD WINS!')
                : (match.rallyCount > 0
                    ? 'RALLY x${match.rallyCount} • TO ${match.mode.winScore}'
                    : 'FIRST TO ${match.mode.winScore}')));

    return SizedBox(
      key: const ValueKey('sports_match_scoreboard_hud'),
      width: double.infinity,
      child: Row(
        children: [
          // BLUE TEAM SCORE BLOCK (High-Contrast Giant Score Digit!)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0284C7), Color(0xFF0369A1)],
              ),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFF7DD3FC), width: 1.3),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0EA5E9).withValues(alpha: 0.35),
                  blurRadius: 8,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'BLUE',
                  style: GoogleFonts.outfit(
                    color: const Color(0xFFE0F2FE),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  '${match.scoreA}',
                  key: const ValueKey('sports_score_blue'),
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    height: 1.0,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),

          // CENTER SPORT / MODE / RALLY / LAN-OR-ONLINE STRIP
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(match.mode.emoji,
                          style: const TextStyle(fontSize: 12)),
                      const SizedBox(width: 4),
                      Text(
                        match.mode.formatBadge,
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: (isLan
                                  ? const Color(0xFF10B981)
                                  : const Color(0xFF38BDF8))
                              .withValues(alpha: 0.24),
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(
                            color: isLan
                                ? const Color(0xFF34D399)
                                : const Color(0xFF38BDF8),
                            width: 0.9,
                          ),
                        ),
                        child: Text(
                          isLan ? '📶 LAN' : '🌐 ONLINE',
                          style: GoogleFonts.outfit(
                            color: isLan
                                ? const Color(0xFF6EE7B7)
                                : const Color(0xFFBAE6FD),
                            fontSize: 8.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  statusText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    color: const Color(0xFFFEF08A),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 6),
          // GOLD TEAM SCORE BLOCK (High-Contrast Giant Score Digit!)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFD97706), Color(0xFFB45309)],
              ),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFFDE047), width: 1.3),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.35),
                  blurRadius: 8,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${match.scoreB}',
                  key: const ValueKey('sports_score_gold'),
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    height: 1.0,
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  'GOLD',
                  style: GoogleFonts.outfit(
                    color: const Color(0xFFFEF9C3),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),

          if (match.phase == SportsMatchPhase.lobby && isHost) ...[
            const SizedBox(width: 6),
            InkWell(
              onTap: onOpenInviteLobby,
              borderRadius: BorderRadius.circular(99),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  'Start',
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ] else if (match.phase == SportsMatchPhase.finished && isHost) ...[
            const SizedBox(width: 6),
            InkWell(
              onTap: onRematch,
              borderRadius: BorderRadius.circular(99),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFFACC15),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  'Rematch',
                  style: GoogleFonts.outfit(
                    color: Colors.black,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ],

          const SizedBox(width: 6),
          InkWell(
            onTap: onLeaveMatch,
            borderRadius: BorderRadius.circular(99),
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: const Color(0xFFDC2626).withValues(alpha: 0.88),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white38, width: 1.0),
              ),
              child: const Icon(
                Icons.close_rounded,
                color: Colors.white,
                size: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Cinematic Arcade / Anime VS Enemy Introduction Overlay (`SportsMatchPhase.intro`)!
/// Showcases opponent avatars, names, roles, and equipped PixelFX gear with speed lines & VS flash!
class SportsEnemyIntroOverlay extends StatelessWidget {
  final SportsCourtMatchState match;
  final int localTeam;
  final int animTick;
  final VoidCallback onSkip;

  const SportsEnemyIntroOverlay({
    super.key,
    required this.match,
    required this.localTeam,
    this.animTick = 0,
    required this.onSkip,
  });

  @override
  Widget build(BuildContext context) {
    final progress = (1.0 -
            (match.introTimer / SportsCourtMatchState.kIntroDurationSec))
        .clamp(0.0, 1.0);
    // Crisp 3-act timing: slam in (`0..0.20`), hero hold (`0.20..0.82`), swipe out (`0.82..1.0`)!
    final enterT = Curves.easeOutBack
        .transform((progress / 0.22).clamp(0.0, 1.0))
        .clamp(0.0, 1.08);
    final exitT = progress > 0.82
        ? Curves.easeInCubic.transform(((progress - 0.82) / 0.18).clamp(0.0, 1.0))
        : 0.0;
    final masterOpacity = (1.0 - exitT).clamp(0.0, 1.0);

    final opponents = match.players
        .where((p) => p.team != localTeam && p.isOccupied)
        .toList();
    final allies = match.players
        .where((p) => p.team == localTeam && p.isOccupied)
        .toList();
    final enemyTeamLabel = localTeam == 0 ? 'TEAM GOLD' : 'TEAM BLUE';
    final enemyAccent =
        localTeam == 0 ? const Color(0xFFFACC15) : const Color(0xFF38BDF8);
    final allyAccent =
        localTeam == 0 ? const Color(0xFF38BDF8) : const Color(0xFFFACC15);

    return Opacity(
      opacity: masterOpacity,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompactH = constraints.maxHeight < 340;
          final slidePx = (1.0 - enterT.clamp(0.0, 1.0)) * 70.0 + exitT * 60.0;
          return Container(
            key: const ValueKey('sports_enemy_intro_overlay'),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xEB2A0A12),
                  const Color(0xF00B1120),
                  const Color(0xEB082038),
                ],
              ),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Animated PixelFX Diagonal Speed-Lines Backdrop
                CustomPaint(
                  painter: _EnemyIntroSpeedLinesPainter(
                    progress: progress,
                    enemyColor: enemyAccent,
                    allyColor: allyAccent,
                  ),
                ),

                // Center Showcase Column (scales cleanly on both Portrait & compact Landscape!)
                Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: isCompactH ? 8 : 16,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // CHALLENGERS HEADER BANNER
                        Transform.translate(
                          offset: Offset(slidePx, 0),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFDC2626), Color(0xFFEA580C)],
                              ),
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(
                                color: const Color(0xFFFEF08A),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFEF4444)
                                      .withValues(alpha: 0.55),
                                  blurRadius: 14,
                                ),
                              ],
                            ),
                            child: Text(
                              '⚔️ CHALLENGERS • ${match.mode.label.toUpperCase()}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.outfit(
                                color: Colors.white,
                                fontSize: isCompactH ? 11 : 12.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.1,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: isCompactH ? 8 : 14),

                        // OPPONENT AVATAR SHOWCASE CARDS!
                        Transform.translate(
                          offset: Offset(-slidePx * 0.85, 0),
                          child: Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 10,
                            runSpacing: 8,
                            children: opponents.map((opp) {
                              final gear = findSportsGearSpec(
                                opp.gearId,
                                match.sport,
                              );
                              return Container(
                                width: opponents.length >= 3
                                    ? (isCompactH ? 122 : 128)
                                    : (isCompactH ? 132 : 142),
                                padding: EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: isCompactH ? 6 : 10,
                                ),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Color(0xFF28121B),
                                      Color(0xFF131B2E),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: enemyAccent,
                                    width: 1.8,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: enemyAccent.withValues(alpha: 0.34),
                                      blurRadius: 14,
                                    ),
                                  ],
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Flexible(
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 1.5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: enemyAccent
                                                  .withValues(alpha: 0.22),
                                              borderRadius:
                                                  BorderRadius.circular(99),
                                            ),
                                            child: Text(
                                              opp.roleLabel.toUpperCase(),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.outfit(
                                                color: enemyAccent,
                                                fontSize: 8.5,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        PixelFxSportsGearThumbnail(
                                          spec: gear,
                                          size: isCompactH ? 22 : 26,
                                          animTick: animTick,
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: isCompactH ? 2 : 5),
                                    SizedBox(
                                      height: isCompactH ? 48 : 64,
                                      child: Center(
                                        child: PixelAvatarPreview(
                                          look: opp.look,
                                          facing: AvatarFacing.down,
                                          animateWalk: true,
                                          scale: isCompactH ? 1.15 : 1.48,
                                        ),
                                      ),
                                    ),
                                    SizedBox(height: isCompactH ? 2 : 4),
                                    Text(
                                      opp.nickname,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.outfit(
                                        color: Colors.white,
                                        fontSize: isCompactH ? 11.5 : 13,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    Text(
                                      opp.isBot ? 'Campus Rival' : 'Challenger',
                                      style: GoogleFonts.inter(
                                        color: const Color(0xFFFCA5A5),
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        SizedBox(height: isCompactH ? 6 : 12),

                        // PULSING VS CLASH EMBLEM
                        Transform.scale(
                          scale: (0.85 + enterT * 0.22 + math.sin(progress * math.pi * 6) * 0.04)
                              .clamp(0.7, 1.25),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFF0284C7),
                                  Color(0xFFF59E0B),
                                  Color(0xFFDC2626),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.white,
                                width: 2.0,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFFACC15)
                                      .withValues(alpha: 0.55),
                                  blurRadius: 16,
                                ),
                              ],
                            ),
                            child: Text(
                              'VS',
                              style: GoogleFonts.outfit(
                                color: Colors.white,
                                fontSize: isCompactH ? 17 : 22,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 2.0,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: isCompactH ? 6 : 10),

                        // YOUR SQUAD COMPACT FOOTER STRIP
                        Transform.translate(
                          offset: Offset(slidePx * 0.7, 0),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xCC0F172A),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: allyAccent.withValues(alpha: 0.78),
                                width: 1.3,
                              ),
                            ),
                            child: Text(
                              'YOUR SQUAD: ${allies.map((a) => a.nickname).join(' • ')}  vs  $enemyTeamLabel',
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.outfit(
                                color: const Color(0xFFBAE6FD),
                                fontSize: isCompactH ? 10.5 : 11.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Top-Right 1-Tap Skip Intro Pill
                Positioned(
                  top: 8,
                  right: 10,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      key: const ValueKey('sports_skip_intro_button'),
                      onTap: onSkip,
                      borderRadius: BorderRadius.circular(99),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xCC0F172A),
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(color: Colors.white38),
                        ),
                        child: Text(
                          'SKIP ⏭',
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _EnemyIntroSpeedLinesPainter extends CustomPainter {
  final double progress;
  final Color enemyColor;
  final Color allyColor;

  const _EnemyIntroSpeedLinesPainter({
    required this.progress,
    required this.enemyColor,
    required this.allyColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..strokeWidth = 2.0;
    for (var i = 0; i < 14; i++) {
      final y = (i / 14.0) * size.height;
      final dir = i.isEven ? 1.0 : -1.0;
      final shift = ((progress * 2.8 + i * 0.19) % 1.0) * size.width;
      final x0 = dir > 0 ? shift - 90 : size.width - shift;
      final len = 64.0 + (i % 4) * 28.0;
      p.color = (i < 7 ? enemyColor : allyColor).withValues(alpha: 0.16);
      canvas.drawLine(Offset(x0, y), Offset(x0 + len, y - 6), p);
    }
  }

  @override
  bool shouldRepaint(covariant _EnemyIntroSpeedLinesPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _IncomingSportsInviteBanner extends StatelessWidget {
  final SportsMatchInvite invite;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  const _IncomingSportsInviteBanner({
    required this.invite,
    required this.onAccept,
    required this.onDecline,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('incoming_sports_invite_banner'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xF00F172A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF10B981), width: 1.6),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(invite.mode.emoji, style: const TextStyle(fontSize: 20)),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              '${invite.hostNickname} invited you to ${invite.mode.label}!',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF10B981),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: Size.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            onPressed: onAccept,
            child: Text(
              'Join',
              style: GoogleFonts.outfit(
                fontSize: 11,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            constraints: const BoxConstraints(),
            padding: const EdgeInsets.all(4),
            onPressed: onDecline,
            icon: const Icon(Icons.close_rounded,
                color: Colors.white60, size: 17),
          ),
        ],
      ),
    );
  }
}

class _SportsMatchActionButtons extends StatelessWidget {
  final PlayerSportActivity sport;
  final bool isPlaying;
  final double powerCooldown;
  final double specialCooldown;
  final double dashCooldown;
  final VoidCallback onHit;
  final VoidCallback onPowerShot;
  final VoidCallback onSpecialSkill;
  final VoidCallback onDash;

  const _SportsMatchActionButtons({
    required this.sport,
    required this.isPlaying,
    this.powerCooldown = 0.0,
    this.specialCooldown = 0.0,
    this.dashCooldown = 0.0,
    required this.onHit,
    required this.onPowerShot,
    required this.onSpecialSkill,
    required this.onDash,
  });

  Widget _buildSkillButton({
    required Key buttonKey,
    required double size,
    required List<Color> gradientColors,
    required Color glowColor,
    required String label,
    required Widget icon,
    required double cooldownSec,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    final onCd = cooldownSec > 0.05;
    final canTap = enabled && !onCd;
    return Opacity(
      opacity: canTap ? 1.0 : 0.56,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: buttonKey,
          onTap: canTap ? onTap : null,
          borderRadius: BorderRadius.circular(99),
          child: Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: gradientColors,
              ),
              border: Border.all(
                color: onCd ? Colors.white38 : Colors.white,
                width: size >= 74 ? 2.2 : 1.7,
              ),
              boxShadow: [
                BoxShadow(
                  color: glowColor.withValues(alpha: canTap ? 0.48 : 0.16),
                  blurRadius: size >= 74 ? 14 : 9,
                ),
              ],
            ),
            child: onCd
                ? Text(
                    '${cooldownSec.toStringAsFixed(1)}s',
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: size >= 74 ? 13 : 11,
                      fontWeight: FontWeight.w900,
                    ),
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      icon,
                      const SizedBox(height: 1),
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: size >= 74 ? 9.5 : 8.2,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final labels = sportsSkillLabelsFor(sport);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // Upper tactical skill row: Quick-Step DASH + Sport Special Skill (`NET DROP` / `CURVE SPIN` / `DIVE SAVE`)
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildSkillButton(
              buttonKey: const ValueKey('sports_dash_button'),
              size: 56,
              gradientColors: const [Color(0xFF8B5CF6), Color(0xFF4338CA)],
              glowColor: const Color(0xFF8B5CF6),
              label: 'DASH',
              icon: const Icon(
                Icons.double_arrow_rounded,
                color: Colors.white,
                size: 18,
              ),
              cooldownSec: dashCooldown,
              enabled: isPlaying,
              onTap: onDash,
            ),
            const SizedBox(width: 10),
            _buildSkillButton(
              buttonKey: const ValueKey('sports_special_button'),
              size: 62,
              gradientColors: const [Color(0xFF10B981), Color(0xFF0F766E)],
              glowColor: const Color(0xFF10B981),
              label: labels.specialLabel,
              icon: Text(
                labels.specialEmoji,
                style: const TextStyle(fontSize: 17),
              ),
              cooldownSec: specialCooldown,
              enabled: isPlaying,
              onTap: onSpecialSkill,
            ),
          ],
        ),
        const SizedBox(height: 8),
        // Primary bottom thumb arc: Normal Aimed Shot + Hero Power Smash / Roll Spike / Topspin!
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildSkillButton(
              buttonKey: const ValueKey('sports_hit_button'),
              size: 68,
              gradientColors: const [Color(0xFF0EA5E9), Color(0xFF0369A1)],
              glowColor: const Color(0xFF0EA5E9),
              label: labels.normalLabel,
              icon: Icon(
                sport == PlayerSportActivity.sepakTakraw
                    ? Icons.sports_volleyball_rounded
                    : Icons.sports_tennis_rounded,
                color: Colors.white,
                size: 21,
              ),
              cooldownSec: 0.0,
              enabled: isPlaying,
              onTap: onHit,
            ),
            const SizedBox(width: 10),
            _buildSkillButton(
              buttonKey: const ValueKey('sports_power_button'),
              size: 76,
              gradientColors: const [Color(0xFFFACC15), Color(0xFFEA580C)],
              glowColor: const Color(0xFFF59E0B),
              label: labels.powerLabel,
              icon: const Icon(
                Icons.flash_on_rounded,
                color: Colors.white,
                size: 25,
              ),
              cooldownSec: powerCooldown,
              enabled: isPlaying,
              onTap: onPowerShot,
            ),
          ],
        ),
      ],
    );
  }
}
