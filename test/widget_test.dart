import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:student_portal_app/config/app_config.dart';
import 'package:student_portal_app/models/portal_models.dart';
import 'package:student_portal_app/screens/auth_screen.dart';
import 'package:student_portal_app/screens/teacher_scanner_screen.dart';
import 'package:student_portal_app/services/api_service.dart';
import 'package:student_portal_app/services/local_database.dart';
import 'package:student_portal_app/services/session_service.dart';
import 'package:student_portal_app/utils/reviewer_outline_extractor.dart';
import 'package:student_portal_app/widgets/common_widgets.dart';
import 'package:student_portal_app/widgets/student_qr_generator.dart';
import 'package:student_portal_app/school_lobby/lobby_agency_agents.dart';
import 'package:student_portal_app/school_lobby/lobby_audio_service.dart';
import 'package:student_portal_app/school_lobby/lobby_data_service.dart';
import 'package:student_portal_app/school_lobby/lobby_exam_bank.dart';
import 'package:student_portal_app/school_lobby/lobby_moderation_service.dart';
import 'package:student_portal_app/school_lobby/lobby_presence_service.dart';
import 'package:student_portal_app/school_lobby/lobby_radio_service.dart';
import 'package:student_portal_app/school_lobby/lobby_shop_service.dart';
import 'package:student_portal_app/school_lobby/lobby_sports_engine.dart';
import 'package:student_portal_app/school_lobby/lobby_sports_gear.dart';
import 'package:student_portal_app/school_lobby/lobby_sports_lan_service.dart';
import 'package:student_portal_app/school_lobby/school_lobby_atmosphere.dart';
import 'package:student_portal_app/school_lobby/school_lobby_avatar.dart';
import 'package:student_portal_app/school_lobby/school_lobby_config.dart';
import 'package:student_portal_app/school_lobby/school_lobby_controls.dart';
import 'package:student_portal_app/school_lobby/school_lobby_engine.dart';
import 'package:student_portal_app/school_lobby/school_lobby_modals.dart';
import 'package:student_portal_app/school_lobby/school_lobby_screen.dart';
import 'package:student_portal_app/school_lobby/pixelfx_engine.dart';
import 'package:student_portal_app/school_lobby/sovereign_story_data.dart';
import 'package:student_portal_app/school_lobby/sovereign_story_screen.dart';
import 'package:student_portal_app/school_lobby/account_save_sync_service.dart';
import 'package:student_portal_app/school_lobby/spritecast_engine.dart';
import 'package:student_portal_app/school_lobby/dungeon/dungeon_architecture.dart';
import 'package:student_portal_app/school_lobby/dungeon/dungeon_audio.dart';
import 'package:student_portal_app/school_lobby/dungeon/dungeon_combat.dart';
import 'package:student_portal_app/school_lobby/dungeon/dungeon_enemies.dart';
import 'package:student_portal_app/school_lobby/dungeon/dungeon_enemy_sprites.dart';
import 'package:student_portal_app/school_lobby/dungeon/dungeon_hud_and_menus.dart';
import 'package:student_portal_app/school_lobby/dungeon/dungeon_maps.dart';
import 'package:student_portal_app/school_lobby/dungeon/dungeon_missions.dart';
import 'package:student_portal_app/school_lobby/dungeon/dungeon_models.dart';
import 'package:student_portal_app/school_lobby/dungeon/dungeon_physics.dart';
import 'package:student_portal_app/school_lobby/dungeon/dungeon_pixelfx_vfx.dart';
import 'package:student_portal_app/school_lobby/dungeon/dungeon_renderer.dart';
import 'package:student_portal_app/school_lobby/dungeon/dungeon_screen.dart';
import 'package:student_portal_app/school_lobby/dungeon/dungeon_settings.dart';
import 'package:student_portal_app/school_lobby/dungeon/dungeon_story.dart';
import 'package:student_portal_app/theme/portal_theme.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SessionService.instance.resetMemoryCacheForTesting();
    AccountSaveSyncService.instance.resetForTesting();
    LobbyPresenceService.instance.enableNetworkTransport = false;
    LobbyPresenceService.instance.stopPresence();
  });

  test(
    'Scanner anti-burst lag time is set to 1.5 seconds (1500ms) and app is MIS-SHS Learner App',
    () {
      expect(TeacherScannerScreen.scanLagDurationMs, 1500);
      expect(AppConfig.appName, 'MIS-SHS Learner App');
    },
  );

  test(
    'SessionService persists student login across app restarts when Stay Signed In is enabled',
    () async {
      const student = UserSession(
        id: '2024-00142',
        name: 'Juan Dela Cruz',
        isFaculty: false,
        subjects: [SubjectItem(code: 'PHILO', name: 'Philosophy')],
      );

      await SessionService.instance.saveSession(student, staySignedIn: true);

      // Simulate closing the app completely and cold-starting again
      SessionService.instance.resetMemoryCacheForTesting();
      final restored = await SessionService.instance.restoreSession();

      expect(restored, isNotNull);
      expect(restored!.id, '2024-00142');
      expect(restored.name, 'Juan Dela Cruz');
      expect(await SessionService.instance.getLastStudentId(), '2024-00142');

      // When Stay Signed In is unchecked, closing the app clears the persisted session
      await SessionService.instance.saveSession(student, staySignedIn: false);
      SessionService.instance.resetMemoryCacheForTesting();
      final afterClose = await SessionService.instance.restoreSession();
      expect(afterClose, isNull);
    },
  );

  test(
    'StudentQrGenerator builds clean local Student ID QR payloads and filenames without Drive',
    () {
      expect(
        StudentQrGenerator.normalizePayload('  2024-00142  '),
        '2024-00142',
      );
      expect(
        StudentQrGenerator.buildQrFileName('2024-00142'),
        'MIS_SHS_QR_2024-00142.png',
      );
    },
  );

  test(
    'ScanLogEntry enforces Points_Awarded = 1 for recitation and null for attendance',
    () {
      final att = ScanLogEntry.create(
        mode: ScanMode.attendance,
        timestamp: '2026-11-01 08:00:00',
        studentId: '2024-00142',
        subject: 'PHILO',
      );
      expect(att.logId.startsWith('ATT-'), isTrue);
      expect(att.pointsAwarded, isNull);
      expect(att.toSyncJson().containsKey('pointsAwarded'), isFalse);

      final rec = ScanLogEntry.create(
        mode: ScanMode.recitation,
        timestamp: '2026-11-01 08:05:00',
        studentId: '2024-00142',
        subject: 'PHILO',
      );
      expect(rec.logId.startsWith('REC-'), isTrue);
      expect(rec.pointsAwarded, 1);
      expect(rec.toSyncJson()['pointsAwarded'], 1);
    },
  );

  test(
    'UserSession preserves Faculty access and scannerAuthToken across JSON serialization',
    () {
      const session = UserSession(
        id: 'FAC-001',
        name: 'Prof. Reyes',
        isFaculty: true,
        subjects: [SubjectItem(code: 'PHILO', name: 'Philosophy')],
        scannerAuthToken: 'test-hmac-token',
      );

      final restored = UserSession.fromJson(session.toJson());
      expect(restored.isFaculty, isTrue);
      expect(restored.scannerAuthToken, 'test-hmac-token');
      expect(restored.subjects.first.code, 'PHILO');
    },
  );

  test(
    'ReviewerOutlineExtractor strips HTML/CSS/JS/nav chrome and preserves clean discussion outline',
    () {
      const sampleDeckHtml = '''
<!DOCTYPE html>
<html>
<head>
  <title>W1 - Introduction to Philosophy</title>
  <style>
    body { background: #111; color: #fff; }
    .slide { display: flex; }
  </style>
  <script>
    const totalSlides = 2;
    function nextSlide() { document.getElementById('s2').classList.add('active'); }
  </script>
</head>
<body>
  <div id="nav-panel"><button id="btnPrev">Previous</button><button id="btnNext">Next</button></div>
  <div class="slide active">
    <h1>Branches of Philosophy</h1>
    <p>Philosophy examines existence, knowledge &amp; ethics.</p>
    <ul>
      <li><strong>Metaphysics</strong> &mdash; study of ultimate reality</li>
      <li><strong>Epistemology</strong> &mdash; theory of knowledge</li>
    </ul>
    <div>1 / 2</div>
  </div>
  <div class="slide">
    <h2>Socratic Method</h2>
    <p>Disciplined questioning used to examine foundational beliefs.</p>
  </div>
</body>
</html>
''';

      final txt = ReviewerOutlineExtractor.extractOutline(
        rawHtml: sampleDeckHtml,
        reviewerTitle: 'W1_Philosophy_Deck.html',
        subjectName: 'Introduction to the Philosophy of the Human Person',
        generatedAt: DateTime(2026, 11, 1, 9, 30),
      );

      expect(txt.contains('MIS-SHS LEARNER APP'), isTrue);
      expect(txt.contains('BRANCHES OF PHILOSOPHY'), isTrue);
      expect(
        txt.contains('Philosophy examines existence, knowledge & ethics.'),
        isTrue,
      );
      expect(txt.contains('• Metaphysics — study of ultimate reality'), isTrue);
      expect(txt.contains('▸ Socratic Method'), isTrue);
      expect(txt.contains('[PART 1 OF 2]'), isTrue);
      expect(txt.contains('[PART 2 OF 2]'), isTrue);

      // Ensure zero HTML/CSS/JS/UI chrome leaked into the .txt outline
      expect(txt.contains('<div'), isFalse);
      expect(txt.contains('background: #111'), isFalse);
      expect(txt.contains('nextSlide'), isFalse);
      expect(txt.contains('1 / 2'), isFalse);
      expect(
        ReviewerOutlineExtractor.buildTxtFileName('W1 Philosophy.html'),
        'W1_Philosophy_Outline.txt',
      );
    },
  );

  testWidgets(
    'AuthScreen displays MIS-SHS Learner App, Stay Signed In checkbox, and hides endpoint button',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: AuthScreen(
            onAuthenticated: (_) {},
          ),
        ),
      );
      await tester.pump();

      expect(find.byIcon(Icons.settings_ethernet_rounded), findsNothing);
      expect(find.text('Stay signed in on this device'), findsOneWidget);
      expect(find.text('SIGN IN TO PORTAL'), findsOneWidget);
    },
  );

  testWidgets(
    'StudentQrPassDialog renders local QR code directly from Student ID',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StudentQrPassDialog(
              studentId: '2024-00142',
              studentName: 'Maria Clara',
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(QrImageView), findsOneWidget);
      expect(find.text('STUDENT ID: 2024-00142'), findsOneWidget);
      expect(find.text('Maria Clara'), findsOneWidget);
    },
  );

  test(
    'School Lobby Phase 1 & 2: Avatar looks, A* NavGrid, Quest Counter badges, Subject Chests & Small Mystery Chests',
    () async {
      // 1. Avatar Look String serialization & frame index
      const customLook = LobbyAvatarLook(
        isPreset: false,
        body: '3',
        eyes: '2',
        outfit: '10-2',
        hair: '17-4',
        glasses: '15-1',
        hat: 'none',
        bag: '3-6',
      );
      final encoded = customLook.toLookString();
      expect(encoded, 'body.3/eyes.2/outfit.10-2/hair.17-4/glasses.15-1/bag.3-6');
      final parsed = LobbyAvatarLook.fromLookString(encoded);
      expect(parsed.isPreset, isFalse);
      expect(parsed.outfit, '10-2');
      expect(parsed.glasses, '15-1');
      expect(
        computeCharacterFrameIndex(
          facing: AvatarFacing.down,
          isWalking: true,
          stepFrame: 0,
        ),
        42,
      );

      // 2. LobbyDataService initialization & empty default Reviewer/Activity containers
      final service = LobbyDataService.instance;
      await service.init('2024-00142');
      expect(service.isInitialized, isTrue);
      expect(service.subjectNames,
          containsAll(['PGP', 'UCSP', 'PPG', 'PKLP TERM 2', 'PHILO']));
      expect(service.allReviewerQuestions.length, greaterThanOrEqualTo(8));

      // Verify all Subject Chests and Quest Counter start empty by default (Phase 4 requirement)
      expect(service.activities, isEmpty);
      for (final chest in service.subjectChests) {
        expect(chest.reviewers, isEmpty);
      }

      // 3. Teacher posts an Activity Link -> Student launches & marks as done -> Badge & XP unlocked
      final posted = await service.postActivity(
        title: 'Unit 3 Constitutional Rights Analysis',
        subject: 'PPG',
        activityUrl: 'https://example.com/ppg-unit3',
        xpReward: 150,
        badgeName: 'Quiz Conqueror',
        badgeIcon: '👑',
        postedBy: 'Sir Jim Mark',
      );
      await service.markActivityLaunched(posted.id);
      expect(service.progress.launchedActivityIds.contains(posted.id), isTrue);

      final earnedBadge = await service.completeActivity(posted);
      expect(earnedBadge, isNotNull);
      expect(earnedBadge!.badgeName, 'Quiz Conqueror');
      expect(service.progress.xp, 150);
      expect(service.progress.equippedBadge?.badgeIcon, '👑');

      // 3b. Teacher adds a Reviewer Link -> Student launches & marks as done -> +75 XP added!
      final pgpChest =
          service.subjectChests.firstWhere((c) => c.subjectName == 'PGP');
      final addedRev = await service.addReviewerToChest(
        chestId: pgpChest.id,
        title: 'Week 4 Executive Branch Slide Deck Link',
        fileType: 'LINK',
        urlOrContent: 'https://drive.google.com/example-pgp-w4',
        summary: 'Read before the Week 4 quiz',
        uploadedBy: 'Sir Jim Mark',
        xpReward: 75,
      );
      expect(addedRev.isLink, isTrue);
      expect(addedRev.xpReward, 75);

      await service.markReviewerLaunched(addedRev.id);
      expect(
          service.progress.launchedReviewerIds.contains(addedRev.id), isTrue);
      final completedRev = await service.completeReviewer(addedRev);
      expect(completedRev, isNotNull);
      expect(
          service.progress.completedReviewerIds.contains(addedRev.id), isTrue);
      expect(service.progress.xp, 225); // 150 + 75 XP
      // Steep progressive XP curve: Level 1 -> 2 requires 250 XP!
      expect(service.progress.level, 1);
      expect(service.progress.xpNeededForNextLevel, 250);
      expect(service.progress.rankTitle, isNotEmpty);

      // 4. Small Mystery Chest Pop-Quiz: +20 XP, 2-minute cooldown, and 5-question Treasure Hunter badge
      final q = service.drawRandomMysteryQuestion();
      expect(q, isNotNull);
      for (var i = 1; i <= 5; i++) {
        final chestId = 'small_chest_${((i - 1) % 4) + 1}';
        final badge = await service.recordSmallChestSuccess(
          smallChestId: chestId,
          question: q!,
        );
        expect(service.isSmallChestOnCooldown(chestId), isTrue);
        if (i == 5) {
          expect(badge, isNotNull);
          expect(badge!.badgeName, 'Treasure Hunter');
          expect(badge.badgeIcon, '🏆');
        }
      }

      // 5. Expanded 48x34 Campus Map (1536x1088), 8 Small Mystery Chests & A* pathfinding
      expect(kLobbyCols, 48);
      expect(kLobbyRows, 34);
      expect(kLobbyWorldWidth, 1536.0);
      expect(kLobbyWorldHeight, 1088.0);

      final zones = buildActiveInteractiveZones(service.subjectChests);
      expect(zones.any((z) => z.id == 'quest_counter'), isTrue);
      // Main Lobby has ZERO NPC Teachers (all AI Mentors live in Faculty Office!)
      expect(zones.any((z) => z.id == 'small_chest_1'), isFalse);
      expect(zones.any((z) => z.id == 'small_chest_8'), isFalse);
      final facultyZones = buildActiveInteractiveZones(
        service.subjectChests,
        room: LobbyRoomId.facultyRoom,
      );
      expect(facultyZones.any((z) => z.id == 'small_chest_1'), isTrue);
      expect(facultyZones.any((z) => z.id == 'small_chest_8'), isTrue);

      final nav = LobbyNavGrid(
        cols: kLobbyCols,
        rows: kLobbyRows,
        solids: buildLobbySolids(service.subjectChests),
      );
      final path = nav.findPath(kPlayerSpawnPoint, const Offset(768, 224));
      expect(path, isNotEmpty);

      // 6. First-time Avatar & Nickname onboarding persistence + Dark Mode controller
      expect(await AvatarSpriteCache.instance.hasCompletedOnboarding('2024-00142'), isFalse);
      await AvatarSpriteCache.instance.saveNickname('2024-00142', 'AetherScholar');
      await AvatarSpriteCache.instance.markOnboardingCompleted('2024-00142');
      expect(await AvatarSpriteCache.instance.hasCompletedOnboarding('2024-00142'), isTrue);
      expect(
        await AvatarSpriteCache.instance.loadSavedNickname(
          '2024-00142',
          fallbackName: 'Juan Dela Cruz',
        ),
        'AetherScholar',
      );

      await ThemeController.instance.initialize();
      expect(ThemeController.instance.isDarkMode, isFalse);
      await ThemeController.instance.toggleDarkMode();
      expect(ThemeController.instance.isDarkMode, isTrue);
      await ThemeController.instance.setDarkMode(false);

      // 7. Connected 9-Room Campus Doors (Main Lobby -> Sports Complex / Academic Hallway / South Promenade),
      //    Sit/Nap/Sleep, Thought Bubbles, MIS Control Sheet Active/Finished & Student Enrollment Filtering
      expect(LobbyRoomId.values.length, 9);
      expect(zones.any((z) => z.id == 'door_lobby_to_sports'), isTrue);
      expect(zones.any((z) => z.id == 'door_lobby_to_hallway'), isTrue);
      expect(zones.any((z) => z.id == 'door_lobby_to_south_hall'), isTrue);

      for (final room in LobbyRoomId.values) {
        final roomZones =
            buildActiveInteractiveZones(service.subjectChests, room: room);
        expect(
          roomZones.any((z) => z.kind == InteractiveZoneKind.doorPortal),
          isTrue,
        );
        if (room != LobbyRoomId.academicHallway &&
            room != LobbyRoomId.southPromenade) {
          expect(
            roomZones.any((z) => z.kind == InteractiveZoneKind.restSpot),
            isTrue,
          );
        }
      }

      expect(PlayerRestState.sitting.isResting, isTrue);
      expect(PlayerRestState.napping.isResting, isTrue);
      expect(PlayerRestState.sleeping.isResting, isTrue);
      expect(PlayerRestState.none.isResting, isFalse);

      // MIS Control Sheet: PKLP (Term 1) is Finished -> excluded; PGP & UCSP are Active
      expect(service.isSubjectActiveInControlSheet('PKLP'), isFalse);
      expect(service.isSubjectActiveInControlSheet('PGP'), isTrue);
      expect(service.isSubjectActiveInControlSheet('UCSP'), isTrue);
      expect(service.isSubjectActiveInControlSheet('PKLP TERM 2'), isTrue);

      // Strict Student Enrollment Filtering: student enrolled only in PGP, UCSP, and finished PKLP
      service.applyUserEnrollmentFilter(
        isFaculty: false,
        enrolledSubjects: const [
          SubjectItem(code: 'PGP', name: 'Philippine Governance and Politics'),
          SubjectItem(
              code: 'UCSP',
              name: 'Understanding Culture, Society and Politics'),
          SubjectItem(
              code: 'PKLP',
              name: 'Pag-aaral ng Kasaysayan at Lipunang Pilipino'),
        ],
      );
      final filteredChestNames =
          service.subjectChests.map((c) => c.subjectName).toSet();
      expect(filteredChestNames, equals({'PGP', 'UCSP'}));
      expect(filteredChestNames.contains('PHILO'), isFalse);
      expect(filteredChestNames.contains('PKLP'), isFalse);

      for (final act in service.activities) {
        expect({'PGP', 'UCSP'}.contains(act.subject), isTrue);
      }
      for (final qItem in service.quizQuestions) {
        expect({'PGP', 'UCSP'}.contains(qItem.subject), isTrue);
      }

      // Thought Bubble recording
      service.recordThoughtBubble(
        senderName: 'AetherScholar',
        senderRole: 'Student',
        roomName: 'Park',
        text: 'Studying PGP under the Campus Park trees!',
      );
      expect(service.thoughtMessages, isNotEmpty);
      expect(
        service.thoughtMessages.first.text,
        'Studying PGP under the Campus Park trees!',
      );

      // 8. Phase 4 & 6: Dedicated Room Staff NPCs (Aiko only in Main Lobby; Vendors in Park; Shop/Food in Cafeteria; Adviser in Faculty);
      //    Guided Walk Paths; 100% Atlas Sprite Key Verification
      expect(kLobbyNpcs.length, greaterThanOrEqualTo(6));
      expect(kLobbyNpcs.first.id, 'npc_receptionist');
      expect(npcsForRoom(LobbyRoomId.mainLobby).length, 1);
      expect(npcsForRoom(LobbyRoomId.mainLobby).first.id, 'npc_receptionist');
      expect(npcsForRoom(LobbyRoomId.park).length, greaterThanOrEqualTo(2));
      expect(npcsForRoom(LobbyRoomId.canteen).length, greaterThanOrEqualTo(3));
      expect(kLobbyPeerStudents, isNotEmpty);

      final atlasFile = File('assets/school_lobby/catalog/atlas.json');
      expect(atlasFile.existsSync(), isTrue);
      final atlasJson =
          jsonDecode(atlasFile.readAsStringSync()) as Map<String, dynamic>;
      final validSprites =
          (atlasJson['frames'] as Map<String, dynamic>).keys.toSet();

      for (final room in LobbyRoomId.values) {
        final pieces = furnitureForRoom(room);
        for (final piece in pieces) {
          expect(
            validSprites.contains(piece.spriteKey),
            isTrue,
            reason:
                'Room $room piece at (${piece.x}, ${piece.y}) uses missing spriteKey "${piece.spriteKey}"',
          );
        }
        expect(walkPathsForRoom(room), isNotEmpty);
      }

      // Verify Class Room has Teacher Podium zone & Canteen has Vending Machine zones
      final classroomZones = buildActiveInteractiveZones(
        service.subjectChests,
        room: LobbyRoomId.classroom,
      );
      expect(
        classroomZones
            .any((z) => z.kind == InteractiveZoneKind.classroomPodium),
        isTrue,
      );

      final canteenZones = buildActiveInteractiveZones(
        service.subjectChests,
        room: LobbyRoomId.canteen,
      );
      expect(
        canteenZones.any((z) => z.kind == InteractiveZoneKind.vendingMachine),
        isTrue,
      );

      // 9. Live Multiplayer Presence Engine (LobbyPresenceService):
      //    Verify remote players join, sync look/nickname/room/rest/thought/wave, interpolate smoothly, and leave cleanly.
      final presence = LobbyPresenceService.instance;
      await presence.startPresence(
        session: const UserSession(
          id: '2024-00142',
          name: 'Juan Dela Cruz',
          isFaculty: false,
          subjects: [],
        ),
        nickname: 'AetherScholar',
        look: customLook,
        equippedBadgeIcon: '👑',
        initialRoom: LobbyRoomId.mainLobby,
        initialPos: kPlayerSpawnPoint,
      );
      expect(presence.totalOnlineCount, 1);

      presence.handleIncomingPresencePayload({
        'app': 'mis_shs_lobby_v1',
        'type': 'hello_join',
        'peerKey': '2024-00999_54321',
        'userId': '2024-00999',
        'nickname': 'Bea_HUMSS',
        'isFaculty': false,
        'look': 'preset:2',
        'badgeIcon': '🏆',
        'room': 'mainLobby',
        'x': 620,
        'y': 540,
        'facing': 'right',
        'isWalking': true,
        'rest': 'none',
        'thought': 'Hi everyone in the Main Lobby!',
        'ts': DateTime.now().millisecondsSinceEpoch,
      });

      expect(presence.totalOnlineCount, 2);
      expect(presence.playersForRoom(LobbyRoomId.mainLobby).length, 1);
      expect(presence.playersForRoom(LobbyRoomId.classroom), isEmpty);

      final remoteBea = presence.playersForRoom(LobbyRoomId.mainLobby).first;
      expect(remoteBea.nickname, 'Bea_HUMSS');
      expect(remoteBea.equippedBadgeIcon, '🏆');
      expect(remoteBea.hasActiveThought, isTrue);
      expect(remoteBea.thoughtText, 'Hi everyone in the Main Lobby!');

      // Move Bea by 60 pixels with seq=2 and verify 60 FPS interpolation glides her toward targetPos
      presence.handleIncomingPresencePayload({
        'app': 'mis_shs_lobby_v1',
        'type': 'state',
        'peerKey': '2024-00999_54321',
        'userId': '2024-00999',
        'nickname': 'Bea_HUMSS',
        'isFaculty': false,
        'look': 'preset:2',
        'badgeIcon': '🏆',
        'room': 'mainLobby',
        'x': 680,
        'y': 540,
        'vx': 180,
        'vy': 0,
        'facing': 'right',
        'isWalking': true,
        'rest': 'none',
        'thought': 'Hi everyone in the Main Lobby!',
        'sessionMs': 1000,
        'seq': 2,
        'ts': DateTime.now().millisecondsSinceEpoch,
      });

      // Verify out-of-order older packet (seq=1) is strictly ignored and cannot rewind position
      presence.handleIncomingPresencePayload({
        'app': 'mis_shs_lobby_v1',
        'type': 'state',
        'peerKey': '2024-00999_54321',
        'userId': '2024-00999',
        'nickname': 'Bea_HUMSS',
        'isFaculty': false,
        'look': 'preset:2',
        'badgeIcon': '🏆',
        'room': 'mainLobby',
        'x': 400,
        'y': 400,
        'facing': 'left',
        'isWalking': false,
        'rest': 'none',
        'thought': 'Old stale packet',
        'sessionMs': 1000,
        'seq': 1,
        'ts': DateTime.now().millisecondsSinceEpoch - 5000,
      });
      expect(remoteBea.targetPos.dx, 680.0);
      expect(remoteBea.thoughtText, 'Hi everyone in the Main Lobby!');

      final moved =
          presence.tickInterpolation(0.05, LobbyRoomId.mainLobby);
      expect(moved, isTrue);
      expect(remoteBea.currentPos.dx, greaterThan(620.0));
      expect(remoteBea.currentPos.dx, lessThanOrEqualTo(700.0));

      // Verify 'leave' packet cleanly removes remote player
      presence.handleIncomingPresencePayload({
        'app': 'mis_shs_lobby_v1',
        'type': 'leave',
        'peerKey': '2024-00999_54321',
      });
      expect(presence.totalOnlineCount, 1);
      expect(presence.allRemotePlayers, isEmpty);
    },
  );

  test(
    'Phase 5: Authentic .docx Exam Bank rotation, 24h Chest Cooldown & 2h Relocation, Furniture Rest/Cushion Layering, Shop XP Exchange, 1h Radio Garden Lock, SFX & Moderation',
    () async {
      final service = LobbyDataService.instance;
      await service.init('2024-00888');

      // 1. Authentic .docx Exam Bank (40+ questions across PKLP TERM 2, PPG, PGP, UCSP, PHILO)
      //    & Non-Repeating Per-Student Question Rotation
      expect(kAuthenticExamQuestionBank.length, greaterThanOrEqualTo(40));
      final subjectsInBank =
          kAuthenticExamQuestionBank.map((q) => q.subject).toSet();
      expect(
        subjectsInBank,
        containsAll(['PKLP TERM 2', 'PPG', 'PGP', 'UCSP', 'PHILO']),
      );

      final seenIds = <String>{};
      final totalPool = service.quizQuestions.length;
      expect(totalPool, greaterThanOrEqualTo(40));
      // AI Mentor chests are subject-scoped (small_chest_1 -> PKLP only) and
      // never repeat a question within their subject until it is exhausted.
      final pklpFirst = service.pickRandomQuestionForSmallChest('small_chest_1');
      expect(pklpFirst.subject.toUpperCase(), startsWith('PKLP'));

      // Subject-neutral draws rotate through the ENTIRE deck with no repeats.
      for (var i = 0; i < totalPool; i++) {
        final q =
            service.pickRandomQuestionForSmallChest('generic_mystery_draw');
        expect(seenIds.contains(q.id), isFalse,
            reason: 'Question ${q.id} repeated before pool exhaustion at draw $i');
        seenIds.add(q.id);
        await service.submitSmallChestQuizAnswer(
          smallChestId: 'small_chest_${(i % 8) + 1}',
          question: q,
          selectedIndex: q.correctIndex,
        );
      }
      expect(seenIds.length, totalPool);
      // Next draw after exhausting all 40+ questions cleanly resets and continues rotating
      final afterResetQuestion =
          service.pickRandomQuestionForSmallChest('generic_mystery_draw');
      expect(afterResetQuestion.id, isNotEmpty);

      // 2. 24-Hour (86,400s) Small Mystery Chest Cooldown + Lock on First Click (even on wrong answer)
      expect(
        LobbyDataService.kSmallChestCooldownMs,
        equals(24 * 60 * 60 * 1000),
      );
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final wrongIdx = (afterResetQuestion.correctIndex + 1) % 4;
      await service.submitSmallChestQuizAnswer(
        smallChestId: 'small_chest_7',
        question: afterResetQuestion,
        selectedIndex: wrongIdx,
        nowMs: nowMs,
      );
      expect(service.isSmallChestOnCooldown('small_chest_7', nowMs), isTrue);
      final remSec = service.smallChestRemainingSeconds('small_chest_7', nowMs);
      expect(remSec, greaterThan(86000));
      expect(remSec, lessThanOrEqualTo(86400));
      expect(
        service.smallChestFormattedCooldown('small_chest_7', nowMs),
        contains('h'),
      );

      // 3. Dynamic 2-Hour Small Mystery Chest Walkable Relocation
      const windowA = 1000 * (2 * 60 * 60 * 1000);
      const windowB = 1001 * (2 * 60 * 60 * 1000);
      final posA =
          smallChestPositionFor2HourWindow('small_chest_1', nowMs: windowA);
      final posB =
          smallChestPositionFor2HourWindow('small_chest_1', nowMs: windowB);
      expect(posA != posB, isTrue);

      final mainSolids = buildLobbySolids(
        service.subjectChests,
        room: LobbyRoomId.mainLobby,
      );
      expect(mainSolids, isNotEmpty);

      // 4. Furniture Anti-Bump Colliders + Furniture-Only Rest Spots + Elevated Cushion SortY
      for (final room in LobbyRoomId.values) {
        final spots = restSpotsForRoom(room);
        if (room != LobbyRoomId.academicHallway &&
            room != LobbyRoomId.southPromenade) {
          expect(spots, isNotEmpty);
        }
        for (final s in spots) {
          // Every rest spot has a distinct walkable standPosition dismount offset
          expect(s.standPosition != s.position, isTrue);
          // Resting characters sort at >= pos.dy + 38.0 so they render ON TOP OF furniture cushions
          expect(
            s.effectiveSortY,
            greaterThanOrEqualTo(s.position.dy + 38.0),
          );
        }
      }

      // Verify Cafeteria Food, Wardrobe, Desk Upgrades & Radio zones exist in The Cafeteria
      final cafeteriaZones = buildActiveInteractiveZones(
        service.subjectChests,
        room: LobbyRoomId.canteen,
      );
      expect(
        cafeteriaZones.any((z) => z.kind == InteractiveZoneKind.cafeteriaWardrobe),
        isTrue,
      );
      expect(
        cafeteriaZones
            .any((z) => z.kind == InteractiveZoneKind.cafeteriaDeskUpgrades),
        isTrue,
      );
      expect(
        cafeteriaZones.any((z) => z.kind == InteractiveZoneKind.radioBase),
        isTrue,
      );

      // 5. Campus Cosmetics Shop (`LobbyShopService`): Starter items free, locked items exchanged for XP
      final shop = LobbyShopService.instance;
      expect(
        shop.isCosmeticUnlocked('outfit', '1-1', isFaculty: false),
        isTrue,
      );
      expect(
        shop.isCosmeticUnlocked('hat', '5-1', isFaculty: false),
        isFalse,
      );
      // Anti-farm verification: 168 rapid teacher quiz draws in one day are strictly capped at 45 XP!
      expect(service.progress.availableXp, LobbyDataService.kDailyQuizXpCap);
      // Earn additional XP from Story Dungeon so the student can purchase the 90 XP hat!
      await service.awardDungeonXp(60);
      final xpBeforeShop = service.progress.xp;
      final levelBeforeShop = service.progress.level;
      final availBeforeShop = service.progress.availableXp;
      final hatCost = shop.costForCosmetic('hat', '5-1');
      expect(hatCost, 90);
      expect(availBeforeShop, greaterThanOrEqualTo(hatCost));

      final bought = await service.purchaseShopCosmetic(
        itemKey: 'hat:5-1',
        costXp: hatCost,
      );
      expect(bought, isTrue);
      expect(
        shop.isCosmeticUnlocked('hat', '5-1', isFaculty: false),
        isTrue,
      );
      expect(service.progress.availableXp, availBeforeShop - hatCost);
      // Lifetime XP and Level are preserved when spending XP in the Campus Shop!
      expect(service.progress.xp, xpBeforeShop);
      expect(service.progress.level, levelBeforeShop);

      // 6. Campus Radio Base (`LobbyRadioService`): 1-Hour (3,600s) Channel Lock
      final radio = LobbyRadioService.instance;
      radio.resetForTesting();
      expect(radio.canChangeChannel(nowMs: 1000000), isTrue);
      final tuned = await radio.changeStation(
        'rg_manila_opm',
        changedBy: 'Juan',
        nowMs: 1000000,
      );
      expect(tuned, isTrue);
      expect(radio.activeStationId, 'rg_manila_opm');
      // 10 minutes later: channel is locked (50 minutes / 3,000s remaining)
      expect(radio.canChangeChannel(nowMs: 1000000 + 600000), isFalse);
      expect(radio.remainingCooldownSeconds(nowMs: 1000000 + 600000), 3000);
      final blockedTune = await radio.changeStation(
        'rg_cebu_fm',
        changedBy: 'Pedro',
        nowMs: 1000000 + 600000,
      );
      expect(blockedTune, isFalse);
      expect(radio.activeStationId, 'rg_manila_opm');
      // 60 minutes later: 1-hour lock expires and channel can be changed again!
      expect(radio.canChangeChannel(nowMs: 1000000 + 3600000), isTrue);

      // 7. Bilingual Profanity Filter (`LobbyModerationService`) & Synthesized WAV SFX (`LobbyAudioService`)
      final mod = LobbyModerationService.instance;
      expect(mod.containsProfanity('Hello classmates, let us study PGP!'), isFalse);
      expect(mod.containsProfanity('Hoy gago ka'), isTrue);
      expect(mod.containsProfanity('What the fuck is this'), isTrue);
      expect(mod.sanitizeText('Hoy gago ka'), 'Hoy **** ka');

      final wavBytes = LobbyAudioService.synthesizeToneSequenceWav(
        const [523.25, 659.25],
        noteDurationMs: 50,
      );
      expect(wavBytes.length, greaterThan(44));
      expect(String.fromCharCodes(wavBytes.sublist(0, 4)), 'RIFF');
      expect(String.fromCharCodes(wavBytes.sublist(8, 12)), 'WAVE');
    },
  );

  test(
    'Phase 6: Parcha-ai AI Subject Mentors (Strictly PKLP, PPG, UCSP), Group Study Spaces in all 5 rooms, Personal Classroom Table Lock, Campus Shop Table Space Decor & Compact Room Bounds',
    () async {
      final service = LobbyDataService.instance;
      await service.init('2024-00777');

      // 1. Strict Portal Subject Constraint for AI Subject Mentor NPCs: ONLY PKLP, PPG, and UCSP (all 4 spaced in Faculty Office)
      expect(kAiSubjectMentors.length, 4);
      const allowedPortalSubjects = {'PKLP', 'PPG', 'UCSP'};
      for (final mentor in kAiSubjectMentors) {
        expect(mentor.primaryRoom, LobbyRoomId.facultyRoom);
        final baseSubject = mentor.subjectCode.split(' ').first;
        expect(
          allowedPortalSubjects.contains(baseSubject),
          isTrue,
          reason:
              'AI Mentor ${mentor.name} has subjectCode ${mentor.subjectCode}, which is outside {PKLP, PPG, UCSP}',
        );
        expect(findAiMentorById(mentor.id), isNotNull);
        expect(mentor.studyThoughts, isNotEmpty);

        // Verify AI Mentor strictly draws questions matching its Portal subject
        final q = service.pickRandomQuestionForSmallChest(
          mentor.id,
          preferredSubjectCode: mentor.subjectCode,
        );
        expect(
          q.subject.toUpperCase().startsWith(baseSubject),
          isTrue,
          reason:
              'AI Mentor ${mentor.name} (${mentor.subjectCode}) drew question with subject ${q.subject}',
        );
      }

      // 2. Group Study & Lounge Spaces are resolved cleanly for every room
      expect(kGroupStudySpaces, isNotEmpty);
      for (final room in LobbyRoomId.values) {
        final roomStudySpace = groupStudySpaceForRoom(room);
        expect(roomStudySpace.id, isNotEmpty);
      }

      // 3. Compact Room Bounds (`roomBounds`) eliminate dead space in every room
      for (final room in LobbyRoomId.values) {
        final bounds = room.roomBounds;
        expect(bounds.width, lessThan(kLobbyWorldWidth));
        expect(bounds.height, lessThan(kLobbyWorldHeight));
        expect(bounds.width, greaterThanOrEqualTo(400.0));
        expect(bounds.height, greaterThanOrEqualTo(400.0));
      }

      // 4. Personal Student Classroom Table Assignment & Exclusive Ownership Lock
      final assignedFor777 = assignedClassroomDeskSpotIdForStudent('2024-00777');
      expect(isPersonalClassroomDeskSpot(assignedFor777), isTrue);
      expect(
        canStudentSitAtSpot(
          spotId: assignedFor777,
          studentId: '2024-00777',
          preferredDeskSpotId: assignedFor777,
          isFaculty: false,
        ),
        isTrue,
      );
      // Other students' personal Classroom tables are locked once claimed
      final otherDeskId = kClassroomPersonalDeskSpotIds
          .firstWhere((id) => id != assignedFor777);
      expect(
        canStudentSitAtSpot(
          spotId: otherDeskId,
          studentId: '2024-00777',
          preferredDeskSpotId: assignedFor777,
          isFaculty: false,
        ),
        isFalse,
      );
      // Shared benches and non-personal seats are open to all students!
      expect(
        canStudentSitAtSpot(
          spotId: 'rest_park_bench_1',
          studentId: '2024-00777',
          isFaculty: false,
        ),
        isTrue,
      );
      // Faculty advisers can inspect any seat
      expect(
        canStudentSitAtSpot(
          spotId: 'rest_g11_desk_01',
          studentId: 'FAC-001',
          isFaculty: true,
        ),
        isTrue,
      );

      // 5. Campus Shop Table Space Decor (`kTableDecorCatalog` & `LobbyTableDecorConfig`)
      final shop = LobbyShopService.instance;
      expect(shop.itemsForCategory('table_chair').length, greaterThanOrEqualTo(4));
      expect(shop.itemsForCategory('table_light').length, greaterThanOrEqualTo(4));
      expect(shop.itemsForCategory('table_frame').length, greaterThanOrEqualTo(4));
      expect(shop.itemsForCategory('table_mat').length, greaterThanOrEqualTo(4));
      expect(shop.itemsForCategory('table_prop').length, greaterThanOrEqualTo(4));

      // Starter table chair ('tan_classic') is unlocked by default; 'emerald_ergo' costs XP
      expect(
        shop.isCosmeticUnlocked('table_chair', 'tan_classic', isFaculty: false),
        isTrue,
      );
      expect(
        shop.isCosmeticUnlocked('table_chair', 'emerald_ergo', isFaculty: false),
        isFalse,
      );

      // Attempting to equip locked table items before purchasing is blocked by sanitizeTableDecorForUnlocked
      await service.updateTableDecor(
        const LobbyTableDecorConfig(
          chairStyle: 'emerald_ergo',
          miniLight: 'fairy_warm',
        ),
      );
      expect(service.progress.tableDecor.chairStyle, 'tan_classic');
      expect(service.progress.tableDecor.miniLight, 'none');

      // Award XP, purchase the Table Space items in the Campus Shop, and equip them!
      final postedQuest = await service.postActivity(
        title: 'UCSP Fieldwork Reflection',
        subject: 'UCSP',
        activityUrl: 'https://example.com/ucsp-fieldwork',
        xpReward: 500,
        badgeName: 'Culture Explorer',
        badgeIcon: '🌍',
        postedBy: 'Dr. Jocano',
      );
      await service.markActivityLaunched(postedQuest.id);
      await service.completeActivity(postedQuest);

      expect(
        await service.purchaseShopCosmetic(
          itemKey: 'table_chair:emerald_ergo',
          costXp: shop.costForCosmetic('table_chair', 'emerald_ergo'),
        ),
        isTrue,
      );
      expect(
        await service.purchaseShopCosmetic(
          itemKey: 'table_light:fairy_warm',
          costXp: shop.costForCosmetic('table_light', 'fairy_warm'),
        ),
        isTrue,
      );
      expect(
        await service.purchaseShopCosmetic(
          itemKey: 'table_frame:gold_cert',
          costXp: shop.costForCosmetic('table_frame', 'gold_cert'),
        ),
        isTrue,
      );
      expect(
        await service.purchaseShopCosmetic(
          itemKey: 'table_mat:mint_pad',
          costXp: shop.costForCosmetic('table_mat', 'mint_pad'),
        ),
        isTrue,
      );
      expect(
        await service.purchaseShopCosmetic(
          itemKey: 'table_prop:zen_bonsai',
          costXp: shop.costForCosmetic('table_prop', 'zen_bonsai'),
        ),
        isTrue,
      );

      // Update and persist the student's Classroom Table Space Decor
      await service.updateTableDecor(
        const LobbyTableDecorConfig(
          chairStyle: 'emerald_ergo',
          miniLight: 'fairy_warm',
          deskFrame: 'gold_cert',
          deskMat: 'mint_pad',
          deskProp: 'zen_bonsai',
        ),
      );
      expect(service.progress.tableDecor.chairStyle, 'emerald_ergo');
      expect(service.progress.tableDecor.miniLight, 'fairy_warm');
      expect(service.progress.tableDecor.deskFrame, 'gold_cert');
      expect(service.progress.tableDecor.deskMat, 'mint_pad');
      expect(service.progress.tableDecor.deskProp, 'zen_bonsai');

      // 6. Radio Fallback Streams configured for reliable Android MediaPlayer streaming
      for (final station in LobbyRadioService.kStations) {
        expect(station.streamUrl, isNotEmpty);
        expect(station.fallbackStreamUrls, isNotEmpty);
      }
    },
  );

  test(
    'School Lobby Phase 7: Agency-Agents Walking & Talking AI Teachers (PKLP, PPG, UCSP) across all 5 rooms',
    () async {
      final service = LobbyDataService.instance;
      await service.init('2024-00777');

      final agency = LobbyAgencyAgentsService.instance;
      agency.resetForTesting();

      // 1. Verify all 8 AI Subject Teacher personas strictly match PKLP, PPG, or UCSP,
      //    ZERO live in Main Lobby, and all 4 active campus mentors are spaced inside Faculty Office!
      expect(kAgencyTeacherPersonas.length, 8);
      const allowedPortalSubjects = {'PKLP', 'PPG', 'UCSP'};
      for (final persona in kAgencyTeacherPersonas) {
        expect(
          allowedPortalSubjects.contains(persona.subjectCode),
          isTrue,
          reason:
              'Agency AI Teacher ${persona.name} has subject ${persona.subjectCode} outside {PKLP, PPG, UCSP}',
        );
        expect(persona.room, isNot(equals(LobbyRoomId.mainLobby)));
        expect(persona.identity, isNotEmpty);
        expect(persona.personalityVibe, isNotEmpty);
        expect(persona.coreMission, isNotEmpty);
        expect(persona.patrolWaypoints.length, greaterThanOrEqualTo(2));
      }

      // 2. Verify autonomous walking locomotion along waypoints in Faculty Office when player is far away
      final lakambiniBefore = agency.runtimeStateForId('small_chest_1')!;
      final startPos = lakambiniBefore.currentPos;
      var moved = false;
      for (var i = 0; i < 12; i++) {
        if (agency.tick(
          0.1,
          room: LobbyRoomId.facultyRoom,
          playerPos: const Offset(1100, 820),
        )) {
          moved = true;
        }
      }
      expect(moved, isTrue);
      final lakambiniAfterWalk = agency.runtimeStateForId('small_chest_1')!;
      expect(lakambiniAfterWalk.currentPos, isNot(equals(startPos)));

      // Verify Staff NPC in Main Lobby (Quest Giver Aiko) stays cleanly at her Reception desk
      final aikoBefore = agency.runtimeStateForId('npc_receptionist')!.currentPos;
      expect(aikoBefore, isNotNull);

      // 3. Verify proximity eye-contact, stopping, waving, and greeting within 115 px
      final nearPlayerPos =
          lakambiniAfterWalk.currentPos + const Offset(60, 0);
      final approached = agency.tick(
        0.05,
        room: LobbyRoomId.facultyRoom,
        playerPos: nearPlayerPos,
      );
      expect(approached, isTrue);
      final conversing = agency.runtimeStateForId('small_chest_1')!;
      expect(
        conversing.activityState,
        AgencyAgentActivityState.conversingWithPlayer,
      );
      expect(conversing.isWaving, isTrue);
      expect(conversing.facing, AvatarFacing.right);

      // 4. Verify live in-character conversational coaching for PKLP, PPG, and UCSP
      final pklpReply = agency.sendStudentMessage(
        agentId: 'small_chest_1',
        studentMessage: 'Ipaliwanag ang Polo y Servicio at Suffrage',
        studentName: 'Juan',
      );
      expect(pklpReply.toLowerCase(), contains('polo'));
      expect(
        agency.chatHistoryForAgent('small_chest_1').length,
        greaterThanOrEqualTo(3),
      );

      final ppgReply = agency.sendStudentMessage(
        agentId: 'small_chest_2',
        studentMessage: 'Explain the 4 Elements of a State vs. Nation',
        studentName: 'Juan',
      );
      expect(ppgReply.toLowerCase(), contains('sovereignty'));

      final ucspReply = agency.sendStudentMessage(
        agentId: 'small_chest_3',
        studentMessage: 'Cultural Relativism vs. Ethnocentrism',
        studentName: 'Juan',
      );
      expect(ucspReply.toLowerCase(), contains('cultural relativism'));

      // 5. Verify interactive zones expose all 4 AI Mentors cleanly in Faculty Office (and zero in Main Lobby!)
      final facultyZones = buildActiveInteractiveZones(
        service.subjectChests,
        room: LobbyRoomId.facultyRoom,
      );
      expect(facultyZones.any((z) => z.id == 'small_chest_1'), isTrue);
      expect(facultyZones.any((z) => z.id == 'small_chest_8'), isTrue);
      final mainZones = buildActiveInteractiveZones(
        service.subjectChests,
        room: LobbyRoomId.mainLobby,
      );
      expect(
        mainZones.where((z) => z.kind == InteractiveZoneKind.smallMysteryChest),
        isEmpty,
      );
    },
  );

  test(
    'School Lobby Phase 8: Chronicles of the Sovereign 7-Act LeafGreen RPG, Saligang Tala & patch-gg/pixelfx Engine',
    () async {
      final service = LobbyDataService.instance;
      await service.init('2024-00555');

      // 1. Verify Glowing Bookshelf Portal exists in Main Lobby interactive zones
      final mainZones = buildActiveInteractiveZones(
        service.subjectChests,
        room: LobbyRoomId.mainLobby,
      );
      expect(
        mainZones.any(
          (z) =>
              z.id == 'story_bookshelf_portal' &&
              z.kind == InteractiveZoneKind.storyBookshelfPortal,
        ),
        isTrue,
      );

      // 2. Verify patch-gg/pixelfx Dual-Buffer Frame, Deterministic PRNG, Pure & Simulated 120Hz Effects
      final frame = createFrame(64, 64);
      final auraFx = createFx(
        PixelFxPreset.bookshelfPortalAura,
        const PixelFxOptions(x: 32, y: 32, seed: 42),
      );
      auraFx.update(0.25);
      auraFx.draw(clearFrame(frame));
      final composited = compositeFrame(frame);
      expect(composited.any((px) => px != 0), isTrue);

      final swirlFx = createFx(
        PixelFxPreset.gbaBattleSwirl,
        const PixelFxOptions(x: 32, y: 32, seed: 99),
      );
      swirlFx.update(0.15);
      swirlFx.draw(clearFrame(frame));
      expect(compositeFrame(frame).any((px) => px != 0), isTrue);

      // 3. Verify all 7 Historical Acts, 4 Legal Doctrines, and Saligang Tala Catalog
      expect(kSovereignActs.length, 7);
      expect(kAlonDoctrineMoves.length, 4);
      expect(kSaligangTalaCatalog.length, greaterThanOrEqualTo(16));
      expect(kSovereignActs.first.zoneTitle, 'Isla Magtanggol');
      expect(kSovereignActs.last.zoneTitle, 'Highway of Gold');

      // 4. Verify Charter Seal XP & Master Historian ("Ang Tagapag-ingat") Badge unlocking
      final firstSealBadge = await service.awardSovereignCharterSealReward(
        sealId: kSovereignActs.first.charterSealId,
        sealName: kSovereignActs.first.charterSealName,
        sealIcon: kSovereignActs.first.charterSealIcon,
        sealColor: kSovereignActs.first.charterSealColor,
        totalSealsEarned: 1,
      );
      expect(firstSealBadge, isNotNull);
      expect(firstSealBadge!.id, 'badge_chronicle_keeper');

      final masterBadge = await service.awardSovereignCharterSealReward(
        sealId: kSovereignActs.last.charterSealId,
        sealName: kSovereignActs.last.charterSealName,
        sealIcon: kSovereignActs.last.charterSealIcon,
        sealColor: kSovereignActs.last.charterSealColor,
        totalSealsEarned: 7,
        completedAllSevenAltar: true,
      );
      expect(masterBadge, isNotNull);
      expect(masterBadge!.id, 'badge_master_historian');
      expect(masterBadge.badgeIcon, '👑');
    },
  );

  test(
    'Part 1/6: 240x160 GBA PixelFxFrame, Multi-Emitter Landmarks & Unrest Zone Tile Extraction across all 7 Acts',
    () {
      // 1. Verify authentic 240x160 GBA PixelFxFrame dimensions
      expect(kGbaFxFrameWidth, 240);
      expect(kGbaFxFrameHeight, 160);
      final gbaFrame = createFrame(kGbaFxFrameWidth, kGbaFxFrameHeight);
      expect(gbaFrame.colorBuffer.length, 240 * 160);
      expect(gbaFrame.lightBuffer.length, 240 * 160);

      // 2. Verify every one of the 7 Acts extracts valid Tribunal ('T'), Bahay ('B'), and Unrest ('U') points
      for (final act in kSovereignActs) {
        final tribunalPts = extractMapTileFxPoints(
          act.asciiMap,
          'T',
          clusterCentroids: true,
        );
        final bahayPts = extractMapTileFxPoints(
          act.asciiMap,
          'B',
          clusterCentroids: false,
        );
        final unrestPts = extractMapTileFxPoints(
          act.asciiMap,
          'U',
          clusterCentroids: true,
        );
        expect(tribunalPts.length, 1,
            reason: '${act.romanNumeral} must have 1 unified Tribunal Hall span');
        expect(bahayPts, isNotEmpty,
            reason: '${act.romanNumeral} must have at least 1 Bahay-Pulungan');
        expect(unrestPts, isNotEmpty,
            reason: '${act.romanNumeral} must have at least 1 Unrest Zone cluster');
      }

      // 3. Verify localized multi-emitter points for Torch Flicker (Act II & III) and Curfew Searchlight (Act VI)
      final act2Torches = computeActAmbientEmitterPoints(kSovereignActs[1]);
      expect(act2Torches.length, greaterThanOrEqualTo(3));
      final act6Searchlights = computeActAmbientEmitterPoints(kSovereignActs[5]);
      expect(act6Searchlights.length, 3);

      // 4. Verify multi-emitter drawAtPoints renders both Unrest ripples and localized Torches into 240x160 frame
      final unrestFx = createFx(
        PixelFxPreset.unrestZoneRipples,
        const PixelFxOptions(x: 120, y: 80, seed: 202),
      );
      unrestFx.update(0.35);
      final act1UnrestPts = extractMapTileFxPoints(
        kSovereignActs.first.asciiMap,
        'U',
        clusterCentroids: true,
      );
      unrestFx.drawAtPoints(clearFrame(gbaFrame), act1UnrestPts);
      expect(compositeFrame(gbaFrame).any((px) => px != 0), isTrue);

      final torchFx = createFx(
        PixelFxPreset.torchFlicker,
        const PixelFxOptions(x: 120, y: 80, seed: 997),
      );
      torchFx.update(0.25);
      torchFx.drawAtPoints(clearFrame(gbaFrame), act2Torches);
      expect(compositeFrame(gbaFrame).any((px) => px != 0), isTrue);
    },
  );

  test(
    'Part 2/6: Smooth GBA Tile Interpolation, Wall-Bump Rebound, 4-Dir Facing & Puzzle Prop Mapping',
    () {
      // 1. Verify smooth 150ms tile-to-tile glide interpolation
      final motion = AlonOverworldMotionState(col: 5, row: 11, facing: 'up');
      expect(motion.isMoving, isFalse);
      motion.startMoveTo(6, 11, 'right');
      expect(motion.isMoving, isTrue);
      expect(motion.facing, 'right');
      expect(motion.stepAnimFrame, 1);

      motion.tick(0.075); // Halfway through 150ms step
      expect(motion.visualCol, greaterThan(5.0));
      expect(motion.visualCol, lessThan(6.0));
      expect(motion.visualRow, 11.0);

      motion.tick(0.10); // Completed step
      expect(motion.isMoving, isFalse);
      expect(motion.visualCol, 6.0);

      // 2. Verify directional wall-bump rebound offset
      motion.triggerWallBump('up');
      expect(motion.isBumping, isTrue);
      motion.tick(0.07);
      expect(motion.bumpPixelOffset.dy, lessThan(0.0));
      motion.tick(0.10);
      expect(motion.isBumping, isFalse);
      expect(motion.bumpPixelOffset, Offset.zero);

      // 3. Verify immediate snapTo for Act transitions & Bahay-Pulungan respawn
      motion.snapTo(9, 12, facing: 'down');
      expect(motion.visualCol, 9.0);
      expect(motion.visualRow, 12.0);
      expect(motion.isMoving, isFalse);

      // 4. Verify 4-directional AvatarFacing mapping
      expect(parseStoryFacing('up'), AvatarFacing.up);
      expect(parseStoryFacing('down'), AvatarFacing.down);
      expect(parseStoryFacing('left'), AvatarFacing.left);
      expect(parseStoryFacing('right'), AvatarFacing.right);

      // 5. Verify every Puzzle Node across all 7 Acts resolves to a bespoke pixel prop
      final propMap = <String, SovereignPuzzlePropKind>{};
      for (final act in kSovereignActs) {
        for (final entity
            in act.entities.where((e) => e.role == 'puzzle_node')) {
          propMap[entity.id] = resolvePuzzleNodePropKind(entity, act.actNumber);
        }
      }
      expect(propMap.length, greaterThanOrEqualTo(14));
      expect(propMap['act1_umalohokan'], SovereignPuzzlePropKind.bronzeBell);
      expect(propMap['act1_babaylan'], SovereignPuzzlePropKind.sanduguanCup);
      expect(propMap['act2_audiencia'], SovereignPuzzlePropKind.waxScroll);
      expect(propMap['act4_suffragist'], SovereignPuzzlePropKind.ballotBox);
      expect(propMap['act6_press_clause_1'],
          SovereignPuzzlePropKind.printingPress);
      expect(
          propMap['act6_press_clause_2'], SovereignPuzzlePropKind.habeasShield);
      expect(propMap['act7_edsa_citizens'], SovereignPuzzlePropKind.edsaFlowers);
    },
  );

  test(
    'Part 3/6: GBA Battle Arena 9 Historical Portrait Roles, Choreography State & 240x120 pixelfx Beam',
    () {
      // 1. Verify all 9 historical portrait roles exist across the 7-Act campaign
      final resolvedRoles = <SovereignBattlePortraitRole>{};
      for (final act in kSovereignActs) {
        resolvedRoles.add(
          resolveBattlePortraitRole(act.randomUnrestEncounter.spriteRole),
        );
        for (final e in act.entities) {
          if (e.battleSpec != null) {
            resolvedRoles.add(
              resolveBattlePortraitRole(e.battleSpec!.spriteRole),
            );
          }
        }
      }
      expect(resolvedRoles, containsAll(SovereignBattlePortraitRole.values));

      // 2. Verify GBA Battle Choreography transitions (slide-in, doctrine strike, counter)
      final choreo = SovereignBattleChoreographyState();
      choreo.startIntro();
      expect(choreo.introSlideProgress, 0.0);
      choreo.tick(0.25);
      expect(choreo.introSlideProgress, greaterThan(0.4));
      choreo.tick(0.30);
      expect(choreo.introSlideProgress, 1.0);

      choreo.triggerAlonDoctrineStrike(0xFFFACC15);
      expect(choreo.alonAttackLunge, 1.0);
      expect(choreo.opponentHitFlash, 1.0);
      expect(choreo.isProjectileActive, isTrue);
      expect(choreo.projectileFromAlon, isTrue);
      choreo.tick(0.16);
      expect(choreo.projectileProgress, greaterThan(0.4));
      choreo.tick(0.40);
      expect(choreo.alonAttackLunge, 0.0);
      expect(choreo.isProjectileActive, isFalse);

      choreo.triggerOpponentCounter(0xFFEF4444);
      expect(choreo.opponentLunge, 1.0);
      expect(choreo.alonHitFlash, 1.0);
      expect(choreo.projectileFromAlon, isFalse);

      // 3. Verify 240x120 battle FX frame + drawDoctrineProjectileBeam rendering
      final battleFrame = createFrame(kGbaBattleFxWidth, kGbaBattleFxHeight);
      expect(battleFrame.colorBuffer.length, 240 * 120);
      drawDoctrineProjectileBeam(
        clearFrame(battleFrame),
        x0: 68,
        y0: 84,
        x1: 176,
        y1: 48,
        progress: 0.55,
        coreColor: 0xFFFFFFFF,
        glowColor: 0xFFFACC15,
      );
      expect(compositeFrame(battleFrame).any((px) => px != 0), isTrue);
    },
  );

  test(
    'Part 4/6: Strict AI Mentor Room Isolation, Solid Furniture Colliders, Nickname Moderation & Radio Clock Clamp',
    () async {
      final service = LobbyDataService.instance;
      await service.init('2024-00444');

      // 1. Strict room isolation: Main Lobby has ZERO NPC Teachers (only Quest Giver Aiko);
      //    all 4 AI Mentors live in Faculty Office with zero ghost leaks!
      final lobbyMentors = buildActiveInteractiveZones(
        service.subjectChests,
        room: LobbyRoomId.mainLobby,
      )
          .where((z) => z.kind == InteractiveZoneKind.smallMysteryChest)
          .map((z) => z.id)
          .toSet();
      expect(lobbyMentors, isEmpty);
      final facultyMentors = buildActiveInteractiveZones(
        service.subjectChests,
        room: LobbyRoomId.facultyRoom,
      )
          .where((z) => z.kind == InteractiveZoneKind.smallMysteryChest)
          .map((z) => z.id)
          .toSet();
      expect(
        facultyMentors,
        equals({'small_chest_1', 'small_chest_2', 'small_chest_3', 'small_chest_8'}),
      );

      // 2. Solid furniture colliders include counters/trees/fountain while keeping A* walkable
      final lobbySolids = buildLobbySolids(
        service.subjectChests,
        room: LobbyRoomId.mainLobby,
      );
      final parkSolids = buildLobbySolids(
        service.subjectChests,
        room: LobbyRoomId.park,
      );
      expect(lobbySolids.length, greaterThan(4));
      expect(parkSolids.length, greaterThan(8));
      final nav = LobbyNavGrid(
        cols: kLobbyCols,
        rows: kLobbyRows,
        solids: lobbySolids,
      );
      expect(nav.findPath(kPlayerSpawnPoint, const Offset(768, 224)), isNotEmpty);

      // 3. Avatar Nickname Profanity Sanitization (local save + incoming MQTT/UDP payload)
      await AvatarSpriteCache.instance.saveNickname('2024-00444', 'gago_student');
      final savedNick = await AvatarSpriteCache.instance.loadSavedNickname(
        '2024-00444',
        fallbackName: 'Student',
      );
      expect(savedNick.toLowerCase().contains('gago'), isFalse);

      final presence = LobbyPresenceService.instance;
      presence.enableNetworkTransport = false;
      presence.handleIncomingPresencePayload({
        'app': 'mis_shs_lobby_v1',
        'type': 'hello_join',
        'peerKey': '2024-00777_12345',
        'userId': '2024-00777',
        'nickname': 'putangina_troll',
        'room': 'mainLobby',
        'x': 500.0,
        'y': 500.0,
      });
      final remote = presence.allRemotePlayers
          .firstWhere((p) => p.userId == '2024-00777');
      expect(remote.nickname.toLowerCase().contains('putangina'), isFalse);
      presence.handleIncomingPresencePayload({
        'app': 'mis_shs_lobby_v1',
        'type': 'leave',
        'peerKey': '2024-00777_12345',
      });

      // 4. Campus Radio remote sync clamps malicious future timestamps (+24h skew)
      final radio = LobbyRadioService.instance;
      radio.resetForTesting();
      final localNow = 1700000000000;
      final forgedFutureTs = localNow + (24 * 60 * 60 * 1000);
      radio.applyRemoteRadioSync(
        stationId: 'rg_manila_opm',
        changedAtMs: forgedFutureTs,
        changedBy: 'SkewedPeer',
        localNowMs: localNow,
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(radio.lastChangedAtMs, lessThanOrEqualTo(localNow));
      expect(
        radio.remainingCooldownSeconds(nowMs: localNow),
        lessThanOrEqualTo(3600),
      );
    },
  );

  test(
    'Part 5/6: ReviewerOutlineExtractor Slide Regex & Entities, Drive Chest Sync, Schedule Dismissal & Dark Mode',
    () async {
      // 1. Verify ReviewerOutlineExtractor does NOT split slide-header/slide-body into fake parts
      //    and does NOT double-unescape `&amp;lt;`!
      const sampleHtml = '''
        <section class="slide">
          <div class="slide-header"><h1>Philippine Constitution</h1></div>
          <div class="slide-body"><p>Article II &amp;lt;Sovereignty&amp;gt; resides in the people.</p></div>
        </section>
        <section class="slide">
          <div class="slide-title"><h2>Three Co-Equal Branches</h2></div>
          <div class="slide-body"><p>Legislative, Executive, and Judicial.</p></div>
        </section>
      ''';
      final extracted = ReviewerOutlineExtractor.extractOutline(
        rawHtml: sampleHtml,
        reviewerTitle: 'PPG Week 3',
      );
      expect(extracted.contains('[PART 1 OF 2]'), isTrue);
      expect(extracted.contains('[PART 2 OF 2]'), isTrue);
      expect(extracted.contains('[PART 3 OF'), isFalse);
      expect(extracted.contains('&lt;Sovereignty&gt;'), isTrue);

      // 2. Verify Google Drive Reviewer syncing populates `driveFileId` (`isFromDrive == true`) cleanly
      final service = LobbyDataService.instance;
      await service.init('2024-00515');
      final added = service.mergeDriveReviewerFilesForSubject(
        'PPG',
        const <ReviewerFile>[
          ReviewerFile(
            id: 'drive_abc123',
            name: 'Week 4 Checks and Balances.html',
            mimeType: 'text/html',
            url: 'https://drive.google.com/file/d/drive_abc123/view',
          ),
        ],
      );
      expect(added, 1);
      // Duplicate merge is a no-op
      final addedAgain = service.mergeDriveReviewerFilesForSubject(
        'PPG',
        const <ReviewerFile>[
          ReviewerFile(
            id: 'drive_abc123',
            name: 'Week 4 Checks and Balances.html',
            mimeType: 'text/html',
            url: 'https://drive.google.com/file/d/drive_abc123/view',
          ),
        ],
      );
      expect(addedAgain, 0);
      final ppgChest = service.subjectChests.firstWhere(
        (c) => LobbyDataService.normalizeSubjectCode(c.subjectName) == 'PPG',
      );
      final driveItem = ppgChest.reviewers
          .firstWhere((r) => r.driveFileId == 'drive_abc123');
      expect(driveItem.isFromDrive, isTrue);
      expect(driveItem.fileType, 'HTML');

      // 3. Verify StudentScheduleOverlay per-period dismissal stays dismissed for the same class
      final p1 = StudentScheduleOverlay.buildScheduleSessionKey(
          'Monday', 'PPG', '08:00 AM');
      final p2 = StudentScheduleOverlay.buildScheduleSessionKey(
          'Monday', 'UCSP', '09:30 AM');
      expect(
        StudentScheduleOverlay.shouldShowInClassWarning(
          activeSessionKey: p1,
          dismissedSessionKey: null,
        ),
        isTrue,
      );
      expect(
        StudentScheduleOverlay.shouldShowInClassWarning(
          activeSessionKey: p1,
          dismissedSessionKey: p1,
        ),
        isFalse,
      );
      expect(
        StudentScheduleOverlay.shouldShowInClassWarning(
          activeSessionKey: p2,
          dismissedSessionKey: p1,
        ),
        isTrue,
      );

      // 4. Verify Dark Mode activeCard & activeBg switch cleanly
      await ThemeController.instance.setDarkMode(true);
      expect(PortalColors.activeCard, PortalColors.darkSurface);
      expect(PortalColors.activeBg, PortalColors.darkBg);
      await ThemeController.instance.setDarkMode(false);
      expect(PortalColors.activeCard, Colors.white);
      expect(PortalColors.activeBg, PortalColors.parchment);
    },
  );

  test(
    'Part 6/6: Cloud Save + SovereignCampaignSave Merge, spentXp Union Reconciliation, iOS NDEF UTF-16/URI, WorkManager Scanner Creds, ApiException & Retry Cap',
    () async {
      // 1. Multi-device cloud merge: union unlocked cosmetics must sum paid costs (preventing XP duplication)
      //    and merge bundled SovereignCampaignSave Charter Seals & Saligang Tala entries.
      const localProgress = StudentLobbyProgress(
        xp: 400,
        spentXp: 90,
        unlockedCosmetics: <String>{'hat:5-1', 'outfit:1-1'}, // hat:5-1 = 90 XP, outfit:1-1 = starter (0 XP)
      );
      const localCampaign = SovereignCampaignSave(
        currentActNumber: 2,
        earnedSealIds: <String>{'seal_act1_balangay'},
        unlockedSaligangTalaIds: <String>{'tala_barangay', 'tala_datu'},
        activatedPuzzleNodeIds: <String>{'act1_node_1'},
      );
      const cloudCampaign = SovereignCampaignSave(
        currentActNumber: 4,
        earnedSealIds: <String>{'seal_act1_balangay', 'seal_act3_malolos'},
        unlockedSaligangTalaIds: <String>{'tala_malolos'},
        defeatedEntityIds: <String>{'act3_boss_calderon'},
      );
      final cloudPayload = <String, dynamic>{
        ...const StudentLobbyProgress(
          xp: 350,
          spentXp: 75,
          unlockedCosmetics: <String>{'outfit:4-1'}, // outfit:4-1 = 75 XP
        ).toJson(),
        'sovereignCampaign': cloudCampaign.toJson(),
      };

      final merged = LobbyDataService.mergeCloudPayload(
        localProgress: localProgress,
        localCampaign: localCampaign,
        cloudPayload: cloudPayload,
      );
      expect(merged.progress.xp, 400);
      expect(
        merged.progress.unlockedCosmetics,
        containsAll(<String>['hat:5-1', 'outfit:4-1', 'outfit:1-1']),
      );
      // 90 (hat:5-1) + 75 (outfit:4-1) + 0 (starter outfit:1-1) = 165 XP spent
      expect(merged.progress.spentXp, 165);
      expect(merged.progress.availableXp, 235);
      expect(merged.campaign, isNotNull);
      expect(merged.campaign!.currentActNumber, 4);
      expect(
        merged.campaign!.earnedSealIds,
        containsAll(<String>['seal_act1_balangay', 'seal_act3_malolos']),
      );
      expect(
        merged.campaign!.unlockedSaligangTalaIds,
        containsAll(<String>['tala_barangay', 'tala_datu', 'tala_malolos']),
      );
      expect(merged.campaign!.defeatedEntityIds, contains('act3_boss_calderon'));
      expect(merged.campaign!.activatedPuzzleNodeIds, contains('act1_node_1'));

      // 2. iOS NFC NDEF decoding: UTF-8 Text, UTF-16 BE/LE Text with BOM, and 0x55 URI Prefix restoration
      final utf8TextPayload = <int>[0x02, 0x65, 0x6E, ...utf8.encode('2024-00123')];
      expect(
        decodeNdefPayloadBytes(type: const [0x54], payload: utf8TextPayload),
        '2024-00123',
      );
      // UTF-16 BE with BOM (0xFE, 0xFF) for "AB-9"
      final utf16BePayload = <int>[
        0x82, // UTF-16 bit (0x80) | langLen=2
        0x65, 0x6E, // "en"
        0xFE, 0xFF, // BE BOM
        0x00, 0x41, // 'A'
        0x00, 0x42, // 'B'
        0x00, 0x2D, // '-'
        0x00, 0x39, // '9'
      ];
      expect(
        decodeNdefPayloadBytes(type: const [0x54], payload: utf16BePayload),
        'AB-9',
      );
      // UTF-16 LE with BOM (0xFF, 0xFE) for "2024"
      final utf16LePayload = <int>[
        0x82,
        0x65, 0x6E,
        0xFF, 0xFE, // LE BOM
        0x32, 0x00, // '2'
        0x30, 0x00, // '0'
        0x32, 0x00, // '2'
        0x34, 0x00, // '4'
      ];
      expect(
        decodeNdefPayloadBytes(type: const [0x54], payload: utf16LePayload),
        '2024',
      );
      // URI Record (0x55) with prefix code 0x04 ("https://")
      final uriPayload = <int>[
        0x04,
        ...utf8.encode('portal.mis.edu/pass?id=2024-00123'),
      ];
      final decodedUri =
          decodeNdefPayloadBytes(type: const [0x55], payload: uriPayload);
      expect(decodedUri, 'https://portal.mis.edu/pass?id=2024-00123');
      expect(Uri.tryParse(decodedUri)?.queryParameters['id'], '2024-00123');

      // 3. Background WorkManager scanner sync credentials survive "Stay Signed In = false"
      //    and are cleanly cleared on explicit logout.
      final facultySession = UserSession(
        id: 'FAC-001',
        name: 'Prof. Santos',
        isFaculty: true,
        subjects: const <SubjectItem>[],
        scannerAuthToken: 'hmac-scanner-token-123',
      );
      await SessionService.instance.saveSession(
        facultySession,
        staySignedIn: false,
      );
      SessionService.instance.resetMemoryCacheForTesting();
      expect(await SessionService.instance.restoreSession(), isNull);
      final bgCreds = await SessionService.instance.getScannerSyncCredentials();
      expect(bgCreds, isNotNull);
      expect(bgCreds!.facultyId, 'FAC-001');
      expect(bgCreds.scannerAuthToken, 'hmac-scanner-token-123');

      await SessionService.instance.clearSession();
      expect(await SessionService.instance.getScannerSyncCredentials(), isNull);

      // 4. ApiService.assertServerSuccess throws server-rejection ApiException (not masked by kv_cache)
      expect(
        () => ApiService.assertServerSuccess(
          const <String, dynamic>{
            'success': false,
            'message': 'Records not found.',
          },
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.isServerRejection, 'isServerRejection', isTrue)
              .having((e) => e.message, 'message', 'Records not found.'),
        ),
      );
      expect(
        () => ApiService.assertServerSuccess(
          const <String, dynamic>{
            'status': 'ERROR',
            'message': 'Portal maintenance error',
          },
          checkStatusErrorOnly: true,
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.isServerRejection, 'isServerRejection', isTrue),
        ),
      );

      // 5. LocalDatabase retry cap prevents malformed rows (>= 5 retries) from starving the queue
      final retryableScan = ScanLogEntry(
        logId: 'log_ok',
        scanType: ScanMode.attendance,
        timestamp: '2026-11-23 08:00:00',
        studentId: '2024-00123',
        subject: 'PPG',
        pointsAwarded: null,
        syncStatus: 'failed',
        retryCount: 4,
        createdAt: 1000,
      );
      final quarantinedScan = ScanLogEntry(
        logId: 'log_bad',
        scanType: ScanMode.attendance,
        timestamp: '2026-11-23 08:01:00',
        studentId: '2024-00123',
        subject: 'PPG',
        pointsAwarded: null,
        syncStatus: 'failed',
        retryCount: 5,
        createdAt: 1001,
      );
      final syncedScan = ScanLogEntry(
        logId: 'log_done',
        scanType: ScanMode.recitation,
        timestamp: '2026-11-23 08:02:00',
        studentId: '2024-00123',
        subject: 'PPG',
        pointsAwarded: 1,
        syncStatus: 'synced',
        retryCount: 0,
        createdAt: 1002,
      );
      expect(LocalDatabase.isEligibleForRetry(retryableScan), isTrue);
      expect(LocalDatabase.isEligibleForRetry(quarantinedScan), isFalse);
      expect(LocalDatabase.isEligibleForRetry(syncedScan), isFalse);
    },
  );

  testWidgets(
    'SpriteCast Integration: Unique Per-Student Classroom Desks, Claimable Seats, Multiplayer Desk Sync & Live Pixel Desk Studio',
    (WidgetTester tester) async {
      // 1. All 32 personal desks (16 Grade 11 + 16 Grade 12) have distinct geometry & spot IDs
      expect(kGrade11DeskGeometries.length, 16);
      expect(kGrade12DeskGeometries.length, 16);
      expect(kClassroomDeskGeometries.length, 32);
      expect(
        kClassroomDeskGeometries.map((g) => g.spotId).toSet().length,
        32,
      );

      // 2. Different students receive distinct personal desks (no longer forced onto 1 shared desk!)
      final assignedDesks = <String>{
        assignedClassroomDeskSpotIdForStudent('2024-00101'),
        assignedClassroomDeskSpotIdForStudent('2024-00102'),
        assignedClassroomDeskSpotIdForStudent('2024-00103'),
        assignedClassroomDeskSpotIdForStudent('2024-00104'),
        assignedClassroomDeskSpotIdForStudent('2024-00105'),
      };
      expect(assignedDesks.length, greaterThanOrEqualTo(4));

      // 3. Students can claim a specific Grade 11 or Grade 12 personal desk and persist it in StudentLobbyProgress
      final dataService = LobbyDataService.instance;
      await dataService.init('2024-00612');
      await dataService.setAssignedDeskSpotId('rest_g11_desk_10');
      expect(dataService.progress.assignedDeskSpotId, 'rest_g11_desk_10');
      expect(
        canStudentSitAtSpot(
          spotId: 'rest_g11_desk_10',
          studentId: '2024-00612',
          preferredDeskSpotId: dataService.progress.assignedDeskSpotId,
          isFaculty: false,
        ),
        isTrue,
      );
      expect(
        canStudentSitAtSpot(
          spotId: 'rest_g11_desk_02',
          studentId: '2024-00612',
          preferredDeskSpotId: dataService.progress.assignedDeskSpotId,
          isFaculty: false,
        ),
        isFalse,
      );

      // 4. Multiplayer presence carries each classmate's claimed desk & SpriteCast decor live
      final presence = LobbyPresenceService.instance;
      presence.handleIncomingPresencePayload(<String, dynamic>{
        'app': 'mis_shs_lobby_v1',
        'type': 'state',
        'peerKey': 'peer_desk_test_1',
        'userId': '2024-00988',
        'nickname': 'Luna_HUMSS',
        'isFaculty': false,
        'look': 'preset:Alex',
        'desk': 'rest_g12_desk_05',
        'decor': 'cyber_neon|galaxy_mat|starlight_lantern|holo_plaque|zen_bonsai',
        'room': 'grade12Classroom',
        'x': 960,
        'y': 606,
        'facing': 'up',
        'isWalking': false,
        'rest': 'sitting',
        'sessionMs': 2000,
        'seq': 1,
      });
      final luna = presence.allRemotePlayers
          .firstWhere((p) => p.userId == '2024-00988');
      expect(luna.deskSpotId, 'rest_g12_desk_05');
      expect(luna.tableDecor.chairStyle, 'cyber_neon');
      expect(luna.tableDecor.deskMat, 'galaxy_mat');
      expect(luna.tableDecor.miniLight, 'starlight_lantern');
      expect(luna.tableDecor.deskFrame, 'holo_plaque');
      expect(luna.tableDecor.deskProp, 'zen_bonsai');
      // And Luna's claimed desk is immediately persisted into the shared registry for cross-room visibility!
      expect(
        dataService.claimedDesksBySpotId['rest_g12_desk_05']?.nickname,
        'Luna_HUMSS',
      );

      // 5. SpriteCast palettes, quantized wind sway, and Desk Studio pixel widgets render cleanly
      expect(SpriteCastPalette.endesga32.length, 32);
      expect(SpriteCastPalette.sweetie16.length, 16);
      final swayVal = SpriteCastEngine.windSwayPx(15, 7, px: 1.0);
      expect(<double>[-1.0, 0.0, 1.0].contains(swayVal), isTrue);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                SpriteCastDeskStudioPreview(
                  decor: LobbyTableDecorConfig(
                    chairStyle: 'cyber_neon',
                    deskMat: 'galaxy_mat',
                    miniLight: 'starlight_lantern',
                    deskFrame: 'holo_plaque',
                    deskProp: 'zen_bonsai',
                  ),
                  ownerLabel: "★ Alon's Desk #10",
                  nightPreview: true,
                  animTick: 12,
                ),
                SpriteCastDeskItemThumbnail(
                  category: 'table_prop',
                  partId: 'trophy_mug',
                ),
              ],
            ),
          ),
        ),
      );
      expect(find.byType(SpriteCastDeskStudioPreview), findsOneWidget);
      expect(find.byType(SpriteCastDeskItemThumbnail), findsOneWidget);
    },
  );

  test(
    'Dungeon Part 1/8: 19 Tile Types, 7 Era Themes, 10 Charms, 5 Silk Skills, Save Merge & Silksong 2D Physics (Coyote, Buffer, Wall-Jump, Dash, Pogo, Grapple, Crumble, Spikes)',
    () {
      // 1. Models, Themes, Charms, Skills & Save round-trip/merge
      expect(kDungeonEraThemes.length, 7);
      expect(kDungeonCharmCatalog.length, 10);
      expect(kDungeonSilkSkills.length, 5);
      expect(dungeonTileFromChar('^').isPogoTarget, isTrue);
      expect(dungeonTileFromChar('O').isPogoTarget, isTrue);
      expect(dungeonTileFromChar('=').isOneWay, isTrue);
      expect(dungeonTileFromChar('H').isClimbable, isTrue);

      const saveA = DungeonProgressSave(
        archipelagoShards: 85,
        bladeTier: DungeonBladeTier.kampilanEdge,
        unlockedCharmIds: <String>{'tarsier_lantern', 'quick_slash_bolo'},
        equippedCharmIds: <String>['tarsier_lantern', 'quick_slash_bolo'],
        defeatedBossIds: <String>{'boss_act1_datu'},
      );
      final roundTrip = DungeonProgressSave.fromJson(saveA.toJson());
      expect(roundTrip.archipelagoShards, 85);
      expect(roundTrip.bladeTier, DungeonBladeTier.kampilanEdge);
      expect(roundTrip.usedCharmNotches, 3); // 1 + 2

      const saveB = DungeonProgressSave(
        archipelagoShards: 120,
        bladeTier: DungeonBladeTier.malolosSteel,
        unlockedCharmIds: <String>{'tarsier_lantern', 'sovereign_heart'},
        defeatedBossIds: <String>{'boss_act2_governor'},
      );
      // Authoritative snapshot wins consumable Shards (anti-duplication & death-penalty integrity!)
      final mergedSave = saveA.mergeWith(saveB, preferOtherSnapshot: true);
      expect(mergedSave.archipelagoShards, 120);
      final localWinsMerge = saveA.mergeWith(saveB);
      expect(localWinsMerge.archipelagoShards, 85);
      expect(mergedSave.bladeTier, DungeonBladeTier.malolosSteel);
      expect(
        mergedSave.unlockedCharmIds,
        containsAll(<String>['tarsier_lantern', 'quick_slash_bolo', 'sovereign_heart']),
      );
      expect(
        mergedSave.defeatedBossIds,
        containsAll(<String>['boss_act1_datu', 'boss_act2_governor']),
      );

      // 2. Test Chamber (24 x 12 tiles) with ledge, one-way bridge, wall, grapple ring, crumble block & spikes
      const testChamberSpec = DungeonChamberSpec(
        id: 'test_physics_room',
        actNumber: 1,
        title: 'Physics Crucible',
        subtitle: 'Unit Test Chamber',
        defaultSpawnCol: 2,
        defaultSpawnRow: 8,
        asciiGrid: <String>[
          '########################',
          '#......................#',
          '#......................#',
          '#..........G...........#',
          '#......................#',
          '#....====..............#',
          '#......................#',
          '#...............#......#',
          '#...............#......#',
          '######..CC....^^#......#',
          '#...............#......#',
          '########################',
        ],
      );

      final engine = DungeonPhysicsEngine();

      // 2a. Coyote Time: walk off row 9 ledge (col 5 -> col 6), wait 50ms airborne, jump still fires!
      final chamber1 = DungeonChamberRuntime(testChamberSpec);
      final player = DungeonPlayerPhysicsState(
        x: 5 * kDungeonTileSize + 2,
        y: 9 * kDungeonTileSize - 14.0,
      );
      // Settle on ledge first
      engine.step(
        dt: 1 / 60,
        player: player,
        chamber: chamber1,
        input: const DungeonPlayerInput(),
      );
      expect(player.isGrounded, isTrue);
      // Step right off the ledge into air (col 6)
      player.x = 6 * kDungeonTileSize + 4;
      engine.step(
        dt: 0.05,
        player: player,
        chamber: chamber1,
        input: const DungeonPlayerInput(moveX: 1.0),
      );
      expect(player.isGrounded, isFalse);
      expect(player.coyoteTimer, greaterThan(0.0));
      final coyoteEvents = engine.step(
        dt: 1 / 60,
        player: player,
        chamber: chamber1,
        input: const DungeonPlayerInput(jumpJustPressed: true, jumpHeld: true),
      );
      expect(
        coyoteEvents.any((e) => e.kind == DungeonPhysicsEventKind.jumped),
        isTrue,
      );
      expect(player.vy, lessThan(-300.0));

      // 2b. Jump Buffering: press jump slightly before landing -> auto-jumps on touch!
      final pBuf = DungeonPlayerPhysicsState(
        x: 2 * kDungeonTileSize,
        y: 9 * kDungeonTileSize - 22.0,
        vy: 140.0,
      );
      final bufEvents = <DungeonPhysicsEvent>[];
      bufEvents.addAll(
        engine.step(
          dt: 1 / 60,
          player: pBuf,
          chamber: chamber1,
          input: const DungeonPlayerInput(jumpJustPressed: true, jumpHeld: true),
        ),
      );
      for (var i = 0; i < 6; i++) {
        bufEvents.addAll(
          engine.step(
            dt: 1 / 60,
            player: pBuf,
            chamber: chamber1,
            input: const DungeonPlayerInput(jumpHeld: true),
          ),
        );
      }
      expect(
        bufEvents.any((e) => e.kind == DungeonPhysicsEventKind.jumped),
        isTrue,
      );

      // 2c. One-Way Platform landing & Down+Jump Drop-Through
      final pOneWay = DungeonPlayerPhysicsState(
        x: 6 * kDungeonTileSize,
        y: 5 * kDungeonTileSize - 16.0,
        vy: 80.0,
      );
      for (var i = 0; i < 6; i++) {
        engine.step(
          dt: 1 / 60,
          player: pOneWay,
          chamber: chamber1,
          input: const DungeonPlayerInput(),
        );
      }
      expect(pOneWay.isGrounded, isTrue);
      expect(pOneWay.isOnOneWayPlatform, isTrue);
      final yOnBridge = pOneWay.y;
      engine.step(
        dt: 1 / 60,
        player: pOneWay,
        chamber: chamber1,
        input: const DungeonPlayerInput(moveY: 1.0, jumpJustPressed: true),
      );
      for (var i = 0; i < 6; i++) {
        engine.step(
          dt: 1 / 60,
          player: pOneWay,
          chamber: chamber1,
          input: const DungeonPlayerInput(),
        );
      }
      expect(pOneWay.y, greaterThan(yOnBridge + 8.0));

      // 2d. Wall-Slide & Wall-Jump off col 16 solid pillar
      final pWall = DungeonPlayerPhysicsState(
        x: 16 * kDungeonTileSize - 10.5,
        y: 7 * kDungeonTileSize,
        vy: 260.0,
      );
      engine.step(
        dt: 0.04,
        player: pWall,
        chamber: chamber1,
        input: const DungeonPlayerInput(moveX: 1.0),
      );
      expect(pWall.isWallSliding, isTrue);
      expect(pWall.vy, lessThanOrEqualTo(engine.tunables.wallSlideMaxFall + 1.0));
      final wjEvents = engine.step(
        dt: 1 / 60,
        player: pWall,
        chamber: chamber1,
        input: const DungeonPlayerInput(
          moveX: 1.0,
          jumpJustPressed: true,
          jumpHeld: true,
        ),
      );
      expect(
        wjEvents.any((e) => e.kind == DungeonPhysicsEventKind.wallJumped),
        isTrue,
      );
      expect(pWall.vx, lessThan(-150.0)); // kicked left away from right wall
      expect(pWall.vy, lessThan(-300.0));

      // 2e. Air Silk Dash (consumes airDash + grants i-frames + ghost trail) & Pogo Reset!
      final pDash = DungeonPlayerPhysicsState(
        x: 6 * kDungeonTileSize,
        y: 2 * kDungeonTileSize,
        facing: 1,
      );
      final dashEvents = engine.step(
        dt: 0.04,
        player: pDash,
        chamber: chamber1,
        input: const DungeonPlayerInput(dashJustPressed: true),
      );
      expect(
        dashEvents.any((e) => e.kind == DungeonPhysicsEventKind.dashed),
        isTrue,
      );
      expect(pDash.isDashing, isTrue);
      expect(pDash.isInvulnerable, isTrue);
      expect(pDash.airDashAvailable, isFalse);
      expect(pDash.afterimages, isNotEmpty);

      final pogoEvt = engine.triggerPogoBounce(pDash, hasDoubleJumpCharm: true);
      expect(pogoEvt.kind, DungeonPhysicsEventKind.pogoBounced);
      expect(pDash.vy, lessThan(-350.0));
      expect(pDash.airDashAvailable, isTrue);
      expect(pDash.doubleJumpAvailable, isTrue);

      // 2f. Silk-Needle Grapple Hook zips toward Grapple Ring (`G` at col 11, row 3)
      final pGrapple = DungeonPlayerPhysicsState(
        x: 6 * kDungeonTileSize,
        y: 4 * kDungeonTileSize,
        facing: 1,
      );
      final grEvents = engine.step(
        dt: 1 / 60,
        player: pGrapple,
        chamber: chamber1,
        input: const DungeonPlayerInput(grappleJustPressed: true),
      );
      expect(
        grEvents.any((e) => e.kind == DungeonPhysicsEventKind.grappleStarted),
        isTrue,
      );
      expect(pGrapple.grappleActive, isTrue);
      expect(pGrapple.vx, greaterThan(200.0));

      // 2g. Crumble Block (`C` at col 8, row 9) collapses after 0.45s and regenerates
      final pCrumble = DungeonPlayerPhysicsState(
        x: 8 * kDungeonTileSize + 2,
        y: 9 * kDungeonTileSize - 14.0,
      );
      for (var i = 0; i < 36; i++) {
        engine.step(
          dt: 1 / 60,
          player: pCrumble,
          chamber: chamber1,
          input: const DungeonPlayerInput(),
        );
      }
      expect(chamber1.effectiveTileAt(8, 9), DungeonTileType.empty);

      // 2h. Spike Hazard Recovery (`^` at col 14, row 9) deducts 1 HP and restores safe ground
      final pSpike = DungeonPlayerPhysicsState(
        x: 2 * kDungeonTileSize,
        y: 9 * kDungeonTileSize - 14.0,
        resolveHp: 6,
      );
      engine.step(
        dt: 1 / 60,
        player: pSpike,
        chamber: chamber1,
        input: const DungeonPlayerInput(),
      );
      final safeX = pSpike.lastSafeGroundX;
      // Drop onto spike at col 14, row 9
      pSpike.x = 14 * kDungeonTileSize + 2;
      pSpike.y = 9 * kDungeonTileSize + 1;
      final spikeEvents = engine.step(
        dt: 1 / 60,
        player: pSpike,
        chamber: chamber1,
        input: const DungeonPlayerInput(),
      );
      expect(
        spikeEvents.any((e) => e.kind == DungeonPhysicsEventKind.hazardHit),
        isTrue,
      );
      expect(pSpike.resolveHp, 5);
      expect(pSpike.x, closeTo(safeX, 1.0));
      expect(pSpike.isInvulnerable, isTrue);
    },
  );

  test(
    'Dungeon Part 2/8: 3-Hit Combo, Pogo-Lanterns, 5 Constitutional Silk Skills, Golden Parry, Projectile Deflection, Breakables/Switches & 22 Procedural WAV SFX',
    () {
      // 1. Hit-Stop Manager: longest freeze wins & scales dt cleanly
      final hs = DungeonHitStopManager();
      hs.trigger(0.085);
      hs.trigger(0.040); // shorter freeze must NOT overwrite 85ms freeze
      expect(hs.remainingSec, closeTo(0.085, 0.001));
      final scaledDt = hs.applyToDt(0.016);
      expect(scaledDt, closeTo(0.016 * 0.05, 0.0002));
      expect(hs.isFrozen, isTrue);
      hs.applyToDt(0.10);
      expect(hs.isFrozen, isFalse);
      expect(hs.applyToDt(0.016), closeTo(0.016, 0.0001));

      // 2. Combat test chamber with crate ('X'), crystal ('*'), switch ('S'), gate ('D'), secret ('?'), lantern ('O')
      const combatRoomSpec = DungeonChamberSpec(
        id: 'test_combat_room',
        actNumber: 3,
        title: 'Combat Arena',
        subtitle: 'Part 2 Verification',
        defaultSpawnCol: 2,
        defaultSpawnRow: 8,
        asciiGrid: <String>[
          '########################',
          '#......................#',
          '#......................#',
          '#......................#',
          '#..........O...........#',
          '#......................#',
          '#......................#',
          '#......................#',
          '#....X..*..S..D..?.....#',
          '########################',
        ],
      );

      final chamber = DungeonChamberRuntime(combatRoomSpec);
      final physics = DungeonPhysicsEngine();
      final combat = DungeonCombatEngine();

      const fullProgress = DungeonProgressSave(
        bladeTier: DungeonBladeTier.kampilanEdge, // 15 base dmg
        equippedCharmIds: <String>[
          'quick_slash_bolo',
          'long_needle',
          'babaylan_bind',
          'iron_parry_crest',
          'scholars_silk',
        ],
        unlockedSkills: <DungeonSilkSkillId>{
          DungeonSilkSkillId.sanduguanThread,
          DungeonSilkSkillId.silkBind,
          DungeonSilkSkillId.scalesTempest,
          DungeonSilkSkillId.habeasAegis,
          DungeonSilkSkillId.sovereignSunburst,
        },
      );

      // 3. 3-Hit Combo against dummy target + Scholar's Silk generation
      final dummy = _MockCombatTarget(
        id: 'enemy_1',
        hitbox: Rect.fromLTWH(52, 114, 14, 14),
        hp: 200,
      );
      final player = DungeonPlayerPhysicsState(
        x: 32,
        y: 114,
        facing: 1,
        isGrounded: true,
        resolveHp: 3,
        maxResolveHp: 6,
        civicSilk: 20.0,
      );

      final hitAmounts = <int>[];
      for (var stepIdx = 0; stepIdx < 3; stepIdx++) {
        // Let cooldown finish between swings
        combat.slashCooldownTimer = 0.0;
        final evs = combat.step(
          dt: 1 / 60,
          player: player,
          chamber: chamber,
          input: const DungeonPlayerInput(slashJustPressed: true),
          progress: fullProgress,
          physicsEngine: physics,
          targets: <DungeonCombatTarget>[dummy],
        );
        final hitEv = evs.firstWhere((e) => e.kind == DungeonCombatEventKind.enemyHit);
        hitAmounts.add(hitEv.value);
        // Clear finished slash before next swing
        combat.activeSlashes.clear();
      }
      // Step 0 & 1 = 15 dmg; Step 2 finisher (+25%) = 19 dmg!
      expect(hitAmounts[0], 15);
      expect(hitAmounts[1], 15);
      expect(hitAmounts[2], 19);
      // 3 hits * 14 silk (Scholar's Silk) + 20 starting = 62 silk
      expect(player.civicSilk, closeTo(62.0, 0.5));

      // 4. Downward Pogo-Slash onto Pogo-Lantern ('O' at col 11, row 4 -> x:176..192, y:64..80)
      player.x = 11 * kDungeonTileSize + 2;
      player.y = 3 * kDungeonTileSize;
      player.isGrounded = false;
      player.airDashAvailable = false;
      combat.slashCooldownTimer = 0.0;
      final pogoEvents = combat.step(
        dt: 1 / 60,
        player: player,
        chamber: chamber,
        input: const DungeonPlayerInput(moveY: 1.0, slashJustPressed: true),
        progress: fullProgress,
        physicsEngine: physics,
      );
      expect(
        pogoEvents.any((e) => e.kind == DungeonCombatEventKind.pogoLanternStruck),
        isTrue,
      );
      expect(player.vy, lessThan(-350.0));
      expect(player.airDashAvailable, isTrue);

      // 5. Scales Tempest deflects incoming enemy projectile!
      combat.activeSlashes.clear();
      player.x = 120;
      player.y = 110;
      player.civicSilk = 100.0;
      final enemyBolt = DungeonProjectile(
        id: 'bolt_1',
        isPlayerOwned: false,
        x: 138,
        y: 117,
        vx: -120.0,
        vy: 0.0,
        damage: 1,
        color: Colors.red,
      );
      combat.projectiles.add(enemyBolt);
      final skillEvs = <DungeonCombatEvent>[];
      expect(
        combat.tryCastSilkSkill(
          skillId: DungeonSilkSkillId.scalesTempest,
          player: player,
          progress: fullProgress,
          events: skillEvs,
        ),
        isTrue,
      );
      final tempestStepEvs = combat.step(
        dt: 1 / 60,
        player: player,
        chamber: chamber,
        input: const DungeonPlayerInput(),
        progress: fullProgress,
        physicsEngine: physics,
      );
      expect(
        tempestStepEvs.any((e) => e.kind == DungeonCombatEventKind.projectileDeflected),
        isTrue,
      );
      expect(enemyBolt.isPlayerOwned, isTrue);
      expect(enemyBolt.vx, greaterThan(120.0));

      // 6. Habeas Aegis Golden Parry: 0 damage, 100ms freeze, +35 Silk refund, counter-blast!
      combat.activeSkills.clear();
      player.civicSilk = 40.0;
      player.resolveHp = 4;
      player.invulnTimer = 0.0;
      final parryTarget = _MockCombatTarget(
        id: 'enemy_parry',
        hitbox: Rect.fromLTWH(142, 108, 16, 16),
        hp: 100,
      );
      final castParryEvs = <DungeonCombatEvent>[];
      expect(
        combat.tryCastSilkSkill(
          skillId: DungeonSilkSkillId.habeasAegis,
          player: player,
          progress: fullProgress,
          events: castParryEvs,
        ),
        isTrue,
      );
      expect(combat.isParryActive, isTrue);
      final parryRes = combat.resolveIncomingPlayerHit(
        player: player,
        progress: fullProgress,
        damage: 2,
        sourceX: 150,
        sourceY: 114,
        targets: <DungeonCombatTarget>[parryTarget],
        events: castParryEvs,
      );
      expect(parryRes.parried, isTrue);
      expect(parryRes.damaged, isFalse);
      expect(player.resolveHp, 4); // 0 damage taken!
      expect(player.civicSilk, closeTo(55.0, 0.5)); // 40 - 20 + 35 = 55!
      expect(combat.hitStop.remainingSec, closeTo(0.100, 0.005));
      expect(parryTarget.hp, lessThan(100)); // counter-blasted!

      // 7. Silk Bind healing channel (Babaylan Fast-Bind = 0.46s -> +3 Resolve Masks!)
      player.resolveHp = 2;
      player.civicSilk = 50.0;
      final bindEvs = <DungeonCombatEvent>[];
      for (var i = 0; i < 35; i++) {
        bindEvs.addAll(
          combat.step(
            dt: 1 / 60,
            player: player,
            chamber: chamber,
            input: const DungeonPlayerInput(healHeld: true),
            progress: fullProgress,
            physicsEngine: physics,
          ),
        );
      }
      expect(
        bindEvs.any((e) => e.kind == DungeonCombatEventKind.bindCompleted),
        isTrue,
      );
      expect(player.resolveHp, 5); // 2 + 3 = 5!

      // 8. Sovereign Sunburst ultimate beam hits distant enemy across the arena
      player.x = 32;
      player.y = 110;
      player.facing = 1;
      player.civicSilk = 80.0;
      final farBoss = _MockCombatTarget(
        id: 'boss_far',
        hitbox: Rect.fromLTWH(200, 108, 22, 22),
        hp: 300,
      );
      final beamEvs = <DungeonCombatEvent>[];
      expect(
        combat.tryCastSilkSkill(
          skillId: DungeonSilkSkillId.sovereignSunburst,
          player: player,
          progress: fullProgress,
          events: beamEvs,
        ),
        isTrue,
      );
      combat.step(
        dt: 1 / 60,
        player: player,
        chamber: chamber,
        input: const DungeonPlayerInput(),
        progress: fullProgress,
        physicsEngine: physics,
        targets: <DungeonCombatTarget>[farBoss],
      );
      expect(farBoss.hp, lessThan(250)); // 15 * 4.2 = 63 dmg!

      // 9. Breakables: Crate ('X' col 5), Crystal ('*' col 8), Switch ('S' col 11 -> unlocks 'D' col 14), Secret ('?' col 17)
      // Break crate at col 5, row 8
      player.x = 4 * kDungeonTileSize;
      player.y = 8 * kDungeonTileSize;
      player.facing = 1;
      combat.slashCooldownTimer = 0.0;
      combat.activeSlashes.clear();
      combat.step(
        dt: 1 / 60,
        player: player,
        chamber: chamber,
        input: const DungeonPlayerInput(slashJustPressed: true),
        progress: fullProgress,
        physicsEngine: physics,
      );
      expect(chamber.effectiveTileAt(5, 8), DungeonTileType.empty);
      expect(chamber.lootDrops, isNotEmpty);

      // Hit switch at col 11, row 8 -> unlocks gate 'D' at col 14, row 8
      expect(chamber.isSolidAt(14, 8), isTrue);
      player.x = 10 * kDungeonTileSize;
      combat.slashCooldownTimer = 0.0;
      combat.activeSlashes.clear();
      combat.step(
        dt: 1 / 60,
        player: player,
        chamber: chamber,
        input: const DungeonPlayerInput(slashJustPressed: true),
        progress: fullProgress,
        physicsEngine: physics,
      );
      expect(chamber.roomGateUnlocked, isTrue);
      expect(chamber.isSolidAt(14, 8), isFalse);

      // Break secret wall '?' at col 17, row 8 (takes 2 hits)
      expect(chamber.isSolidAt(17, 8), isTrue);
      player.x = 16 * kDungeonTileSize;
      for (var h = 0; h < 2; h++) {
        combat.slashCooldownTimer = 0.0;
        combat.activeSlashes.clear();
        combat.step(
          dt: 1 / 60,
          player: player,
          chamber: chamber,
          input: const DungeonPlayerInput(slashJustPressed: true),
          progress: fullProgress,
          physicsEngine: physics,
        );
      }
      expect(chamber.isSolidAt(17, 8), isFalse);

      // 10. All 22 Procedural WAV SFX cues synthesize valid RIFF/WAVE PCM buffers
      expect(DungeonSfxCue.values.length, 22);
      for (final cue in DungeonSfxCue.values) {
        final wav = DungeonAudioService.synthesizeCueWav(cue);
        expect(wav.length, greaterThan(44));
        expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
        expect(String.fromCharCodes(wav.sublist(8, 12)), 'WAVE');
      }
    },
  );

  testWidgets(
    'Dungeon Part 3/8: Pixel-Perfect Camera Rig, 16-Neighbor Rule-Tile Masking, Viewport Culling & Full DungeonWorldPainter Render',
    (WidgetTester tester) async {
      // 1. Build a large 60x34 cavern chamber to test viewport culling & camera look-ahead
      final bigRows = List<String>.generate(34, (r) {
        if (r == 0 || r == 33) return List.filled(60, '#').join();
        if (r == 32) return '#${List.filled(58, '=').join()}#';
        return '#${List.filled(58, '.').join()}#';
      });
      final bigSpec = DungeonChamberSpec(
        id: 'test_big_cavern',
        actNumber: 3,
        title: 'Malolos Cavern Test',
        subtitle: 'Viewport Culling & Camera Rig',
        asciiGrid: bigRows,
        defaultSpawnCol: 5,
        defaultSpawnRow: 30,
        isDarkCavern: true,
      );
      final player = DungeonPlayerPhysicsState(
        x: 5 * kDungeonTileSize,
        y: 30 * kDungeonTileSize,
        facing: 1,
        isGrounded: true,
        resolveHp: 8,
        maxResolveHp: 8,
      );

      final camera = DungeonCameraRig();
      camera.snapTo(player, bigSpec);
      // Camera is clamped cleanly within [0, worldWidth - kDungeonRefWidth]
      expect(camera.x, greaterThanOrEqualTo(0.0));
      expect(camera.x, lessThanOrEqualTo(bigSpec.worldWidth - kDungeonRefWidth));
      expect(camera.y, greaterThanOrEqualTo(0.0));
      expect(camera.y, lessThanOrEqualTo(bigSpec.worldHeight - kDungeonRefHeight));

      // Viewport tile culling on a 60x34 chamber only visits ~23x14 tiles, never all 60x34!
      final bounds = camera.visibleTileBounds(bigSpec.cols, bigSpec.rows);
      expect(bounds.maxCol - bounds.minCol, lessThan(26));
      expect(bounds.maxRow - bounds.minRow, lessThan(18));

      // Directional look-ahead shifts smoothly when sprinting right
      final startCamX = camera.x;
      player.x = 320.0;
      player.vx = 180.0;
      player.facing = 1;
      for (var i = 0; i < 30; i++) {
        camera.update(dt: 1 / 60, player: player, spec: bigSpec);
      }
      expect(camera.x, greaterThan(startCamX + 80.0));
      expect(camera.lookAheadX, greaterThan(20.0));

      // Screenshake impulse adds intensity and decays exponentially toward 0
      camera.addShake(6.0);
      expect(camera.shakeIntensity, 6.0);
      for (var i = 0; i < 60; i++) {
        camera.update(dt: 1 / 60, player: player, spec: bigSpec);
      }
      expect(camera.shakeIntensity, lessThan(0.5));

      // 2. 16-Neighbor Rule-Tile Auto-Tiling Mask Verification
      // Row 0: ########
      // Row 1: #......#
      // Row 2: #..#...#  <- isolated stone at (3,2) => mask 0
      // Row 3: #......#
      // Row 4: #..MM?.#  <- (3,4) has E+S => mask 2|4 = 6; (4,4) has E+S+W => mask 2|4|8 = 14; (5,4) secretWall connects W+S => mask 4|8 = 12
      // Row 5: #..###.#  <- (4,5) surrounded N+E+S+W => mask 15
      // Row 6: ########
      const maskSpec = DungeonChamberSpec(
        id: 'test_rule_tiles',
        actNumber: 1,
        title: 'Rule-Tile Mask Grid',
        subtitle: '16-Neighbor Bitmask Check',
        asciiGrid: <String>[
          '########',
          '#......#',
          '#..#...#',
          '#......#',
          '#..MM?.#',
          '#..###.#',
          '########',
        ],
        defaultSpawnCol: 1,
        defaultSpawnRow: 5,
      );
      final maskChamber = DungeonChamberRuntime(maskSpec);
      expect(computeSolidNeighborMask(maskChamber, 3, 2), 0); // isolated
      expect(computeSolidNeighborMask(maskChamber, 3, 4), 2 | 4); // E + S
      expect(computeSolidNeighborMask(maskChamber, 4, 4), 2 | 4 | 8); // top-exposed floor
      expect(computeSolidNeighborMask(maskChamber, 5, 4), 4 | 8); // secret wall connects W + S
      expect(computeSolidNeighborMask(maskChamber, 4, 5), 15); // fully interior

      // 3. Full DungeonWorldPainter Widget Render Pass with ALL 19 Tile Types,
      //    Active Slashes, Silk Skills, Projectiles, Loot, Enemies, Bosses, Particles & Floating Numbers
      const showcaseSpec = DungeonChamberSpec(
        id: 'test_render_all_19',
        actNumber: 2,
        title: 'All-19 Tile Showcase Chamber',
        subtitle: 'Render Smoke & Craft Floor Verification',
        asciiGrid: <String>[
          '########################',
          '#..T...O...G....T......#',
          '#..===...C....H........#',
          '#.............H..B..L..#',
          '#..X..*..S..D.?..K..P..#',
          '#MMMMMMMM^^^^MMMMMMMMMM#',
          '########################',
        ],
        defaultSpawnCol: 2,
        defaultSpawnRow: 4,
        isDarkCavern: true,
      );
      final showcaseChamber = DungeonChamberRuntime(showcaseSpec);
      showcaseChamber.lootDrops.addAll(<DungeonLootDrop>[
        DungeonLootDrop(
          id: 'l1',
          kind: DungeonLootKind.archipelagoShard,
          amount: 5,
          x: 64,
          y: 68,
          vx: 0,
          vy: 0,
        ),
        DungeonLootDrop(
          id: 'l2',
          kind: DungeonLootKind.resolveOrb,
          amount: 1,
          x: 78,
          y: 68,
          vx: 0,
          vy: 0,
        ),
        DungeonLootDrop(
          id: 'l3',
          kind: DungeonLootKind.silkMote,
          amount: 10,
          x: 92,
          y: 68,
          vx: 0,
          vy: 0,
        ),
        DungeonLootDrop(
          id: 'l4',
          kind: DungeonLootKind.relicFragment,
          amount: 1,
          x: 106,
          y: 68,
          vx: 0,
          vy: 0,
        ),
      ]);

      final hero = DungeonPlayerPhysicsState(
        x: 3 * kDungeonTileSize,
        y: 4 * kDungeonTileSize,
        facing: 1,
        isGrounded: true,
        resolveHp: 8,
        maxResolveHp: 8,
      );
      hero.grappleActive = true;
      hero.grappleTargetX = 184;
      hero.grappleTargetY = 24;
      hero.afterimages.add(
        DashAfterimage(x: hero.x - 10, y: hero.y, facing: 1, alpha: 0.55),
      );

      const progress = DungeonProgressSave(
        bladeTier: DungeonBladeTier.kampilanEdge,
        equippedCharmIds: <String>['tarsier_lantern', 'babaylan_bind'],
        openedChestIds: <String>{},
      );
      final combat = DungeonCombatEngine();
      combat.isChannelingBind = true;
      combat.bindElapsedSec = 0.25;
      combat.parryWindowTimer = 0.12;
      combat.activeSlashes.add(
        ActiveSlashArc(
          id: 1,
          direction: DungeonSlashDirection.right,
          comboStep: 2,
          damage: 25,
          totalDurationSec: 0.16,
          reachPx: 32.0,
          thicknessPx: 22.0,
          arcColor: progress.bladeTier.slashArcColor,
        ),
      );
      combat.activeSkills.addAll(<ActiveSkillEffect>[
        ActiveSkillEffect(
          id: 2,
          skillId: DungeonSilkSkillId.scalesTempest,
          x: hero.centerX,
          y: hero.centerY,
          facing: 1,
          damage: 30,
          radiusOrLength: 42.0,
          heightPx: 42.0,
          color: SpriteCastPalette.endesga32[18],
          durationSec: 0.30,
        ),
        ActiveSkillEffect(
          id: 3,
          skillId: DungeonSilkSkillId.sovereignSunburst,
          x: hero.centerX,
          y: hero.centerY,
          facing: 1,
          damage: 60,
          radiusOrLength: 180.0,
          heightPx: 22.0,
          color: SpriteCastPalette.endesga32[11],
          durationSec: 0.34,
        ),
      ]);
      combat.projectiles.add(
        DungeonProjectile(
          id: 'proj_test',
          isPlayerOwned: false,
          x: 196,
          y: 64,
          vx: -90,
          vy: 0,
          damage: 1,
          color: SpriteCastPalette.endesga32[26],
        ),
      );
      combat.floatingNumbers.add(
        FloatingCombatNumber(
          text: 'PARRY!',
          x: hero.centerX,
          y: hero.y - 12,
          color: SpriteCastPalette.endesga32[11],
          isCritical: true,
        ),
      );

      final renderCamera = DungeonCameraRig()..snapTo(hero, showcaseSpec);
      final testEntities = <DungeonEntityRenderSpec>[
        const DungeonEntityRenderSpec(
          id: 'en_guard',
          archetypeId: 'guardia_halberdier',
          hitbox: Rect.fromLTWH(150, 62, 16, 18),
          facing: -1,
          hp: 30,
          maxHp: 50,
          primaryColor: Color(0xFF3A4466),
          accentColor: Color(0xFFFEAE34),
          isShieldedFront: true,
          isTelegraphing: true,
          aimTelegraphEnd: Offset(60, 68),
        ),
        const DungeonEntityRenderSpec(
          id: 'boss_act2',
          archetypeId: 'warden_castellan',
          hitbox: Rect.fromLTWH(230, 52, 26, 28),
          facing: -1,
          hp: 180,
          maxHp: 300,
          primaryColor: Color(0xFFA22633),
          accentColor: Color(0xFFFEE761),
          isBoss: true,
          isStaggered: true,
        ),
      ];
      final testParticles = <DungeonParticle>[
        DungeonParticle(
          x: 90,
          y: 66,
          vx: 14,
          vy: -22,
          size: 2.5,
          color: SpriteCastPalette.endesga32[11],
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: CustomPaint(
                size: const Size(640, 360),
                painter: DungeonWorldPainter(
                  chamber: showcaseChamber,
                  player: hero,
                  combat: combat,
                  progress: progress,
                  camera: renderCamera,
                  worldTimeSec: 1.75,
                  entities: testEntities,
                  particles: testParticles,
                  highlightedGrappleAnchor: const Offset(184, 24),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);

      // 4. Custom School Lobby Avatar Sprite Rendering in Dungeon (with Dungeon-Only Gear)
      // Verify frame selection across idle-right, walk-left, airborne, and ladder climb
      hero.isOnLadder = false;
      hero.isGrounded = true;
      hero.facing = 1;
      hero.vx = 0.0;
      expect(computeDungeonHeroAvatarFrameIndex(hero, 0.0), inInclusiveRange(0, 5));

      hero.facing = -1;
      hero.vx = -120.0;
      hero.runAnimTime = 2.0;
      expect(computeDungeonHeroAvatarFrameIndex(hero, 0.5), inInclusiveRange(36, 41));

      hero.isOnLadder = true;
      hero.vy = -50.0;
      expect(computeDungeonHeroAvatarFrameIndex(hero, 1.0), inInclusiveRange(30, 35));
      hero.isOnLadder = false;
      hero.facing = 1;

      // Render a real 48-frame (1536x64) custom avatar sprite strip through DungeonWorldPainter
      final recorder = ui.PictureRecorder();
      final recCanvas = Canvas(recorder);
      recCanvas.drawRect(
        const Rect.fromLTWH(0, 0, kCharFrameWidth * 48, kCharFrameHeight),
        Paint()..color = const Color(0xFF4280DD),
      );
      final picture = recorder.endRecording();
      final customSheet = await picture.toImage(
        (kCharFrameWidth * 48).toInt(),
        kCharFrameHeight.toInt(),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: CustomPaint(
                size: const Size(640, 360),
                painter: DungeonWorldPainter(
                  chamber: showcaseChamber,
                  player: hero,
                  combat: combat,
                  progress: progress,
                  camera: renderCamera,
                  worldTimeSec: 2.0,
                  entities: testEntities,
                  particles: testParticles,
                  highlightedGrappleAnchor: const Offset(184, 24),
                  playerAvatarSheet: customSheet,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      customSheet.dispose();
    },
  );

  test(
    'Dungeon Part 4/8: 14 Enemy Archetypes, Shield/Laser AI, Rival Mateo & 7 Multi-Phase Era Bosses with Staggered Constitutional Counter-Breaks',
    () {
      // 1. Catalog Integrity: 16 regular archetypes (incl. Spanish Conquistador & Japanese Katana Warrior) + Rival Mateo (17 total) & 7 Multi-Phase Era Bosses (Acts 1..7)
      expect(kDungeonEnemyArchetypes.length, 27);
      expect(kDungeonBossArchetypes.length, 7);
      final bossActs = kDungeonBossArchetypes.values.map((b) => b.actNumber).toSet();
      expect(bossActs, equals(<int>{1, 2, 3, 4, 5, 6, 7}));
      for (final boss in kDungeonBossArchetypes.values) {
        expect(boss.isBoss, isTrue);
        expect(boss.phase1Attacks, isNotEmpty);
        expect(boss.phase2Attacks, isNotEmpty);
        expect(boss.counterBreak, isNotNull);
        expect(boss.counterBreak!.options.length, 2);
        expect(boss.counterBreak!.loreEntryId, isNotEmpty);
      }
      expect(kDungeonBossArchetypes['boss_sovereign_guardian']!.hasThreePhases, isTrue);
      expect(kDungeonBossArchetypes['boss_iron_censor']!.hasThreePhases, isTrue);

      // 2. Arena Setup for Enemy AI & Shield/Laser Verification
      const arenaSpec = DungeonChamberSpec(
        id: 'test_part4_arena',
        actNumber: 2,
        title: 'Intramuros Bastion Arena',
        subtitle: 'Part 4 Enemy AI Test',
        asciiGrid: <String>[
          '########################',
          '#......................#',
          '#......................#',
          '#......................#',
          '#......................#',
          '#......................#',
          '#......................#',
          '#......................#',
          '#......................#',
          '########################',
        ],
        defaultSpawnCol: 2,
        defaultSpawnRow: 8,
        enemySpawns: <DungeonEnemySpawnSpec>[
          DungeonEnemySpawnSpec(
            spawnId: 'sp_lancer',
            archetypeId: 'guardia_lancer',
            col: 8,
            row: 8,
          ),
          DungeonEnemySpawnSpec(
            spawnId: 'sp_musketeer',
            archetypeId: 'intramuros_musketeer',
            col: 15,
            row: 8,
          ),
        ],
      );
      final chamber = DungeonChamberRuntime(arenaSpec);
      final combat = DungeonCombatEngine();
      final manager = DungeonEnemyManager();
      manager.spawnForChamber(arenaSpec, bossAlreadyDefeated: false);
      expect(manager.enemies.length, 2);
      expect(manager.buildRenderSpecs().length, 2);

      // 3. Shielded Lancer blocks frontal normal hit, takes full damage from behind, above (pogo), or Silk Skill
      final lancer = manager.enemies.firstWhere((e) => e.id == 'sp_lancer');
      lancer.facing = -1; // facing left toward player
      final blocked = lancer.receiveDamage(
        amount: 20,
        knockbackVx: 80,
        knockbackVy: -40,
        isSkillOrCrit: false,
        attackerCenterX: lancer.hitbox.center.dx - 24.0,
        attackerCenterY: lancer.hitbox.center.dy,
      );
      expect(blocked, 0);

      // Pogo strike from above bypasses front shield!
      final pogoHit = lancer.receiveDamage(
        amount: 20,
        knockbackVx: 0,
        knockbackVy: 0,
        isSkillOrCrit: false,
        attackerCenterX: lancer.hitbox.center.dx - 6.0,
        attackerCenterY: lancer.hitbox.top - 10.0,
      );
      expect(pogoHit, 20);

      // Dash-behind hit from the right bypasses front shield!
      final backstab = lancer.receiveDamage(
        amount: 15,
        knockbackVx: -60,
        knockbackVy: 0,
        isSkillOrCrit: false,
        attackerCenterX: lancer.hitbox.center.dx + 22.0,
        attackerCenterY: lancer.hitbox.center.dy,
      );
      expect(backstab, 15);

      // 4. Intramuros Musketeer projects aim telegraph laser during wind-up, then fires deflectable bolt
      final musketeer = manager.enemies.firstWhere((e) => e.id == 'sp_musketeer');
      musketeer.attackCooldown = 0.0;
      final player = DungeonPlayerPhysicsState(
        x: 11 * kDungeonTileSize,
        y: 8 * kDungeonTileSize,
        facing: 1,
        isGrounded: true,
        resolveHp: 6,
        maxResolveHp: 8,
        civicSilk: 30.0,
      );
      const progress = DungeonProgressSave();

      var sawAimLaser = false;
      for (var f = 0; f < 65; f++) {
        manager.step(
          dt: 1 / 60,
          player: player,
          chamber: chamber,
          combat: combat,
          progress: progress,
        );
        if (musketeer.aimTelegraphEnd != null) {
          sawAimLaser = true;
        }
      }
      expect(sawAimLaser, isTrue);
      expect(combat.projectiles, isNotEmpty);
      expect(combat.projectiles.first.isPlayerOwned, isFalse);
      expect(combat.projectiles.first.deflectable, isTrue);

      // 5. Rival Mateo Encounter spawns & scales HP properly in Act 5
      const rivalSpec = DungeonChamberSpec(
        id: 'test_rival_chamber',
        actNumber: 5,
        title: 'Corregidor Crossing',
        subtitle: 'Rival Mateo Duel',
        asciiGrid: <String>[
          '####################',
          '#..................#',
          '#..................#',
          '#..................#',
          '#..................#',
          '####################',
        ],
        defaultSpawnCol: 2,
        defaultSpawnRow: 4,
        enemySpawns: <DungeonEnemySpawnSpec>[
          DungeonEnemySpawnSpec(
            spawnId: 'mateo_act5',
            archetypeId: 'rival_mateo',
            col: 14,
            row: 4,
          ),
        ],
      );
      final rivalMgr = DungeonEnemyManager()
        ..spawnForChamber(rivalSpec, bossAlreadyDefeated: false);
      expect(rivalMgr.activeBoss, isNotNull);
      expect(rivalMgr.activeBoss!.archetype.isRival, isTrue);
      expect(
        rivalMgr.activeBoss!.maxHp,
        greaterThan(kDungeonEnemyArchetypes['rival_mateo']!.maxHp),
      );

      // 6. Act VII 3-Phase Sovereign Guardian Finale: Phase 1 -> 2 -> 3, Stagger, Counter-Break & Defeat Loot
      const finaleSpec = DungeonChamberSpec(
        id: 'test_act7_altar',
        actNumber: 7,
        title: 'Altar of the 1987 Charter',
        subtitle: '3-Phase Sovereign Finale',
        asciiGrid: <String>[
          '########################',
          '#......................#',
          '#......................#',
          '#......................#',
          '#......................#',
          '#......................#',
          '#......................#',
          '########################',
        ],
        defaultSpawnCol: 3,
        defaultSpawnRow: 6,
        bossId: 'boss_sovereign_guardian',
        bossSpawnCol: 17,
        bossSpawnRow: 6,
        isBossArena: true,
      );
      final finaleChamber = DungeonChamberRuntime(finaleSpec);
      final finaleCombat = DungeonCombatEngine();
      final bossMgr = DungeonEnemyManager()
        ..spawnForChamber(finaleSpec, bossAlreadyDefeated: false);

      final guardian = bossMgr.activeBoss!;
      expect(guardian.phase, 1);

      // Drop HP below 62% -> triggers Phase 2!
      guardian.hp = (guardian.maxHp * 0.58).round();
      final phase2Evs = bossMgr.step(
        dt: 1 / 60,
        player: player,
        chamber: finaleChamber,
        combat: finaleCombat,
        progress: progress,
      );
      expect(guardian.phase, 2);
      expect(
        phase2Evs.any((e) => e.kind == DungeonEnemyEventKind.bossPhaseChanged),
        isTrue,
      );
      // Finish phaseShift roar timer
      for (var i = 0; i < 50; i++) {
        bossMgr.step(
          dt: 1 / 60,
          player: player,
          chamber: finaleChamber,
          combat: finaleCombat,
          progress: progress,
        );
      }

      // Fill posture via Parry shock -> triggers Boss Stagger & Constitutional Counter-Break Prompt!
      guardian.applyParryPostureShock(guardian.archetype.staggerThreshold);
      final staggerEvs = bossMgr.step(
        dt: 1 / 60,
        player: player,
        chamber: finaleChamber,
        combat: finaleCombat,
        progress: progress,
      );
      expect(guardian.isStaggered, isTrue);
      expect(
        staggerEvs.any((e) => e.kind == DungeonEnemyEventKind.bossStaggered),
        isTrue,
      );
      final prompt = bossMgr.activeCounterBreakPrompt;
      expect(prompt, isNotNull);
      expect(prompt!.loreEntryId, 'lore_act7_sovereignty_1987');

      // Tap the correct Constitutional Counter-Break option!
      player.resolveHp = 4;
      player.civicSilk = 10.0;
      final hpBeforeCounter = guardian.hp;
      final cbEvent = bossMgr.resolveCounterBreak(
        chosenOptionIndex: prompt.correctIndex,
        player: player,
        combat: finaleCombat,
        progress: progress,
      );
      expect(cbEvent, isNotNull);
      expect(cbEvent!.kind, DungeonEnemyEventKind.counterBreakSucceeded);
      expect(guardian.hp, lessThan(hpBeforeCounter - 100));
      expect(player.resolveHp, 6); // +2 Resolve Masks restored!
      expect(player.civicSilk, player.maxCivicSilk); // Silk fully refilled!
      expect(finaleCombat.hitStop.remainingSec, closeTo(0.110, 0.005));

      // Drop HP below 32% -> triggers Phase 3!
      guardian.hp = (guardian.maxHp * 0.25).round();
      final phase3Evs = bossMgr.step(
        dt: 1 / 60,
        player: player,
        chamber: finaleChamber,
        combat: finaleCombat,
        progress: progress,
      );
      expect(guardian.phase, 3);
      expect(
        phase3Evs.any((e) => e.kind == DungeonEnemyEventKind.bossPhaseChanged),
        isTrue,
      );

      // Defeat Guardian -> emits bossDefeated + drops Archipelago Shards, Silk Mote & Resolve Orb!
      guardian.hp = 0;
      final defeatEvs = bossMgr.step(
        dt: 1 / 60,
        player: player,
        chamber: finaleChamber,
        combat: finaleCombat,
        progress: progress,
      );
      expect(
        defeatEvs.any((e) => e.kind == DungeonEnemyEventKind.bossDefeated),
        isTrue,
      );
      expect(bossMgr.activeBoss, isNull);
      expect(finaleChamber.lootDrops.length, greaterThanOrEqualTo(10));
    },
  );

  test(
    'Dungeon Part 5/8: 7 Interconnected Metroidvania Acts (35 Hand-Crafted Chambers), Structural Integrity, BFS World Reachability, Secret Walls, Benches & Lore/Chest Catalogs',
    () {
      // 1. World Scale: 7 Historical Acts x 5 chambers = 35 hand-crafted chambers!
      expect(kDungeonActWorlds.length, 7);
      expect(kDungeonChambersById.length, 35);
      expect(kDungeonChestRewards.length, 21);
      expect(kDungeonLoreTablets.length, 14);

      // 2. Zero structural errors across ALL 35 chambers (rows, spawns, portals, enemies, bosses, chests, lore)
      final mapErrors = validateAllDungeonMaps();
      expect(mapErrors, isEmpty, reason: mapErrors.join('\n'));

      // 3. Full Metroidvania World Graph BFS Reachability: every single one of the 35 chambers
      //    is reachable by traversing connected portals from Act I's starting shore!
      final visited = <String>{'act1_c1_shore'};
      final queue = <String>['act1_c1_shore'];
      while (queue.isNotEmpty) {
        final curId = queue.removeAt(0);
        final spec = lookupDungeonChamber(curId);
        for (final exit in spec.exits) {
          if (visited.add(exit.targetRoomId)) {
            queue.add(exit.targetRoomId);
          }
        }
      }
      expect(visited.length, 35);
      expect(visited.contains('act7_c5_boss_sovereign'), isTrue);

      // 4. Every Act contains a Bench Sanctuary ('B'), Secret Wall ('?'), Switch ('S') + Locked Gate ('D'),
      //    Pogo-Lantern ('O'), Grapple Ring ('G'), Treasure Chest ('K'), Lore Tablet ('L'), and Era Boss!
      for (final act in kDungeonActWorlds) {
        final actRooms = chambersForAct(act.actNumber);
        expect(actRooms.length, 5);
        final joined = actRooms.expand((r) => r.asciiGrid).join();
        expect(joined.contains('B'), isTrue, reason: 'Act ${act.actNumber} missing Bench');
        expect(joined.contains('?'), isTrue, reason: 'Act ${act.actNumber} missing Secret Wall');
        expect(joined.contains('S'), isTrue, reason: 'Act ${act.actNumber} missing Switch');
        expect(joined.contains('D'), isTrue, reason: 'Act ${act.actNumber} missing Locked Gate');
        expect(joined.contains('O'), isTrue, reason: 'Act ${act.actNumber} missing Pogo-Lantern');
        expect(joined.contains('G'), isTrue, reason: 'Act ${act.actNumber} missing Grapple Ring');
        expect(joined.contains('K'), isTrue, reason: 'Act ${act.actNumber} missing Chest');
        expect(joined.contains('L'), isTrue, reason: 'Act ${act.actNumber} missing Lore Tablet');
        expect(actRooms.any((r) => r.isBossArena && r.bossId == act.bossId), isTrue);
      }

      // 5. Every chest reward's unlockCharmId resolves cleanly in kDungeonCharmCatalog
      final validCharmIds = kDungeonCharmCatalog.map((c) => c.id).toSet();
      for (final chest in kDungeonChestRewards.values) {
        if (chest.unlockCharmId != null) {
          expect(
            validCharmIds.contains(chest.unlockCharmId),
            isTrue,
            reason: 'Chest ${chest.id} references unknown charm "${chest.unlockCharmId}"',
          );
        }
      }
    },
  );

  testWidgets(
    'Dungeon Part 6/8: Terraria Bench Forge, 10-Charm Notch Budget, Saligang Tala Mastery Trials, Diegetic HUD, Counter-Break Overlay & Cartographer Fog-of-War Map',
    (WidgetTester tester) async {
      // 1. Verify 14 SHS-aligned Bench Mastery Trials span all 7 Acts (2 per Act)
      expect(kDungeonMasteryTrials.length, 14);
      final trialActs = kDungeonMasteryTrials.map((q) => q.actNumber).toSet();
      expect(trialActs, equals(<int>{1, 2, 3, 4, 5, 6, 7}));

      // 2. Pure DungeonBenchLogic: Blade Forge, Charm Crafting, Strict Notch Budget, Elixir & Notch Expansion
      var save = const DungeonProgressSave(
        archipelagoShards: 600,
        bladeTier: DungeonBladeTier.bambooSpear,
        maxCharmNotches: 4,
        unlockedCharmIds: <String>{'tarsier_lantern'},
        equippedCharmIds: <String>['tarsier_lantern'], // uses 1/4 notches
        discoveredChamberIds: <String>{
          'act1_c1_shore',
          'act1_c2_grotto',
          'act1_c3_sanctuary',
          'act2_c3_sanctuary',
        },
        elixirCount: 1,
      );

      // Forge Blade Tier 0 -> 1 -> 2 -> 3
      final f1 = DungeonBenchLogic.upgradeBladeTier(save);
      expect(f1.success, isTrue);
      expect(f1.progress.bladeTier, DungeonBladeTier.kampilanEdge);
      expect(f1.xpAwarded, 40);
      save = f1.progress;

      save = DungeonBenchLogic.upgradeBladeTier(save).progress;
      expect(save.bladeTier, DungeonBladeTier.malolosSteel);
      save = DungeonBenchLogic.upgradeBladeTier(save).progress;
      expect(save.bladeTier, DungeonBladeTier.sovereignGold);
      // Maxed blade refuses further upgrade cleanly
      expect(DungeonBenchLogic.upgradeBladeTier(save).success, isFalse);

      // Craft Quick-Slash Bolo (2 notches) & Sovereign Heart (3 notches)
      save = DungeonBenchLogic.craftCharm(save, 'quick_slash_bolo').progress;
      save = DungeonBenchLogic.craftCharm(save, 'sovereign_heart').progress;
      expect(save.unlockedCharmIds.contains('quick_slash_bolo'), isTrue);
      expect(save.unlockedCharmIds.contains('sovereign_heart'), isTrue);

      // Equip Quick-Slash Bolo (1 + 2 = 3/4 notches -> succeeds!)
      final eq1 = DungeonBenchLogic.toggleEquipCharm(save, 'quick_slash_bolo');
      expect(eq1.success, isTrue);
      save = eq1.progress;
      expect(save.usedCharmNotches, 3);

      // Attempt equipping Sovereign Heart (3 + 3 = 6 > 4 notches -> cleanly rejected!)
      final eqOver = DungeonBenchLogic.toggleEquipCharm(save, 'sovereign_heart');
      expect(eqOver.success, isFalse);

      // Forge +2 permanent Charm Notches (4 -> 6) so Sovereign Heart now fits!
      save = save.copyWith(archipelagoShards: 300);
      save = DungeonBenchLogic.expandCharmNotch(save).progress;
      save = DungeonBenchLogic.expandCharmNotch(save).progress;
      expect(save.maxCharmNotches, 6);
      final eq2 = DungeonBenchLogic.toggleEquipCharm(save, 'sovereign_heart');
      expect(eq2.success, isTrue);
      save = eq2.progress;
      expect(save.usedCharmNotches, 6);
      expect(save.effectiveMaxResolveMasks, 8); // 6 base + 2 Sovereign Heart!

      // Brew Resolve Elixirs up to max (5)
      for (var i = 0; i < 4; i++) {
        final brew = DungeonBenchLogic.craftResolveElixir(save);
        expect(brew.success, isTrue);
        save = brew.progress;
      }
      expect(save.elixirCount, DungeonBenchLogic.kMaxElixirs);
      expect(DungeonBenchLogic.craftResolveElixir(save).success, isFalse);

      // Complete 2 Saligang Tala Mastery Trials -> +1 Max Resolve Mask & +15 Max Civic Silk!
      final trialRes1 = DungeonBenchLogic.applyMasteryTrialAnswer(
        progress: save,
        question: kDungeonMasteryTrials[0],
        selectedIndex: kDungeonMasteryTrials[0].correctIndex,
      );
      expect(trialRes1.success, isTrue);
      expect(trialRes1.xpAwarded, 50);
      expect(trialRes1.progress.bonusMaxResolveMasks, 1);
      save = trialRes1.progress;

      final trialRes2 = DungeonBenchLogic.applyMasteryTrialAnswer(
        progress: save,
        question: kDungeonMasteryTrials[1],
        selectedIndex: kDungeonMasteryTrials[1].correctIndex,
      );
      expect(trialRes2.success, isTrue);
      expect(trialRes2.progress.bonusMaxSilk, 15);
      save = trialRes2.progress;

      // 3. Widget Smoke Test: Diegetic HUD + Active Multi-Phase Boss Bar + Counter-Break Overlay
      final hudHero = DungeonPlayerPhysicsState(
        x: 64,
        y: 120,
        resolveHp: 5,
        maxResolveHp: save.effectiveMaxResolveMasks,
        civicSilk: 75,
        maxCivicSilk: save.effectiveMaxSilk,
      );
      final bossInst = DungeonEnemyInstance(
        id: 'hud_boss',
        archetype: kDungeonBossArchetypes['boss_sovereign_guardian']!,
        x: 220,
        y: 110,
        patrolHalfWidthPx: 64,
      )
        ..phase = 2
        ..aiState = DungeonEnemyAiState.staggered;

      int? chosenCounter;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                DungeonDiegeticHud(
                  player: hudHero,
                  progress: save,
                  chamber: lookupDungeonChamber('act7_c5_boss_sovereign'),
                  activeBoss: bossInst,
                  onOpenMap: () {},
                  onTogglePause: () {},
                  onUseElixir: () {},
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: DungeonCounterBreakOverlay(
                    prompt: bossInst.archetype.counterBreak!,
                    onChooseOption: (i) => chosenCounter = i,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.textContaining('THE SOVEREIGN GUARDIAN — PHASE 2'), findsOneWidget);
      expect(find.textContaining('ARTICLE II, SECTION 1'), findsOneWidget);
      await tester.tap(find.text(bossInst.archetype.counterBreak!.options.first));
      expect(chosenCounter, 0);
      expect(tester.takeException(), isNull);

      // 4. Widget Smoke Test: Full 4-Tab Bahay-Pulungan Bench Sanctuary & Cartographer Fog-of-War Map
      String? warpedBenchId;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DungeonBenchSanctuaryModal(
              initialProgress: save,
              currentChamberId: 'act1_c3_sanctuary',
              currentActNumber: 1,
              onProgressChanged: (_) {},
              onFastTravelToBench: (id) => warpedBenchId = id,
              onClose: () {},
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('BAHAY-PULUNGAN SANCTUARY BENCH'), findsOneWidget);
      expect(find.text('Quick-Slash Bolo'), findsOneWidget);

      // Switch to Forge Tab
      await tester.tap(find.text('FORGE'));
      await tester.pump();
      expect(find.text('TERRARIA BLADE FORGE'), findsOneWidget);

      // Switch to Saligang Tala Tab
      await tester.tap(find.text('SALIGANG TALA'));
      await tester.pump();
      expect(find.textContaining('SALIGANG TALA ARCHIVE'), findsOneWidget);

      // Switch to World Map Tab & tap Fast-Travel to Act 2 Bench!
      await tester.tap(find.text('WORLD MAP'));
      await tester.pump();
      expect(find.textContaining('EXPLORED: 4 / 35 CHAMBERS'), findsOneWidget);
      await tester.tap(find.text('WARP: ACT 2 BENCH'));
      expect(warpedBenchId, 'act2_c3_sanctuary');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Dungeon Part 7/8: Cloud Save Merge with DungeonProgressSave, Dungeon XP Sync & Full SovereignDungeonScreen Playable Shell + Mobile Touch Controls',
    (WidgetTester tester) async {
      // 1. Verify SovereignCampaignSave + DungeonProgressSave cloud merge via LobbyDataService.mergeCloudPayload
      const localCampaign = SovereignCampaignSave(
        currentActNumber: 2,
        dungeonProgress: DungeonProgressSave(
          archipelagoShards: 120,
          bladeTier: DungeonBladeTier.kampilanEdge,
          unlockedCharmIds: <String>{'tarsier_lantern', 'magnet_shard'},
          discoveredChamberIds: <String>{'act1_c1_shore', 'act1_c3_sanctuary'},
          defeatedBossIds: <String>{'boss_datu_makisig'},
        ),
      );
      const cloudCampaign = SovereignCampaignSave(
        currentActNumber: 4,
        dungeonProgress: DungeonProgressSave(
          archipelagoShards: 90,
          bladeTier: DungeonBladeTier.malolosSteel,
          unlockedCharmIds: <String>{'tarsier_lantern', 'quick_slash_bolo'},
          discoveredChamberIds: <String>{'act1_c1_shore', 'act4_c1_viaduct'},
          defeatedBossIds: <String>{'boss_valdes'},
        ),
      );

      final merged = LobbyDataService.mergeCloudPayload(
        localProgress: const StudentLobbyProgress(),
        localCampaign: localCampaign,
        cloudPayload: <String, dynamic>{
          ...const StudentLobbyProgress(xp: 200).toJson(),
          'sovereignCampaign': cloudCampaign.toJson(),
        },
      );
      expect(merged.campaign, isNotNull);
      final dp = merged.campaign!.dungeonProgress;
      expect(dp.archipelagoShards, 120);
      expect(dp.bladeTier, DungeonBladeTier.malolosSteel);
      expect(dp.unlockedCharmIds, containsAll(<String>['magnet_shard', 'quick_slash_bolo']));
      expect(dp.discoveredChamberIds, containsAll(<String>['act1_c3_sanctuary', 'act4_c1_viaduct']));
      expect(dp.defeatedBossIds, containsAll(<String>['boss_datu_makisig', 'boss_valdes']));

      // 2. Verify LobbyDataService.awardDungeonXp adds Portal XP cleanly (capped at 60 XP/day anti-farm!)
      await LobbyDataService.instance.init('2024-00777');
      final xpBefore = LobbyDataService.instance.progress.xp;
      final granted = await LobbyDataService.instance.awardDungeonXp(75);
      expect(granted, LobbyDataService.kDailyDungeonXpCap);
      expect(
        LobbyDataService.instance.progress.xp,
        xpBefore + LobbyDataService.kDailyDungeonXpCap,
      );

      // 3. Full SovereignDungeonScreen Widget Pump: Title -> Live 60 FPS Dungeon -> Touch Controls -> World Map
      const customLook = LobbyAvatarLook(
        isPreset: false,
        body: '3',
        eyes: '2',
        outfit: '10-2',
        hair: '17-4',
      );
      await tester.pumpWidget(
        const MaterialApp(
          home: SovereignDungeonScreen(
            session: UserSession(
              id: '2024-00777',
              name: 'Juan Dela Cruz',
              isFaculty: false,
              subjects: <SubjectItem>[],
            ),
            playerNickname: 'AlonScholar',
            playerLook: customLook,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('CHRONICLES OF THE SOVEREIGN'), findsOneWidget);
      expect(find.textContaining('AlonScholar'), findsOneWidget);
      expect(find.text('CONTINUE AT SANCTUARY BENCH'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Tap Continue -> Story Prologue Cutscene opens cleanly on fresh save; tapping SKIP enters Live Dungeon!
      await tester.tap(find.text('CONTINUE AT SANCTUARY BENCH'));
      await tester.pump(const Duration(milliseconds: 50));
      if (find.textContaining('SKIP').evaluate().isNotEmpty) {
        await tester.tap(find.textContaining('SKIP'));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('SLASH'), findsOneWidget);
      expect(find.text('JUMP'), findsOneWidget);
      expect(find.text('DASH'), findsOneWidget);
      expect(find.text('SKILL'), findsOneWidget);
      expect(find.text('HOOK'), findsOneWidget);
      expect(find.text('BIND'), findsOneWidget);
      expect(find.text('Moonlit Barangay Landing'), findsOneWidget);

      // Simulate pressing SLASH & JUMP touch buttons across multiple frames
      await tester.tap(find.text('SLASH'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('JUMP'));
      await tester.pump(const Duration(milliseconds: 50));

      // Open Cartographer World Map via HUD icon & close cleanly
      await tester.tap(find.byIcon(Icons.map_rounded));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.textContaining('EXPLORED:'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('SLASH'), findsOneWidget);
      expect(find.byType(DungeonVirtualJoystickWheel), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Overhaul Phase A: Secret Wall Cascade, Resolve/Silk Orb Pickups, Parabolic Mortar Gravity, One-Way Bridge Perches, Rival Mateo Independence & 360° Virtual Analog Joystick Wheel',
    (WidgetTester tester) async {
      // 1. Secret Wall Cascade Shatter: breaking 1 '?' tile shatters all contiguous '?' tiles in the wall seam!
      const secretSpec = DungeonChamberSpec(
        id: 'test_secret_cascade',
        actNumber: 1,
        title: 'Cascade Wall Test',
        subtitle: 'Phase A Bug #1',
        asciiGrid: <String>[
          '############',
          '#.....?....#',
          '#.....?....#',
          '#.....?....#',
          '#.....?..K.#',
          '############',
        ],
        defaultSpawnCol: 2,
        defaultSpawnRow: 4,
      );
      final secretChamber = DungeonChamberRuntime(secretSpec);
      final physics = DungeonPhysicsEngine();
      final combat = DungeonCombatEngine();
      const progress = DungeonProgressSave();
      final player = DungeonPlayerPhysicsState(
        x: 5 * kDungeonTileSize - 2,
        y: 4 * kDungeonTileSize - 15,
        facing: 1,
        isGrounded: true,
        resolveHp: 3,
        maxResolveHp: 6,
        civicSilk: 20.0,
        maxCivicSilk: 100.0,
      );

      // Strike '?' at (6, 4) twice -> ALL 4 vertical '?' tiles (rows 1..4) cascade-crumble open!
      final secretEvs = <DungeonCombatEvent>[];
      for (var h = 0; h < 2; h++) {
        combat.slashCooldownTimer = 0.0;
        combat.activeSlashes.clear();
        secretEvs.addAll(
          combat.step(
            dt: 1 / 60,
            player: player,
            chamber: secretChamber,
            input: const DungeonPlayerInput(slashJustPressed: true),
            progress: progress,
            physicsEngine: physics,
          ),
        );
      }
      for (var r = 1; r <= 4; r++) {
        expect(secretChamber.isSolidAt(6, r), isFalse, reason: 'Row $r secret tile did not cascade');
      }
      final brokenKeys = secretEvs
          .where((e) => e.kind == DungeonCombatEventKind.secretWallBroken)
          .map((e) => e.tileKey)
          .whereType<String>()
          .toSet();
      expect(brokenKeys.length, 4);
      expect(brokenKeys.first.startsWith('test_secret_cascade:6_'), isTrue);

      // 2. Resolve Orbs & Silk Motes restore Resolve HP & Civic Silk directly on pickup!
      secretChamber.lootDrops.addAll(<DungeonLootDrop>[
        DungeonLootDrop(
          id: 'orb_hp',
          kind: DungeonLootKind.resolveOrb,
          amount: 2,
          x: player.centerX,
          y: player.centerY,
          vx: 0,
          vy: 0,
          ageSec: 0.25,
        ),
        DungeonLootDrop(
          id: 'orb_silk',
          kind: DungeonLootKind.silkMote,
          amount: 25,
          x: player.centerX,
          y: player.centerY,
          vx: 0,
          vy: 0,
          ageSec: 0.25,
        ),
      ]);
      physics.step(
        dt: 1 / 60,
        player: player,
        chamber: secretChamber,
        input: const DungeonPlayerInput(),
      );
      expect(player.resolveHp, 5); // 3 + 2 = 5!
      expect(player.civicSilk, closeTo(45.0, 0.5)); // 20 + 25 = 45!

      // 3. Parabolic Mortar Gravity & One-Way Bridge Perch (`=`)
      const perchSpec = DungeonChamberSpec(
        id: 'test_perch_mortar',
        actNumber: 5,
        title: 'Mortar Perch Test',
        subtitle: 'Phase A Bugs #3 & #5',
        asciiGrid: <String>[
          '########################',
          '#......................#',
          '#......................#',
          '#......................#',
          '#......................#',
          '#.............====.....#',
          '#......................#',
          '#......................#',
          '#......................#',
          '########################',
        ],
        defaultSpawnCol: 2,
        defaultSpawnRow: 8,
        enemySpawns: <DungeonEnemySpawnSpec>[
          DungeonEnemySpawnSpec(
            spawnId: 'mortar_perch',
            archetypeId: 'bunker_mortar',
            col: 15,
            row: 4, // directly above '=' one-way bridge at row 5!
            patrolRadiusTiles: 0,
          ),
        ],
      );
      final perchChamber = DungeonChamberRuntime(perchSpec);
      final mortarCombat = DungeonCombatEngine();
      final enemyMgr = DungeonEnemyManager()
        ..spawnForChamber(perchSpec, bossAlreadyDefeated: false);
      final mortar = enemyMgr.enemies.single;
      mortar.attackCooldown = 0.0;
      final heroBelow = DungeonPlayerPhysicsState(
        x: 6 * kDungeonTileSize,
        y: 8 * kDungeonTileSize - 15,
        facing: 1,
        isGrounded: true,
      );

      for (var f = 0; f < 60; f++) {
        enemyMgr.step(
          dt: 1 / 60,
          player: heroBelow,
          chamber: perchChamber,
          combat: mortarCombat,
          progress: progress,
        );
      }
      // Mortar stays perched on row 5 bridge (top = 80px), never falls to row 9 floor (144px)!
      expect(mortar.hitbox.bottom, closeTo(5 * kDungeonTileSize, 1.0));
      expect(mortar.isGrounded, isTrue);
      // Fired shell has positive gravity and curves downward past apex into falling descent!
      expect(mortarCombat.projectiles, isNotEmpty);
      final shell = mortarCombat.projectiles.first;
      expect(shell.gravity, greaterThan(300.0));
      final initialVy = shell.vy;
      for (var f = 0; f < 30; f++) {
        mortarCombat.step(
          dt: 1 / 60,
          player: heroBelow,
          chamber: perchChamber,
          input: const DungeonPlayerInput(),
          progress: progress,
          physicsEngine: physics,
        );
      }
      expect(shell.vy, greaterThan(0.0));
      expect(shell.vy, greaterThan(initialVy + 150.0));

      // 4. Rival Mateo per-chamber defeat independence (Act II defeat does NOT skip Act V rematch!)
      final act2MateoRoom = lookupDungeonChamber('act2_c4_mateo_courtyard');
      final act5MateoRoom = lookupDungeonChamber('act5_c4_mateo_bunker');
      final defeatedSet = <String>{'a2_c4_rival_mateo'};

      final mgrAct2 = DungeonEnemyManager()
        ..spawnForChamber(
          act2MateoRoom,
          bossAlreadyDefeated: false,
          defeatedIds: defeatedSet,
        );
      expect(mgrAct2.activeBoss, isNull); // Act II Mateo already defeated!

      final mgrAct5 = DungeonEnemyManager()
        ..spawnForChamber(
          act5MateoRoom,
          bossAlreadyDefeated: false,
          defeatedIds: defeatedSet,
        );
      expect(mgrAct5.activeBoss, isNotNull); // Act V Mateo rematch still spawns!

      // 5. 360° Virtual Analog Joystick Wheel: Deadzone, Full-Tilt Sprint, Up/Down Slash Aim & Snap-Back
      Offset latestVec = const Offset(99, 99);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: DungeonVirtualJoystickWheel(
                size: 120,
                onChanged: (v) => latestVec = v,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      final center = tester.getCenter(find.byType(DungeonVirtualJoystickWheel));

      // Touch dead-center -> deadzone outputs (0, 0)
      final gesture = await tester.startGesture(center);
      await tester.pump();
      expect(latestVec, Offset.zero);

      // Drag right (+50px) -> full sprint right (dx ~ +1.0, dy ~ 0.0)
      await gesture.moveBy(const Offset(50, 0));
      await tester.pump();
      expect(latestVec.dx, closeTo(1.0, 0.05));
      expect(latestVec.dy, closeTo(0.0, 0.05));

      // Swirl thumb downward (+50px Y) -> downward pogo aim (dy > 0.7)
      await gesture.moveTo(center + const Offset(0, 50));
      await tester.pump();
      expect(latestVec.dy, greaterThan(0.85));

      // Lift thumb -> snaps cleanly back to (0, 0)!
      await gesture.up();
      await tester.pump();
      expect(latestVec, Offset.zero);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Overhaul Phases B–D & Part 8: pixelfx Sprite Sheets, All 22 Unique Pixel Characters, Dual-Buffer VFX & Boss Intro Banner',
    (WidgetTester tester) async {
      // 1. Verify all 12 exported `pixelfx` PNG sprite sheets exist on disk & match declared grid dimensions!
      expect(DungeonPixelfxSheetCache.kSpecs.length, 57);
      for (final entry in DungeonPixelfxSheetCache.kSpecs.entries) {
        final spec = entry.value;
        final file = File(spec.assetPath);
        expect(
          file.existsSync(),
          isTrue,
          reason: 'Missing exported pixelfx sprite sheet: ${spec.assetPath}',
        );
        final bytes = file.readAsBytesSync();
        expect(bytes.length, greaterThan(100));
        // PNG signature: 89 50 4E 47 0D 0A 1A 0A
        expect(bytes[0], 0x89);
        expect(bytes[1], 0x50);
        expect(bytes[2], 0x4E);
        expect(bytes[3], 0x47);
        // Big-endian IHDR width (bytes 16..19) & height (bytes 20..23)
        final pngW = (bytes[16] << 24) |
            (bytes[17] << 16) |
            (bytes[18] << 8) |
            bytes[19];
        final pngH = (bytes[20] << 24) |
            (bytes[21] << 16) |
            (bytes[22] << 8) |
            bytes[23];
        final expectedRows = (spec.frames + spec.columns - 1) ~/ spec.columns;
        expect(
          pngW,
          spec.columns * spec.frameWidth,
          reason: 'Width mismatch for ${spec.key}',
        );
        expect(
          pngH,
          expectedRows * spec.frameHeight,
          reason: 'Height mismatch for ${spec.key}',
        );
        // Frame rectangle bounds check across first & last frames
        final firstRect = spec.frameRect(0);
        final lastRect = spec.frameRect(spec.frames - 1);
        expect(firstRect.left, 0.0);
        expect(firstRect.top, 0.0);
        expect(lastRect.right, lessThanOrEqualTo(pngW.toDouble()));
        expect(lastRect.bottom, lessThanOrEqualTo(pngH.toDouble()));
      }

      // 2. Render ALL 22 Unique Archetypes (14 Regular Enemies + Rival Mateo + 7 Multi-Phase Bosses)
      //    across patrol, windup, attack, recover, staggered & phaseShift states (procedural + sheet paths!)
      final allArchetypes = <DungeonEnemyArchetype>[
        ...kDungeonEnemyArchetypes.values,
        ...kDungeonBossArchetypes.values,
      ];
      expect(allArchetypes.length, 34);

      final arenaSpec = lookupDungeonChamber('act7_c5_boss_sovereign');
      final arenaRuntime = DungeonChamberRuntime(arenaSpec);
      final hero = DungeonPlayerPhysicsState(
        x: 64.0,
        y: 120.0,
        facing: 1,
        isGrounded: true,
      );
      final combat = DungeonCombatEngine();
      const progress = DungeonProgressSave(
        bladeTier: DungeonBladeTier.sovereignGold,
      );
      final cam = DungeonCameraRig()..snapTo(hero, arenaSpec);
      final vfx = DungeonPixelfxVfxManager();

      // Build live instances for all 22 archetypes and cycle states
      final states = <DungeonEnemyAiState>[
        DungeonEnemyAiState.patrol,
        DungeonEnemyAiState.windup,
        DungeonEnemyAiState.attack,
        DungeonEnemyAiState.recover,
        DungeonEnemyAiState.staggered,
        DungeonEnemyAiState.phaseShift,
      ];

      // Pass A: Render procedural pixel-art fallbacks before sheets are injected
      for (final state in states) {
        final specs = <DungeonEntityRenderSpec>[];
        var idx = 0;
        for (final arch in allArchetypes) {
          final inst = DungeonEnemyInstance(
            id: 'test_${arch.id}',
            archetype: arch,
            x: 48.0 + (idx % 6) * 32.0,
            y: 96.0,
            patrolHalfWidthPx: 24.0,
          )
            ..aiState = state
            ..phase = (idx % 3) + 1
            ..facing = idx.isEven ? 1 : -1
            ..vx = state == DungeonEnemyAiState.attack ? 95.0 : 24.0
            ..hp = (arch.maxHp * 0.7).round()
            ..hitFlashTimer = state == DungeonEnemyAiState.recover ? 0.08 : 0.0
            ..aimTelegraphEnd = state == DungeonEnemyAiState.windup
                ? const Offset(64.0, 120.0)
                : null;
          specs.add(inst.toRenderSpec());
          idx++;
        }

        final rec = ui.PictureRecorder();
        final canvas = Canvas(rec);
        DungeonWorldPainter(
          chamber: arenaRuntime,
          player: hero,
          combat: combat,
          progress: progress,
          camera: cam,
          worldTimeSec: 1.35,
          entities: specs,
          pixelfxVfx: vfx,
        ).paint(canvas, const Size(640, 360));
        rec.endRecording();
      }

      // Pass B: Inject GPU `ui.Image` textures for all 8 `pixelfx` sprite sheets & exercise dual-buffer VFX!
      for (final spec in DungeonPixelfxSheetCache.kSpecs.values) {
        final rows = (spec.frames + spec.columns - 1) ~/ spec.columns;
        final sheetRec = ui.PictureRecorder();
        final sheetCanvas = Canvas(sheetRec);
        sheetCanvas.drawRect(
          Rect.fromLTWH(
            0,
            0,
            (spec.columns * spec.frameWidth).toDouble(),
            (rows * spec.frameHeight).toDouble(),
          ),
          Paint()..color = const Color(0xFF4FE0C8),
        );
        final img = await sheetRec.endRecording().toImage(
              spec.columns * spec.frameWidth,
              rows * spec.frameHeight,
            );
        DungeonPixelfxSheetCache.instance.injectForTest(spec.key, img);
      }
      expect(DungeonPixelfxSheetCache.instance.isReady, isTrue);

      // Spawn every `pixelfx` dual-buffer VFX primitive & verify step + floor bounce + expiration!
      vfx.spawnSlashArc(
        x: 84.0,
        y: 120.0,
        facing: 1,
        isFinisher: true,
      );
      vfx.spawnGoldenParry(x: 96.0, y: 118.0, groundY: 136.0);
      vfx.spawnHitImpact(
        x: 110.0,
        y: 116.0,
        color: const Color(0xFFFEE761),
        isCritOrKill: true,
        groundY: 136.0,
      );
      vfx.spawnDebrisShatter(
        x: 124.0,
        y: 112.0,
        color: const Color(0xFF8B9BB4),
        count: 10,
        groundY: 136.0,
      );
      vfx.spawnPickupSparkle(
        x: 72.0,
        y: 120.0,
        color: const Color(0xFF2CE8F5),
      );
      expect(vfx.activeBurstCount, greaterThanOrEqualTo(3));
      expect(vfx.activeRingCount, greaterThanOrEqualTo(1));
      expect(vfx.activeSparkCount, greaterThan(10));

      // Trigger active slash + Sovereign Sunburst skill + floating combat numbers to verify cached TextPainters
      combat.floatingNumbers.add(
        FloatingCombatNumber(
          text: 'COUNTER-BREAK! 95',
          color: const Color(0xFFFEE761),
          x: 96.0,
          y: 90.0,
          isCritical: true,
        ),
      );

      final allLoadedSpecs = allArchetypes
          .map(
            (arch) => (DungeonEnemyInstance(
              id: 'sheet_${arch.id}',
              archetype: arch,
              x: 100.0,
              y: 96.0,
              patrolHalfWidthPx: 20.0,
            )
                  ..aiState = DungeonEnemyAiState.attack
                  ..phase = 3)
                .toRenderSpec(),
          )
          .toList();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CustomPaint(
              size: const Size(640, 360),
              painter: DungeonWorldPainter(
                chamber: arenaRuntime,
                player: hero,
                combat: combat,
                progress: progress,
                camera: cam,
                worldTimeSec: 2.1,
                entities: allLoadedSpecs,
                pixelfxVfx: vfx,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);

      // Step VFX forward until all one-shots & floor-bounced sparks naturally expire
      for (var tick = 0; tick < 60; tick++) {
        vfx.step(0.02);
      }
      expect(vfx.activeCount, 0);

      // 3. Verify Cinematic Silksong-Style Boss Arena Intro Title Banner on entering an undefeated Boss Arena!
      const bossSave = SovereignCampaignSave(
        dungeonProgress: DungeonProgressSave(
          checkpointChamberId: 'act1_c5_boss_sanduguan',
          checkpointCol: 4,
          checkpointRow: 13,
        ),
      );
      await bossSave.persist('2024-00888');

      await tester.pumpWidget(
        const MaterialApp(
          home: SovereignDungeonScreen(
            session: UserSession(
              id: '2024-00888',
              name: 'Maria Clara',
              isFaculty: false,
              subjects: <SubjectItem>[],
            ),
            playerNickname: 'Maria',
            playerLook: LobbyAvatarLook(),
            startDirectlyInDungeon: true,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 60));
      await tester.pump(const Duration(milliseconds: 60));

      expect(find.byType(DungeonBossIntroBanner), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(DungeonBossIntroBanner),
          matching: find.text('DATU LAPU-LAPU'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(DungeonBossIntroBanner),
          matching: find.text('SOVEREIGN CHIEFTAIN OF MACTAN'),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      // Pump past 2.3s intro duration -> banner fades out cleanly while gameplay continues!
      for (var step = 0; step < 50; step++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.byType(DungeonBossIntroBanner), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'v2.0 Phase 1: Google Sheets Permanent Account Save Roundtrip (Zero Loss on APK Update) & Cascade Wipe on Sheet Account Deletion',
    () async {
      final sync = AccountSaveSyncService.instance;
      sync.resetForTesting();

      String? mockSheetDataJson;
      var mockSheetRevision = 0;
      var mockAccountDeletedFromSheet = false;

      sync.debugLoadOverride = ({required String userId, required bool isFaculty}) async {
        if (mockAccountDeletedFromSheet) {
          return (
            accountDeleted: true,
            revision: 0,
            dataJson: null,
            reachable: true,
          );
        }
        return (
          accountDeleted: false,
          revision: mockSheetRevision,
          dataJson: mockSheetDataJson,
          reachable: true,
        );
      };
      sync.debugSaveOverride = ({
        required String userId,
        required String userName,
        required bool isFaculty,
        required int level,
        required int xp,
        required int sealsCount,
        required int revision,
        required String dataJson,
      }) async {
        if (mockAccountDeletedFromSheet) {
          return (success: false, accountDeleted: true, revision: 0);
        }
        mockSheetRevision = revision;
        mockSheetDataJson = dataJson;
        return (success: true, accountDeleted: false, revision: revision);
      };

      const studentSession = UserSession(
        id: '2026-90123',
        name: 'Gabriela Silang',
        isFaculty: false,
        subjects: <SubjectItem>[],
      );
      await SessionService.instance.saveSession(studentSession);

      // 1. Build rich student state across School Lobby, Avatar, Dungeon Missions, and Custom Controls!
      await LobbyDataService.instance.init(studentSession.id);
      await LobbyDataService.instance.awardDungeonXp(60);
      await AvatarSpriteCache.instance.saveLook(
        studentSession.id,
        const LobbyAvatarLook(
          isPreset: false,
          body: '2',
          eyes: '3',
          outfit: '7-2',
          hair: '12-1',
        ),
      );
      await AvatarSpriteCache.instance.saveNickname(studentSession.id, 'GabiHero');

      const savedCampaign = SovereignCampaignSave(
        currentActNumber: 5,
        dungeonProgress: DungeonProgressSave(
          archipelagoShards: 310,
          bladeTier: DungeonBladeTier.sovereignGold,
          defeatedBossIds: <String>{'boss_datu_makisig', 'boss_valdes'},
          completedMissionIds: <String>{
            'mission_act1_fisherfolk',
            'mission_act2_fend_spaniards',
          },
          rescuedNpcIds: <String>{'npc_act1_lakan', 'npc_act2_elias'},
        ),
      );
      await savedCampaign.persist(studentSession.id);

      final customSettings = DungeonControlAndSettingsProfile(
        customTouchPositions: const <String, Offset>{
          'slash': Offset(0.79, 0.77),
          'jump': Offset(0.91, 0.66),
        },
        buttonScale: 1.18,
        musicVolume: 0.64,
        sfxVolume: 0.90,
      );
      await customSettings.persist(studentSession.id);

      // Push unified envelope to simulated Master Google Sheet (`Account Progress` tab)
      final pushed = await sync.pushUnifiedAccountSave(
        userId: studentSession.id,
        session: studentSession,
        allowBeforeHydration: true,
      );
      expect(pushed, isTrue);
      expect(mockSheetDataJson, isNotNull);
      expect(mockSheetRevision, greaterThanOrEqualTo(1));

      // 2. Simulate complete APK uninstall/reinstall or switching to a brand-new phone!
      SharedPreferences.setMockInitialValues({});
      await LobbyDataService.instance.clearInMemoryUserProgressIfMatching(studentSession.id);
      sync.resetForTesting();
      // Re-attach mock Google Sheet transport backed by the saved sheet row
      sync.debugLoadOverride = ({required String userId, required bool isFaculty}) async => (
            accountDeleted: mockAccountDeletedFromSheet,
            revision: mockSheetRevision,
            dataJson: mockSheetDataJson,
            reachable: true,
          );
      sync.debugSaveOverride = ({
        required String userId,
        required String userName,
        required bool isFaculty,
        required int level,
        required int xp,
        required int sealsCount,
        required int revision,
        required String dataJson,
      }) async =>
          (success: true, accountDeleted: mockAccountDeletedFromSheet, revision: revision);

      final hydrated = await sync.hydrateFromGoogleSheets(studentSession);
      expect(hydrated.ok, isTrue);
      expect(hydrated.accountDeleted, isFalse);

      // Verify 100% zero-loss restoration across ALL 4 domains!
      await LobbyDataService.instance.init(studentSession.id);
      expect(LobbyDataService.instance.progress.xp, 60);
      final restoredLook = await AvatarSpriteCache.instance.loadSavedLook(
        studentSession.id,
        isFaculty: false,
      );
      expect(restoredLook.outfit, '7-2');
      expect(
        await AvatarSpriteCache.instance.loadSavedNickname(
          studentSession.id,
          fallbackName: studentSession.name,
        ),
        'GabiHero',
      );

      final restoredCampaign = await SovereignCampaignSave.load(studentSession.id);
      expect(restoredCampaign.currentActNumber, 5);
      expect(restoredCampaign.dungeonProgress.archipelagoShards, 310);
      expect(restoredCampaign.dungeonProgress.bladeTier, DungeonBladeTier.sovereignGold);
      expect(
        restoredCampaign.dungeonProgress.completedMissionIds,
        contains('mission_act2_fend_spaniards'),
      );
      expect(
        restoredCampaign.dungeonProgress.rescuedNpcIds,
        contains('npc_act2_elias'),
      );

      final restoredSettings =
          await DungeonControlAndSettingsProfile.load(studentSession.id);
      expect(restoredSettings.buttonScale, closeTo(1.18, 0.01));
      expect(restoredSettings.musicVolume, closeTo(0.64, 0.01));
      expect(restoredSettings.normalizedTouchPos('slash').dx, closeTo(0.79, 0.01));

      // 3. Simulate Admin deleting this student row from Google Sheets `Credentials`!
      String? deletedStreamEventId;
      final sub = sync.accountDeletedStream.listen((uid) {
        deletedStreamEventId = uid;
      });
      await SessionService.instance.saveSession(studentSession);
      mockAccountDeletedFromSheet = true;

      final delCheck = await sync.hydrateFromGoogleSheets(studentSession);
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(delCheck.accountDeleted, isTrue);
      expect(deletedStreamEventId, studentSession.id);
      expect(await SessionService.instance.restoreSession(), isNull);

      final prefsAfterDelete = await SharedPreferences.getInstance();
      expect(
        prefsAfterDelete.getString(
          '${AccountSaveSyncService.kLobbyProgressPrefix}${studentSession.id}',
        ),
        isNull,
      );
      expect(
        prefsAfterDelete.getString(
          '${AccountSaveSyncService.kSovereignSavePrefix}${studentSession.id}',
        ),
        isNull,
      );
      expect(
        prefsAfterDelete.getString(
          '${AccountSaveSyncService.kAvatarLookPrefix}${studentSession.id}',
        ),
        isNull,
      );
      expect(
        prefsAfterDelete.getString(
          '${AccountSaveSyncService.kDungeonSettingsPrefix}${studentSession.id}',
        ),
        isNull,
      );
    },
  );

  testWidgets(
    'v2.0 Phases 2–4: Volumetric Architectural Backdrops (Acts 1–7), Spanish & Japanese Warriors, NPC Liberation Missions & 5-Move pixelfx Combos',
    (WidgetTester tester) async {
      // 1. Render all 7 Philippine Architectural Parallax Backdrops + Volumetric God-Rays
      for (var act = 1; act <= 7; act++) {
        final rec = ui.PictureRecorder();
        final canvas = Canvas(rec);
        DungeonArchitecturalBackdropPainter.paintBackdrop(
          canvas: canvas,
          theme: dungeonThemeForAct(act),
          cameraOffset: const Offset(140.0, 24.0),
          worldTimeSec: 2.4,
          animTick: 58,
          enableVolumetricRays: true,
        );
        rec.endRecording();
      }

      // 2. Verify Expanded Chambers (`68–76` cols) + Spanish Conquistadors (Act II) & Japanese Katana Warriors (Act V)
      expect(lookupDungeonChamber('act1_c1_shore').cols, greaterThanOrEqualTo(64));
      expect(lookupDungeonChamber('act2_c2_belltower').cols, greaterThanOrEqualTo(70));
      expect(lookupDungeonChamber('act5_c4_mateo_bunker').cols, greaterThanOrEqualTo(72));

      final act2Spawns = chambersForAct(2)
          .expand((c) => c.enemySpawns.map((s) => s.archetypeId))
          .toSet();
      expect(act2Spawns, contains('spanish_conquistador'));

      final act5Spawns = chambersForAct(5)
          .expand((c) => c.enemySpawns.map((s) => s.archetypeId))
          .toSet();
      expect(act5Spawns, contains('japanese_katana_warrior'));

      // 3. Verify Filipino NPC Liberation Missions (Act II Spaniards & Act V Japanese Garrison)
      expect(kDungeonStoryMissions.length, 7);
      expect(kDungeonNpcAllies.length, 14);
      final tracker = DungeonMissionTracker();
      var prog = const DungeonProgressSave();

      // Rescue Captive Medic Nieves in Act V Corregidor + defeat 6 Imperial garrison foes!
      final nieves = kDungeonNpcAllies.firstWhere((n) => n.id == 'npc_act5_nieves');
      final rescueRes = tracker.interactWithNpc(npc: nieves, progress: prog);
      expect(rescueRes.newlyRescued, isTrue);
      prog = rescueRes.progress;
      expect(prog.rescuedNpcIds, contains('npc_act5_nieves'));
      expect(rescueRes.completedMission, isNull); // Still need 6 enemy clears

      DungeonStoryMissionSpec? finishedMission;
      for (var k = 0; k < 6; k++) {
        final r = tracker.recordEnemyDefeated(actNumber: 5, progress: prog);
        prog = r.progress;
        if (r.completedMission != null) finishedMission = r.completedMission;
      }
      expect(finishedMission, isNotNull);
      expect(finishedMission!.id, 'mission_act5_japanese_bunkers');
      expect(prog.completedMissionIds, contains('mission_act5_japanese_bunkers'));
      expect(prog.archipelagoShards, finishedMission.rewardShards);
      expect(
        tracker.buildHudStatusLine(5, prog),
        contains('LIBERATED'),
      );

      // Smoke-test DungeonNpcDialogueModal widget
      var closedModal = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DungeonNpcDialogueModal(
              npc: nieves,
              mission: finishedMission,
              progress: prog,
              currentKills: 6,
              justRescued: false,
              onClose: () => closedModal = true,
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Medic Nieves'), findsOneWidget);
      await tester.tap(find.text('CONTINUE MISSION'));
      await tester.pump();
      expect(closedModal, isTrue);

      // 4. Verify 5-Move `pixelfx` Slash Combo Choreography + Sovereign Blade Wave!
      final shore = DungeonChamberRuntime(lookupDungeonChamber('act1_c1_shore'));
      final physics = DungeonPhysicsEngine();
      final combat = DungeonCombatEngine();
      final hero = DungeonPlayerPhysicsState(
        x: 120.0,
        y: 160.0,
        facing: 1,
        isGrounded: true,
      );
      const goldProg = DungeonProgressSave(bladeTier: DungeonBladeTier.sovereignGold);

      // Swing 1 -> forehandCut (`sword_slash`)
      combat.step(
        dt: 1 / 60,
        player: hero,
        chamber: shore,
        input: const DungeonPlayerInput(slashJustPressed: true),
        progress: goldProg,
        physicsEngine: physics,
      );
      expect(combat.activeSlashes.last.style, DungeonSlashComboStyle.forehandCut);
      expect(combat.activeSlashes.last.pixelfxSheetKey, 'sword_slash');

      // Swing 2 -> scissorCrossSlash (`double_slash`)
      combat.slashCooldownTimer = 0.0;
      combat.step(
        dt: 1 / 60,
        player: hero,
        chamber: shore,
        input: const DungeonPlayerInput(slashJustPressed: true),
        progress: goldProg,
        physicsEngine: physics,
      );
      expect(combat.activeSlashes.last.style, DungeonSlashComboStyle.scissorCrossSlash);
      expect(combat.activeSlashes.last.pixelfxSheetKey, 'double_slash');

      // Swing 3 -> heavyCleaveFinisher (`heavy_cleave`) + spawns `blade_wave_` projectile!
      combat.slashCooldownTimer = 0.0;
      combat.step(
        dt: 1 / 60,
        player: hero,
        chamber: shore,
        input: const DungeonPlayerInput(slashJustPressed: true),
        progress: goldProg,
        physicsEngine: physics,
      );
      expect(
        combat.activeSlashes.last.style,
        DungeonSlashComboStyle.heavyCleaveFinisher,
      );
      expect(combat.activeSlashes.last.pixelfxSheetKey, 'heavy_cleave');
      expect(
        combat.projectiles.any((p) => p.id.startsWith('blade_wave_') && p.isPlayerOwned),
        isTrue,
      );

      // Dash + Slash -> dashThrustLance (`thrust`)!
      combat.slashCooldownTimer = 0.0;
      hero.dashTimer = 0.12;
      combat.step(
        dt: 1 / 60,
        player: hero,
        chamber: shore,
        input: const DungeonPlayerInput(slashJustPressed: true),
        progress: goldProg,
        physicsEngine: physics,
      );
      expect(combat.activeSlashes.last.style, DungeonSlashComboStyle.dashThrustLance);
      expect(combat.activeSlashes.last.pixelfxSheetKey, 'thrust');

      // Up-Slash -> aerialSpinWheel (`spin_slash`)!
      hero.dashTimer = 0.0;
      combat.slashCooldownTimer = 0.0;
      combat.step(
        dt: 1 / 60,
        player: hero,
        chamber: shore,
        input: const DungeonPlayerInput(moveY: -1.0, slashJustPressed: true),
        progress: goldProg,
        physicsEngine: physics,
      );
      expect(combat.activeSlashes.last.style, DungeonSlashComboStyle.aerialSpinWheel);
      expect(combat.activeSlashes.last.pixelfxSheetKey, 'spin_slash');
    },
  );

  testWidgets(
    'v2.0 Phases 5–6: Smooth Damage-Trail Vital Bar, Un-Cramped Controls, Interactive Button Mapper Studio & 5-Track Looping BGM + De-Clicked Smooth SFX',
    (WidgetTester tester) async {
      // 1. Verify Smooth Sovereign Vital Bar & Delayed Ghost Damage-Trail Catch-Up!
      final barKey = GlobalKey<DungeonSmoothVitalBarState>();
      var hp = 8;
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) {
            return MaterialApp(
              home: Scaffold(
                body: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DungeonSmoothVitalBar(
                        key: barKey,
                        resolveHp: hp,
                        maxResolveHp: 8,
                        civicSilk: 60.0,
                        maxCivicSilk: 100.0,
                      ),
                      ElevatedButton(
                        onPressed: () => setState(() => hp = 4),
                        child: const Text('TAKE HIT'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      );
      await tester.pump();
      expect(barKey.currentState!.currentDisplayHpRatio, closeTo(1.0, 0.01));

      // Trigger 4-HP hit -> during first 100ms, primary HP drops faster while Ghost Trail holds higher!
      await tester.tap(find.text('TAKE HIT'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 110));
      final midHp = barKey.currentState!.currentDisplayHpRatio;
      final midTrail = barKey.currentState!.currentGhostTrailRatio;
      expect(midTrail, greaterThan(midHp + 0.12));

      // After 650ms total, both primary bar & ghost damage-trail settle smoothly at 0.50!
      await tester.pump(const Duration(milliseconds: 600));
      expect(barKey.currentState!.currentDisplayHpRatio, closeTo(0.5, 0.01));
      expect(barKey.currentState!.currentGhostTrailRatio, closeTo(0.5, 0.01));

      // 2. Verify Interactive Touch Layout Mapper, Keybind Remapper & Audio Mixer Studio!
      var profile = DungeonControlAndSettingsProfile();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DungeonSettingsStudioModal(
              initialProfile: profile,
              onChanged: (next) => profile = next,
              onClose: () {},
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('TOUCH LAYOUT'), findsOneWidget);

      // Drag the SLASH preview node in the Touch Mapper canvas -> updates customTouchPositions!
      final slashBefore = profile.normalizedTouchPos(DungeonBindAction.slash);
      await tester.drag(
        find.byKey(const ValueKey<String>('mapper_node_slash')),
        const Offset(-60, -40),
      );
      await tester.pump();
      final slashAfter = profile.normalizedTouchPos(DungeonBindAction.slash);
      expect(slashAfter.dx, lessThan(slashBefore.dx - 0.04));

      // Switch to KEYBINDS tab & remap Melee Slash to Key U!
      await tester.tap(find.text('KEYBINDS'));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey<String>('keybind_row_slash')));
      await tester.pump();
      expect(find.text('PRESS KEY...'), findsOneWidget);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyU);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyU);
      await tester.pump();
      expect(
        profile.matchesKey(DungeonBindAction.slash, LogicalKeyboardKey.keyU),
        isTrue,
      );

      // Switch to AUDIO & FX tab
      await tester.tap(find.text('AUDIO & FX'));
      await tester.pump();
      expect(find.text('Background Music Volume'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 3. Verify all 5 Looping Background Music WAV Tracks, -6dB Pause Ducking & Zero-Click SFX!
      expect(DungeonBgmTrack.values.length, 5);
      for (final track in DungeonBgmTrack.values) {
        final wav = DungeonAudioService.synthesizeBgmLoopWav(track);
        expect(wav.length, greaterThan(1000));
        expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
        expect(String.fromCharCodes(wav.sublist(8, 12)), 'WAVE');
        // Verify zero-click loop seam: first & last 16-bit PCM samples are near 0!
        final bd = ByteData.sublistView(wav);
        final firstPcm = bd.getInt16(44, Endian.little).abs();
        final lastPcm = bd.getInt16(wav.length - 2, Endian.little).abs();
        expect(firstPcm, lessThan(64));
        expect(lastPcm, lessThan(64));
      }

      final audio = DungeonAudioService.instance;
      audio.applyVolumes(musicVolume: 0.80, sfxVolume: 0.90);
      audio.setBgmDucked(false);
      expect(audio.effectiveBgmVolume, closeTo(0.80, 0.001));
      audio.setBgmDucked(true); // -6 dB modal/pause ducking -> 0.40!
      expect(audio.effectiveBgmVolume, closeTo(0.40, 0.001));
      audio.stopBgm();
    },
  );

  testWidgets(
    'Virtual School Lobby v3.0 Overhaul: 9-Room Connected Campus Graph, Grade 11/12 Desks & Chests, Sports Complex, Park Vendors, Cafeteria, Auto-Nighttime & Controls',
    (WidgetTester tester) async {
      final service = LobbyDataService.instance;
      await service.init('2024-00901');

      // 1. All 9 connected rooms reachable via physical door portals (BFS from Main Lobby!)
      expect(LobbyRoomId.values.length, 9);
      final visited = <LobbyRoomId>{LobbyRoomId.mainLobby};
      final queue = <LobbyRoomId>[LobbyRoomId.mainLobby];
      while (queue.isNotEmpty) {
        final room = queue.removeAt(0);
        final doorTargets = staticZonesForRoom(room)
            .where((z) =>
                z.kind == InteractiveZoneKind.doorPortal &&
                z.targetRoom != null)
            .map((z) => z.targetRoom!);
        for (final next in doorTargets) {
          if (visited.add(next)) queue.add(next);
        }
      }
      expect(visited, equals(LobbyRoomId.values.toSet()));

      // Verify exact user-requested door topology:
      // Main Lobby: Left -> Sports Complex, Right -> Academic Hallway, Bottom -> South Promenade
      final lobbyDoors = staticZonesForRoom(LobbyRoomId.mainLobby)
          .where((z) => z.kind == InteractiveZoneKind.doorPortal)
          .map((z) => z.targetRoom)
          .toSet();
      expect(
        lobbyDoors,
        equals({
          LobbyRoomId.sportsComplex,
          LobbyRoomId.academicHallway,
          LobbyRoomId.southPromenade,
        }),
      );
      // Academic Hallway: Top -> Grade 11, Bottom -> Grade 12, End -> Faculty Office, Left -> Main Lobby
      final hallwayDoors = staticZonesForRoom(LobbyRoomId.academicHallway)
          .where((z) => z.kind == InteractiveZoneKind.doorPortal)
          .map((z) => z.targetRoom)
          .toSet();
      expect(
        hallwayDoors,
        equals({
          LobbyRoomId.mainLobby,
          LobbyRoomId.classroom,
          LobbyRoomId.grade12Classroom,
          LobbyRoomId.facultyRoom,
        }),
      );
      // Park connects to South Promenade (top) and The Cafeteria (bottom)
      final parkDoors = staticZonesForRoom(LobbyRoomId.park)
          .where((z) => z.kind == InteractiveZoneKind.doorPortal)
          .map((z) => z.targetRoom)
          .toSet();
      expect(
        parkDoors,
        equals({LobbyRoomId.southPromenade, LobbyRoomId.canteen}),
      );

      // 2. Main Lobby strictly has ONLY Quest Giver Aiko (NO NPC Teachers)
      expect(npcsForRoom(LobbyRoomId.mainLobby).map((n) => n.id).toList(),
          equals(['npc_receptionist']));
      expect(aiMentorsForRoom(LobbyRoomId.mainLobby), isEmpty);

      // 3. Grade 11 & Grade 12 Classrooms split Reviewer Chests cleanly + 16 claimable desks each
      expect(kGrade11DeskGeometries.length, 16);
      expect(kGrade12DeskGeometries.length, 16);
      final g11Chests = service.subjectChestsForGrade(11);
      final g12Chests = service.subjectChestsForGrade(12);
      expect(g11Chests, isNotEmpty);
      expect(g12Chests, isNotEmpty);
      expect(g11Chests.any((c) => c.subjectName == 'UCSP'), isTrue);
      expect(g12Chests.any((c) => c.subjectName == 'PPG'), isTrue);

      // 4. Persistent Shared Desk Registry prevents seat stealing across students
      final claim1 = await service.claimPersonalClassroomDesk(
        deskSpotId: 'rest_g12_desk_03',
        nickname: 'Marco_G12',
      );
      expect(claim1.success, isTrue);
      expect(service.claimedDesksBySpotId['rest_g12_desk_03']?.nickname,
          'Marco_G12');

      // 5. Sports Complex has Sepak Takraw, Badminton, Table Tennis courts + resting benches
      expect(
        kSportsCourtSpots.map((s) => s.sport).toSet(),
        equals({
          PlayerSportActivity.sepakTakraw,
          PlayerSportActivity.badminton,
          PlayerSportActivity.tableTennis,
        }),
      );
      expect(restSpotsForRoom(LobbyRoomId.sportsComplex).length,
          greaterThanOrEqualTo(6));

      // 6. Campus Park has 8 swaying trees, Hotdog & Palamig vendors, and Cafeteria has Food/Wardrobe/Desk upgrades
      expect(kParkSwayingTrees.length, 8);
      expect(kParkVendorCarts.length, 2);
      final parkZones = staticZonesForRoom(LobbyRoomId.park);
      expect(
        parkZones.any((z) => z.kind == InteractiveZoneKind.streetVendorHotdog),
        isTrue,
      );
      expect(
        parkZones.any((z) => z.kind == InteractiveZoneKind.streetVendorPalamig),
        isTrue,
      );
      final cafeZones = staticZonesForRoom(LobbyRoomId.canteen);
      expect(
        cafeZones.any((z) => z.kind == InteractiveZoneKind.vendingMachine),
        isTrue,
      );
      expect(
        cafeZones.any((z) => z.kind == InteractiveZoneKind.cafeteriaWardrobe),
        isTrue,
      );
      expect(
        cafeZones
            .any((z) => z.kind == InteractiveZoneKind.cafeteriaDeskUpgrades),
        isTrue,
      );

      // 7. Device-Clock Auto-Nighttime smoothly resolves Dawn, Daytime, Sunset, and Nighttime
      final dawn = CampusDaylightState.resolve(now: DateTime(2026, 11, 29, 6, 0));
      final noon = CampusDaylightState.resolve(now: DateTime(2026, 11, 29, 12, 30));
      final sunset = CampusDaylightState.resolve(now: DateTime(2026, 11, 29, 17, 35));
      final night = CampusDaylightState.resolve(now: DateTime(2026, 11, 29, 21, 0));
      expect(dawn.periodLabel, 'Dawn');
      expect(noon.periodLabel, 'Daytime');
      expect(noon.nightFactor, 0.0);
      expect(sunset.periodLabel, 'Sunset');
      expect(sunset.goldenHourFactor, greaterThan(0.15));
      expect(night.periodLabel, 'Nighttime');
      expect(night.isNight, isTrue);
      expect(night.nightFactor, greaterThanOrEqualTo(0.85));
      expect(
        CampusDaylightState.resolve(mode: CampusDaylightMode.forceDay).isNight,
        isFalse,
      );
      expect(
        CampusDaylightState.resolve(mode: CampusDaylightMode.forceNight).isNight,
        isTrue,
      );

      // 8. Responsive Controls Cluster (with Leave Sport pill) & Hotdog Vendor Modal render cleanly with zero overflow!
      var leftSport = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                Align(
                  alignment: Alignment.bottomLeft,
                  child: SchoolLobbyVirtualJoystick(onVectorChanged: (_) {}),
                ),
                Align(
                  alignment: Alignment.bottomRight,
                  child: SchoolLobbyInteractCluster(
                    activeZone: parkZones.first,
                    playerSportActivity: PlayerSportActivity.badminton,
                    onInteract: () {},
                    onWave: () {},
                    onLeaveSport: () => leftSport = true,
                    onZoomIn: () {},
                    onZoomOut: () {},
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.textContaining('Leave'), findsOneWidget);
      await tester.tap(find.textContaining('Leave'));
      await tester.pump();
      expect(leftSport, isTrue);
      expect(tester.takeException(), isNull);

      // Open Hotdog Vendor Modal and verify items render cleanly
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (ctx) => Scaffold(
              body: ElevatedButton(
                onPressed: () => showCampusTreatVendorModal(
                  context: ctx,
                  vendorKind: 'hotdog',
                  isFaculty: true,
                ),
                child: const Text('Open Hotdog Cart'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open Hotdog Cart'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Kuya Jun'), findsOneWidget);
      expect(find.textContaining('Pinoy Hotdog'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Virtual School Lobby v3.1: Unity 2.5D P2P Sports (Badminton 1v1/2v2, Table Tennis 1v1, Sepak 3v3), Invites, Court Lock & Zero Furniture Overlaps',
    (WidgetTester tester) async {
      final sports = LobbySportsMatchService.instance;
      sports.resetForTesting();
      final sentPackets = <Map<String, dynamic>>[];
      sports.onBroadcastSportsPacket = sentPackets.add;

      // 1. Verify all 4 casual sports modes & exact non-overlapping team formations
      expect(SportsMatchMode.badminton1v1.teamSize, 1);
      expect(SportsMatchMode.badminton2v2.teamSize, 2);
      expect(SportsMatchMode.tableTennis1v1.teamSize, 1);
      expect(SportsMatchMode.sepakTakraw3v3.teamSize, 3);

      for (final mode in SportsMatchMode.values) {
        final positions = <Offset>[];
        for (var team = 0; team < 2; team++) {
          for (var i = 0; i < mode.teamSize; i++) {
            final home = sportsSlotHomePosition(
              mode: mode,
              team: team,
              slotIndex: i,
            );
            for (final prev in positions) {
              expect(
                (home - prev).distance,
                greaterThanOrEqualTo(42.0),
                reason: '${mode.label} slots overlapped: $home vs $prev',
              );
            }
            positions.add(home);
          }
        }
        expect(positions.length, mode.maxPlayers);
      }

      // 2. Host a Sepak Takraw 3v3 match -> verify court is LOCKED to outsiders!
      final hostMatch = sports.hostMatch(
        mode: SportsMatchMode.sepakTakraw3v3,
        hostUserId: '2024-00101',
        hostNickname: 'Juan_G11',
        hostLook: const LobbyAvatarLook(isPreset: true, presetName: 'Alex'),
      );
      expect(hostMatch, isNotNull);
      expect(sports.isCourtOccupied(PlayerSportActivity.sepakTakraw), isTrue);
      expect(
        sports.isCourtLockedForUser(
          PlayerSportActivity.sepakTakraw,
          '2024-00999',
        ),
        isTrue,
      );
      expect(
        sports.isCourtLockedForUser(
          PlayerSportActivity.sepakTakraw,
          '2024-00101',
        ),
        isFalse,
      );
      expect(
        sports.lockedCourtSolidsForUser('2024-00999').length,
        1,
      );
      expect(
        sports.lockedCourtSolidsForUser('2024-00101'),
        isEmpty,
      );

      // 3. P2P Invite to Play -> classmate accepts -> assigned cleanly to Team B!
      sports.sendInvite(targetUserId: '2024-00202');
      expect(
        sentPackets.any((p) => p['type'] == 'sport_invite'),
        isTrue,
      );
      sports.handleIncomingSportsPacket(<String, dynamic>{
        'type': 'sport_invite_reply',
        'matchId': hostMatch!.matchId,
        'mode': SportsMatchMode.sepakTakraw3v3.name,
        'accepted': true,
        'userId': '2024-00202',
        'nickname': 'Maria_G12',
        'look': 'preset:Amelia',
      });
      expect(hostMatch.containsUser('2024-00202'), isTrue);
      expect(hostMatch.slotForUser('2024-00202')!.team, 1);

      // 4. Start Match (fills remaining 4 slots with Campus Bots -> 6 players total!) & step through Enemy VS Intro + Countdown + 2.5D physics!
      sports.startHostedMatch(fillEmptyWithBots: true);
      expect(hostMatch.players.every((p) => p.isOccupied), isTrue);
      expect(hostMatch.players.length, 6);
      expect(hostMatch.phase, SportsMatchPhase.intro);
      for (var i = 0; i < 85; i++) {
        sports.tick(0.04, localMoveInput: const Offset(0.5, 0.2));
      }
      expect(hostMatch.phase, SportsMatchPhase.playing);
      expect(hostMatch.ballTrail, isNotEmpty);

      // Trigger local power spike/kick & verify jump elevation + swing animation
      sports.triggerLocalSwing(isPower: true);
      expect(sports.localPlayerSlot!.swingTimer, greaterThan(0.5));
      expect(sports.localPlayerSlot!.jumpVz, greaterThan(100.0));

      // Leave match cleanly releases court lock!
      sports.leaveCurrentMatch();
      expect(sports.isCourtOccupied(PlayerSportActivity.sepakTakraw), isFalse);

      // 5. Simulate another group occupying Badminton -> verify modal disables Badminton cards & lets student pick Table Tennis 1v1!
      sports.handleIncomingSportsPacket(<String, dynamic>{
        'type': 'sport_match_state',
        'matchId': 'remote_badm_1',
        'mode': SportsMatchMode.badminton2v2.name,
        'hostId': '2024-00777',
        'hostName': 'KuyaRico',
        'phase': SportsMatchPhase.playing.name,
        'sA': 3,
        'sB': 2,
        'pl': const [],
      });
      expect(
        sports.isCourtLockedForUser(PlayerSportActivity.badminton, '2024-00101'),
        isTrue,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (ctx) => Scaffold(
              body: ElevatedButton(
                onPressed: () => showSportsMatchSetupModal(
                  context: ctx,
                  localUserId: '2024-00101',
                  localNickname: 'Juan_G11',
                  localLook: const LobbyAvatarLook(),
                ),
                child: const Text('Open Sports Setup'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open Sports Setup'));
      await tester.pumpAndSettle();
      expect(find.text('Badminton (1v1)'), findsOneWidget);
      expect(find.text('Badminton (2v2)'), findsOneWidget);
      expect(find.text('Table Tennis (1v1)'), findsOneWidget);
      expect(find.text('Sepak Takraw (3v3)'), findsOneWidget);
      expect(find.text('🔒 IN USE'), findsNWidgets(2)); // Both Badminton 1v1 & 2v2 locked!
      expect(tester.takeException(), isNull);
      sports.resetForTesting();
    },
  );

  test(
    'v3.2 Anti-Farm XP Caps, Steep Progressive Level Curve, Teacher Quiz Grading, Treat Expiry & Zero TT Walk-Path Overlap',
    () async {
      SharedPreferences.setMockInitialValues({});
      final service = LobbyDataService.instance;
      await service.init('2026-88001');

      // 1. Steep Progressive Level Curve verification (Lv1->2: 250, Lv2->3: 450, Lv3->4: 750)
      expect(StudentLobbyProgress.xpNeededForLevel(1), 250);
      expect(StudentLobbyProgress.xpNeededForLevel(2), 450);
      expect(StudentLobbyProgress.xpNeededForLevel(3), 750);
      expect(const StudentLobbyProgress(xp: 249).level, 1);
      expect(const StudentLobbyProgress(xp: 250).level, 2);
      expect(const StudentLobbyProgress(xp: 699).level, 2);
      expect(const StudentLobbyProgress(xp: 700).level, 3);
      expect(const StudentLobbyProgress(xp: 1450).level, 4);

      // 2. Wrong Teacher Quiz choice ALWAYS gives 0 XP and locks cooldown!
      final q = service.pickRandomQuestionForSmallChest('small_chest_1');
      final wrongIdx = (q.correctIndex + 1) % q.options.length;
      final xpBeforeWrong = service.progress.xp;
      final wasCorrect = await service.submitSmallChestQuizAnswer(
        smallChestId: 'small_chest_1',
        question: q,
        selectedIndex: wrongIdx,
      );
      expect(wasCorrect, isFalse);
      expect(service.lastAwardedQuizXp, 0);
      expect(service.progress.xp, xpBeforeWrong);

      // 3. Anti-Farm Daily Teacher Quiz Cap (45 XP/day max = 3 x 15 XP)
      var totalQuizXp = 0;
      for (var i = 2; i <= 6; i++) {
        final chestId = 'small_chest_$i';
        final mq = service.pickRandomQuestionForSmallChest(chestId);
        final ok = await service.submitSmallChestQuizAnswer(
          smallChestId: chestId,
          question: mq,
          selectedIndex: mq.correctIndex,
        );
        expect(ok, isTrue);
        totalQuizXp += service.lastAwardedQuizXp;
      }
      expect(totalQuizXp, LobbyDataService.kDailyQuizXpCap);

      // 4. Strictly 0 XP awarded for casual sports matches!
      final xpBeforeSports = service.progress.xp;
      final t0 = DateTime.now().millisecondsSinceEpoch;
      final s1 = await service.awardSportsMatchXp(xp: 8, nowMs: t0);
      expect(s1.xpGranted, 0);
      expect(s1.capReason, isNotNull);
      expect(service.progress.xp, xpBeforeSports);

      // 5. Food/Drink Treat visibly expires & clears over time
      final bought = await service.purchaseCampusTreat(
        treatId: 'hotdog_stick',
        xpCost: 5,
        durationMs: 60 * 1000,
      );
      expect(bought, isTrue);
      expect(service.progress.hasActiveTreat, isTrue);
      expect(service.progress.treatRemainingFraction, greaterThan(0.5));

      // 6. Zero Walk-Path overlap with enlarged HD Top-Right Table Tennis Table & all 3 Sports Complex courts!
      final sportsPaths = walkPathsForRoom(LobbyRoomId.sportsComplex);
      const ttTable = Rect.fromLTWH(916, 224, 224, 160);
      final ttCourt = sportsCourtBoundsFor(PlayerSportActivity.tableTennis);
      final sepakCourt = sportsCourtBoundsFor(PlayerSportActivity.sepakTakraw);
      final badmCourt = sportsCourtBoundsFor(PlayerSportActivity.badminton);
      for (final seg in sportsPaths) {
        expect(seg.rect.overlaps(ttTable), isFalse);
        expect(seg.rect.overlaps(ttCourt), isFalse);
        expect(seg.rect.overlaps(sepakCourt), isFalse);
        expect(seg.rect.overlaps(badmCourt), isFalse);
      }
    },
  );

  testWidgets(
    'Virtual School Lobby v3.3: Relocated Table Tennis, Zero Sports XP, Local Wi-Fi LAN + Online Switch, Unity+PixelFX Skills/Dash & PixelFX Sports Gear Shop',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final service = LobbyDataService.instance;
      await service.init('2026-99003');
      final sports = LobbySportsMatchService.instance;
      sports.resetForTesting();

      // 1. Enlarged HD Table Tennis sits cleanly in Top-Right Wing (`768, 160, 520, 292`) strictly ABOVE the East Door horizontal path (`y=476..536`)!
      final ttCourt = sportsCourtBoundsFor(PlayerSportActivity.tableTennis);
      expect(ttCourt, const Rect.fromLTWH(768, 160, 520, 292));
      for (final seg in walkPathsForRoom(LobbyRoomId.sportsComplex)) {
        expect(
          seg.rect.overlaps(ttCourt.inflate(10.0)),
          isFalse,
          reason: 'Path ${seg.rect} must keep >=10px clear margin from enlarged HD Table Tennis court $ttCourt',
        );
      }

      // 2. PixelFX Sports Gear Shop: 12 items (4 Badminton Rackets, 4 Table Tennis Paddles, 4 Sepak Boots),
      //    purchase & equip persists cleanly and merges across cloud payloads!
      expect(kSportsGearCatalog.length, 12);
      expect(sportsGearForCategory('sport_badminton').length, 4);
      expect(sportsGearForCategory('sport_table_tennis').length, 4);
      expect(sportsGearForCategory('sport_sepak_takraw').length, 4);

      final shop = LobbyShopService.instance;
      final jadeRacket = shop
          .itemsForCategory('sport_badminton')
          .firstWhere((i) => i.partId == 'badm_emerald_wind');
      expect(jadeRacket.isSportsGear, isTrue);
      expect(jadeRacket.xpCost, 80);

      // Give student enough XP across two daily dungeon buckets to unlock & equip Zephyr Jade Racket (80 XP)
      final day1Ms = DateTime.now().millisecondsSinceEpoch;
      await service.awardDungeonXp(60, nowMs: day1Ms);
      await service.awardDungeonXp(60, nowMs: day1Ms + 86400000);
      final purchased = await service.purchaseShopCosmetic(
        itemKey: jadeRacket.itemKey,
        costXp: jadeRacket.xpCost,
      );
      expect(purchased, isTrue);
      final updatedGear = shop.applyItemToSportsGear(
        service.progress.sportsGear,
        jadeRacket,
      );
      await service.updateSportsGear(updatedGear);
      expect(service.progress.sportsGear.badmintonGearId, 'badm_emerald_wind');

      // Verify Shop Modal renders the 3rd "🏸 Sports" tab cleanly with PixelFX thumbnails!
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (ctx) => Scaffold(
              body: ElevatedButton(
                onPressed: () => showCampusShopModal(
                  context: ctx,
                  currentLook: const LobbyAvatarLook(),
                  isFaculty: false,
                  initialCategory: 'sport_badminton',
                  studentId: '2026-99003',
                  studentName: 'Kiko',
                ),
                child: const Text('Open Gear Shop'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open Gear Shop'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.textContaining('Zephyr Jade Racket'), findsOneWidget);
      expect(tester.takeException(), isNull);
      Navigator.of(tester.element(find.textContaining('Zephyr Jade Racket'))).pop();
      await tester.pumpAndSettle();

      // 3. Unity + PixelFX Tactical Skills & Quick-Step Dash (Badminton Net Drop, Table Tennis Curve Spin, Sepak Dive Save!)
      final ttMatch = sports.hostMatch(
        mode: SportsMatchMode.tableTennis1v1,
        hostUserId: '2026-99003',
        hostNickname: 'Kiko',
        hostLook: const LobbyAvatarLook(),
        connectionMode: SportsConnectionMode.localWifiLan,
        startLanSocket: false,
      );
      expect(ttMatch, isNotNull);
      expect(ttMatch!.connectionMode, SportsConnectionMode.localWifiLan);
      sports.startHostedMatch(fillEmptyWithBots: true);
      expect(ttMatch.phase, SportsMatchPhase.intro);
      expect(ttMatch.introTimer, greaterThan(1.5));
      for (var i = 0; i < 85; i++) {
        sports.tick(0.04, localMoveInput: Offset.zero);
      }
      expect(ttMatch.phase, SportsMatchPhase.playing);

      // Verify Jump Ring VFX + Fireball Smash on Power Shot!
      final mySlot = sports.localPlayerSlot!;
      ttMatch.ballPos = mySlot.pos + const Offset(16, 0);
      ttMatch.ballVel = const Offset(-80, 0);
      ttMatch.ballZ = 24.0;
      ttMatch.lastTouchTeam = 1;
      sports.triggerLocalSkill(
        skill: SportsSkillType.power,
        aimInput: const Offset(0.0, 0.4),
      );
      expect(mySlot.jumpVz, greaterThan(100.0));
      expect(ttMatch.ballIsPowerShot, isTrue);
      expect(
        ttMatch.vfxList.any((v) => v.kind == SportsVfxKind.jumpRing),
        isTrue,
      );

      // Tick past cooldown & fire Table Tennis CURVE SPIN special!
      for (var i = 0; i < 12; i++) {
        sports.tick(0.04, localMoveInput: Offset.zero);
      }
      ttMatch.ballPos = mySlot.pos + const Offset(16, 0);
      ttMatch.ballVel = const Offset(-80, 0);
      ttMatch.ballZ = 24.0;
      ttMatch.lastTouchTeam = 1;
      sports.triggerLocalSkill(
        skill: SportsSkillType.special,
        aimInput: const Offset(0.0, 0.8),
      );
      expect(mySlot.specialCooldown, greaterThan(2.0));
      expect(ttMatch.ballIsSpecialShot, isTrue);
      expect(ttMatch.ballCurveAy.abs(), greaterThan(100.0));

      // Trigger Quick-Step Dash & verify dash burst velocity + cooldown!
      sports.triggerLocalDash(const Offset(0.0, -1.0));
      expect(mySlot.dashCooldown, greaterThan(1.0));
      expect(mySlot.dashTimer, greaterThan(0.1));

      sports.leaveCurrentMatch();

      // 3b. Verify Animated VS Enemy Intro Overlay renders cleanly in BOTH Portrait & compact Landscape with 1-tap Skip!
      final sepakIntroMatch = sports.hostMatch(
        mode: SportsMatchMode.sepakTakraw3v3,
        hostUserId: '2026-99003',
        hostNickname: 'Kiko',
        hostLook: const LobbyAvatarLook(),
        connectionMode: SportsConnectionMode.localWifiLan,
        startLanSocket: false,
      )!;
      sports.startHostedMatch(fillEmptyWithBots: true);
      expect(sepakIntroMatch.phase, SportsMatchPhase.intro);
      var skippedIntro = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 720,
              height: 310,
              child: SportsEnemyIntroOverlay(
                match: sepakIntroMatch,
                localTeam: 0,
                onSkip: () {
                  skippedIntro = true;
                  sports.skipIntro();
                },
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('sports_enemy_intro_overlay')), findsOneWidget);
      expect(find.text('VS'), findsOneWidget);
      expect(find.textContaining('CHALLENGERS'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('sports_skip_intro_button')));
      await tester.pump();
      expect(skippedIntro, isTrue);
      expect(sepakIntroMatch.phase, SportsMatchPhase.countdown);
      expect(tester.takeException(), isNull);
      sports.leaveCurrentMatch();

      // 4. Local Wi-Fi / Hotspot LAN Discovery Beacon + Online Multiplayer Tab Switch inside Sports Setup Modal!
      LobbySportsLanService.instance.injectTestBeacon(
        LanSportsHostBeacon(
          matchId: 'lan_host_test_1',
          modeName: SportsMatchMode.badminton2v2.name,
          hostUserId: '2026-55555',
          hostNickname: 'HostCarlo',
          hostIp: '192.168.43.1',
          hostPort: 45822,
          humanCount: 1,
          maxPlayers: 4,
          lastSeenMs: DateTime.now().millisecondsSinceEpoch,
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (ctx) => Scaffold(
              body: ElevatedButton(
                onPressed: () => showSportsMatchSetupModal(
                  context: ctx,
                  localUserId: '2026-99003',
                  localNickname: 'Kiko',
                  localLook: const LobbyAvatarLook(),
                ),
                child: const Text('Open LAN Setup'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open LAN Setup'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byKey(const ValueKey('sports_mode_lan_tab')), findsOneWidget);
      expect(find.byKey(const ValueKey('sports_mode_online_tab')), findsOneWidget);
      expect(find.textContaining('SAME Wi-Fi or Mobile Hotspot'), findsOneWidget);
      expect(find.textContaining('HostCarlo'), findsOneWidget);
      expect(find.text('Join LAN'), findsOneWidget);

      // Switch to Online Multiplayer tab!
      await tester.tap(find.byKey(const ValueKey('sports_mode_online_tab')));
      await tester.pump();
      expect(find.textContaining('different networks'), findsOneWidget);
      expect(tester.takeException(), isNull);

      Navigator.of(tester.element(find.byKey(const ValueKey('sports_mode_online_tab')))).pop();
      await tester.pumpAndSettle();
      sports.resetForTesting();
    },
  );

  testWidgets(
    'Story Mode Overhaul: 3x Maps, Anti-Exploit Trials, Puzzles, Cloud Merge, Characters Sprites & Narrative Engine',
    (WidgetTester tester) async {
      // 1. Verify 3x Expanded Chamber Dimensions & Zero Structural Map Errors
      expect(lookupDungeonChamber('act1_c1_shore').cols, greaterThanOrEqualTo(180));
      expect(lookupDungeonChamber('act2_c2_belltower').cols, greaterThanOrEqualTo(200));
      expect(lookupDungeonChamber('act3_c3_sanctuary').cols, greaterThanOrEqualTo(120));
      expect(lookupDungeonChamber('act5_c4_mateo_bunker').cols, greaterThanOrEqualTo(210));
      expect(lookupDungeonChamber('act7_c5_boss_sovereign').cols, greaterThanOrEqualTo(140));
      expect(validateAllDungeonMaps(), isEmpty);

      // 2. Verify Anti-Exploit Bench Mastery Trials (1st solve grants Shards/XP; 2nd solve grants 0!)
      const baseProg = DungeonProgressSave(archipelagoShards: 10);
      final q0 = kDungeonMasteryTrials.first;
      final firstTry = DungeonBenchLogic.applyMasteryTrialAnswer(
        progress: baseProg,
        question: q0,
        selectedIndex: q0.correctIndex,
      );
      expect(firstTry.success, isTrue);
      expect(firstTry.xpAwarded, 50);
      expect(firstTry.progress.archipelagoShards, 45);
      expect(firstTry.progress.completedMasteryTrialIds, contains(q0.id));

      final repeatTry = DungeonBenchLogic.applyMasteryTrialAnswer(
        progress: firstTry.progress,
        question: q0,
        selectedIndex: q0.correctIndex,
      );
      expect(repeatTry.success, isTrue);
      expect(repeatTry.xpAwarded, 0);
      expect(repeatTry.progress.archipelagoShards, 45);
      expect(repeatTry.message, contains('Review Mode'));

      // Deterministic choice shuffling keeps exact index permutation
      final perm = dungeonShuffledChoiceIndices(q0.id, q0.choices.length);
      expect(perm.length, q0.choices.length);
      expect(perm.toSet().length, q0.choices.length);

      // 3. Verify New Puzzles: Push Block -> Pressure Plate -> Plate Gate, Timed Bell -> Timed Gate, Waystone
      final puzzleSpec = DungeonChamberSpec(
        id: 'test_puzzle_room',
        actNumber: 1,
        title: 'Puzzle Test Chamber',
        subtitle: 'Unit Test',
        asciiGrid: const <String>[
          '##################',
          '#................#',
          '#................#',
          '#...W..@._&..!.%.#',
          '##################',
        ],
        defaultSpawnCol: 2,
        defaultSpawnRow: 3,
      );
      final pChamber = DungeonChamberRuntime(puzzleSpec);
      final phys = DungeonPhysicsEngine();
      final combat = DungeonCombatEngine();

      // Plate Gate '&' starts solid; Timed Gate '%' starts solid
      expect(pChamber.isSolidAt(10, 3), isTrue);
      expect(pChamber.isSolidAt(15, 3), isTrue);
      expect(pChamber.pushBlocks.length, 1);

      // Walk through Waystone 'W' (col 4) -> lights up!
      final pHero = DungeonPlayerPhysicsState(
        x: 3.5 * kDungeonTileSize,
        y: 4 * kDungeonTileSize - 15.0,
        isGrounded: true,
      );
      final wsEvents = phys.step(
        dt: 1.0 / 60.0,
        player: pHero,
        chamber: pChamber,
        input: const DungeonPlayerInput(moveX: 1.0),
      );
      expect(pChamber.activatedWaystones.isNotEmpty, isTrue);
      expect(
        wsEvents.any((e) => e.kind == DungeonPhysicsEventKind.waystoneLit),
        isTrue,
      );

      // Push block onto Pressure Plate '_' (col 9) -> unlocks Plate Gate '&' (col 10)!
      pChamber.pushBlocks.first.x = 9 * kDungeonTileSize;
      final plateEvents = phys.step(
        dt: 1.0 / 60.0,
        player: pHero,
        chamber: pChamber,
        input: const DungeonPlayerInput(),
      );
      expect(pChamber.plateGateUnlocked, isTrue);
      expect(pChamber.isSolidAt(10, 3), isFalse);
      expect(
        plateEvents.any((e) => e.kind == DungeonPhysicsEventKind.plateGateUnlocked),
        isTrue,
      );

      // Strike Timed Brass Bell '!' (col 13) -> opens Timed Gate '%' (col 15) for 11s!
      pHero.x = 12 * kDungeonTileSize;
      pHero.facing = 1;
      final bellEvents = combat.step(
        dt: 1.0 / 60.0,
        player: pHero,
        chamber: pChamber,
        input: const DungeonPlayerInput(slashJustPressed: true),
        progress: const DungeonProgressSave(),
        physicsEngine: phys,
      );
      expect(pChamber.timedGateTimer, greaterThan(10.0));
      expect(pChamber.isSolidAt(15, 3), isFalse);
      expect(
        bellEvents.any((e) => e.kind == DungeonCombatEventKind.timedGateOpened),
        isTrue,
      );

      // 4. Verify Cloud Save Merge preserves cloud checkpoint, loadout & mission kills when cloud wins
      const localSave = DungeonProgressSave(
        checkpointChamberId: 'act1_c1_shore',
        checkpointCol: 4,
        checkpointRow: 25,
        activeSkill: DungeonSilkSkillId.sanduguanThread,
        actMissionKills: <int, int>{1: 2},
      );
      const cloudSave = DungeonProgressSave(
        checkpointChamberId: 'act5_c3_sanctuary',
        checkpointCol: 54,
        checkpointRow: 21,
        unlockedSkills: <DungeonSilkSkillId>{
          DungeonSilkSkillId.sanduguanThread,
          DungeonSilkSkillId.silkBind,
          DungeonSilkSkillId.habeasAegis,
        },
        activeSkill: DungeonSilkSkillId.habeasAegis,
        completedMasteryTrialIds: <String>{'trial_1'},
        actMissionKills: <int, int>{1: 4, 5: 3},
      );
      final mergedCloud = localSave.mergeWith(cloudSave, preferOtherSnapshot: true);
      expect(mergedCloud.checkpointChamberId, 'act5_c3_sanctuary');
      expect(mergedCloud.activeSkill, DungeonSilkSkillId.habeasAegis);
      expect(mergedCloud.completedMasteryTrialIds, contains('trial_1'));
      expect(mergedCloud.actMissionKills[1], 4);
      expect(mergedCloud.actMissionKills[5], 3);

      // 5. Verify Narrative Engine & Cutscene / Story Journal Widgets
      expect(kDungeonStoryScenes.length, greaterThanOrEqualTo(18));
      final prologue = storySceneById('story_prologue');
      expect(prologue, isNotNull);
      var sceneFinished = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DungeonStoryOverlayModal(
              scene: prologue!,
              onComplete: () => sceneFinished = true,
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.textContaining('SKIP'), findsOneWidget);
      await tester.tap(find.textContaining('SKIP'));
      await tester.pump();
      expect(sceneFinished, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Story Mode Wave 2: 12 PixelFX Sheets, Realistic Physics, 6 Weapons, 4 Progressive Skills, 5 Traps, 32 Era Props, 20% Death Penalty, Pooled VFX & Sovereign HUD',
    (WidgetTester tester) async {
      // 1. All 12 new pixelfx VFX sheets registered cleanly (total 57 specs)
      expect(DungeonPixelfxSheetCache.kSpecs.length, 57);
      for (final key in const <String>[
        'explosion_cannon',
        'smoke_blink',
        'aura_rally',
        'slam_quake',
        'waystone_beam',
        'rune_unlock',
        'ambush_seal',
        'boss_phase',
        'torch_flame',
        'pickup_glint',
        'trap_flame_vent',
        'arrow_burst',
      ]) {
        final spec = DungeonPixelfxSheetCache.kSpecs[key];
        expect(spec, isNotNull, reason: 'Missing pixelfx spec $key');
        expect(spec!.frames, greaterThanOrEqualTo(10));
      }

      // 2. Permanent 20% Commodity Loss on Death (Shards & Elixirs reduced, Weapons/Charms/Seals/Skills safe!)
      const richSave = DungeonProgressSave(
        archipelagoShards: 125,
        elixirCount: 5,
        heroLevel: 5,
        unlockedWeaponIds: <String>{'kris_needle', 'kampilan_greatsword'},
        equippedWeaponId: 'kampilan_greatsword',
        defeatedBossIds: <String>{'boss_datu_makisig'},
      );
      final penalty = richSave.applyDeathCommodityPenalty();
      expect(penalty.lostShards, 25); // ceil(125 * 0.20)
      expect(penalty.lostElixirs, 1); // ceil(5 * 0.20)
      expect(penalty.progress.archipelagoShards, 100);
      expect(penalty.progress.elixirCount, 4);
      expect(penalty.progress.heroLevel, 5);
      expect(penalty.progress.equippedWeaponId, 'kampilan_greatsword');
      expect(penalty.progress.defeatedBossIds, contains('boss_datu_makisig'));
      // Zero commodities stay cleanly at 0
      final zeroPenalty =
          const DungeonProgressSave(archipelagoShards: 0, elixirCount: 0)
              .applyDeathCommodityPenalty();
      expect(zeroPenalty.lostShards, 0);
      expect(zeroPenalty.lostElixirs, 0);

      // 3. 6 Purchasable & Swappable Filipino Historical Weapons + Armory Shop + Combat Wiring
      expect(kDungeonWeaponCatalog.length, 6);
      const weaponProg = DungeonProgressSave(archipelagoShards: 300);
      final buyBow = DungeonBenchLogic.buyOrEquipWeapon(weaponProg, 'pana_war_bow');
      expect(buyBow.success, isTrue);
      expect(buyBow.progress.equippedWeaponId, 'pana_war_bow');
      expect(buyBow.progress.unlockedWeaponIds, contains('pana_war_bow'));
      expect(buyBow.progress.archipelagoShards, 300 - weaponSpecById('pana_war_bow').shardCost);
      // JSON round-trip preserves Hero Level, XP & Weapons!
      final roundTrip = DungeonProgressSave.fromJson(buyBow.progress.toJson());
      expect(roundTrip.equippedWeaponId, 'pana_war_bow');
      expect(roundTrip.unlockedWeaponIds, contains('pana_war_bow'));

      // Pana War Bow fires piercing war_arrow_ projectile on SLASH!
      const flatArena = DungeonChamberSpec(
        id: 'test_w2_combat',
        actNumber: 3,
        title: 'Wave 2 Combat Test',
        subtitle: 'Weapons & Skills',
        asciiGrid: <String>[
          '########################',
          '#......................#',
          '#......................#',
          '#......................#',
          '#......................#',
          '########################',
        ],
        defaultSpawnCol: 2,
        defaultSpawnRow: 4,
      );
      final cChamber = DungeonChamberRuntime(flatArena);
      final phys = DungeonPhysicsEngine();
      final combat = DungeonCombatEngine();
      final hero = DungeonPlayerPhysicsState(
        x: 3 * kDungeonTileSize,
        y: 5 * kDungeonTileSize - 15.0,
        facing: 1,
        isGrounded: true,
      );
      combat.step(
        dt: 1 / 60,
        player: hero,
        chamber: cChamber,
        input: const DungeonPlayerInput(slashJustPressed: true),
        progress: buyBow.progress,
        physicsEngine: phys,
      );
      expect(
        combat.projectiles.any((p) => p.id.startsWith('war_arrow_') && p.isPlayerOwned),
        isTrue,
      );

      // 4. Hero Leveling & 4 Progressive Character Skills (Double Jump Lv2, Jump Dash Lv3, Hook Attack Lv4, Jump Meteor Landing Lv5)
      expect(kDungeonCharacterSkills.length, 4);
      const lvProg = DungeonProgressSave(heroLevel: 1, heroXp: 0);
      expect(lvProg.hasCharacterSkill(DungeonCharacterSkillId.doubleJump), isFalse);
      final lv2 = lvProg.grantHeroXp(150);
      expect(lv2.leveledUp, isTrue);
      expect(lv2.progress.heroLevel, greaterThanOrEqualTo(2));
      expect(lv2.progress.hasCharacterSkill(DungeonCharacterSkillId.doubleJump), isTrue);
      final lv5 = lvProg.grantHeroXp(2000);
      expect(lv5.progress.heroLevel, greaterThanOrEqualTo(5));
      for (final id in DungeonCharacterSkillId.values) {
        expect(lv5.progress.hasCharacterSkill(id), isTrue);
      }

      // Hook Attack (Lv4) latches onto an enemy and delivers 1.4x Hook Strike!
      final hookTarget = _MockCombatTarget(
        id: 'hook_foe',
        hitbox: Rect.fromLTWH(7 * kDungeonTileSize, 4 * kDungeonTileSize, 16, 16),
        hp: 100,
      );
      final hookHero = DungeonPlayerPhysicsState(
        x: 3 * kDungeonTileSize,
        y: 5 * kDungeonTileSize - 15.0,
        facing: 1,
        isGrounded: true,
      );
      final hookStartEvs = combat.step(
        dt: 1 / 60,
        player: hookHero,
        chamber: cChamber,
        input: const DungeonPlayerInput(grappleJustPressed: true),
        progress: lv5.progress,
        physicsEngine: phys,
        targets: <DungeonCombatTarget>[hookTarget],
      );
      expect(hookHero.hookAttackActive, isTrue);
      expect(hookStartEvs, isNotEmpty);

      // Jump Meteor Landing (Lv5): Down + Dash mid-air -> meteorDiveActive -> meteorLanded AoE!
      final meteorHero = DungeonPlayerPhysicsState(
        x: 5 * kDungeonTileSize,
        y: 2 * kDungeonTileSize,
        facing: 1,
        isGrounded: false,
      );
      phys.step(
        dt: 1 / 60,
        player: meteorHero,
        chamber: cChamber,
        input: const DungeonPlayerInput(moveY: 1.0, dashJustPressed: true),
        hasMeteorLandingSkill: true,
      );
      expect(meteorHero.meteorDiveActive, isTrue);
      var sawMeteorLanded = false;
      for (var i = 0; i < 40; i++) {
        final evs = phys.step(
          dt: 1 / 60,
          player: meteorHero,
          chamber: cChamber,
          input: const DungeonPlayerInput(),
          hasMeteorLandingSkill: true,
        );
        if (evs.any((e) => e.kind == DungeonPhysicsEventKind.meteorLanded)) {
          sawMeteorLanded = true;
          break;
        }
      }
      expect(sawMeteorLanded, isTrue);

      // 5. All 5 Environmental Trap Types & 32 Non-Moving Era World Props Validated Across All 35 Chambers!
      expect(validateAllDungeonMaps(), isEmpty);
      final act1Shore = lookupDungeonChamber('act1_c1_shore');
      expect(act1Shore.worldProps, isNotEmpty);
      final act1Runtime = DungeonChamberRuntime(act1Shore);
      expect(act1Runtime.traps, isNotEmpty);

      // Escalating Act Difficulty Multipliers & Anti-Repeat Unpredictable Enemy AI
      expect(
        DungeonEnemyManager.actDifficultySpeedScale(7),
        greaterThan(DungeonEnemyManager.actDifficultySpeedScale(1)),
      );
      expect(
        DungeonEnemyManager.actDifficultyCooldownScale(7),
        lessThan(DungeonEnemyManager.actDifficultyCooldownScale(1)),
      );

      // 6. Pooled Zero-Allocation VFX Engine + Static Terrain Picture Cache + Redesigned Sovereign HUD & Milestone Overlay
      final vfx = DungeonPixelfxVfxManager();
      vfx.spawnCannonExplosion(x: 40, y: 40);
      vfx.spawnBlinkSmoke(x: 50, y: 40);
      vfx.spawnRallyAura(x: 60, y: 40);
      vfx.spawnSlamQuake(x: 70, y: 40);
      vfx.spawnWaystoneBeam(x: 80, y: 40);
      vfx.spawnRuneUnlock(x: 90, y: 40);
      vfx.spawnAmbushSeal(x: 100, y: 40);
      vfx.spawnBossPhaseBurst(x: 110, y: 40);
      vfx.spawnPickupGlint(x: 120, y: 40);
      expect(vfx.activeBurstCount, 9);
      for (var i = 0; i < 60; i++) {
        vfx.step(0.05);
      }
      expect(vfx.activeCount, 0);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                DungeonDiegeticHud(
                  player: hero,
                  progress: lv5.progress.copyWith(
                    archipelagoShards: 220,
                    equippedWeaponId: 'kampilan_greatsword',
                  ),
                  chamber: act1Shore,
                  onOpenMap: () {},
                  onTogglePause: () {},
                  onUseElixir: () {},
                ),
                const DungeonMilestoneBannerOverlay(
                  title: 'LEVEL 5 — JUMP METEOR LANDING!',
                  subtitle: 'Blazing aerial dive slam unlocked!',
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.textContaining('KAMPILAN'), findsOneWidget);
      expect(find.textContaining('LEVEL 5 — JUMP METEOR LANDING!'), findsOneWidget);
      expect(tester.takeException(), isNull);
      DungeonWorldPainter.invalidateStaticChamberCache();

      // 7. Debug Report Story Mode Regression Checks:
      // 7a. MergeWith closes Shard/Elixir duplication & 20% death-penalty bypass!
      const afterSpendLocal = DungeonProgressSave(
        archipelagoShards: 40,
        elixirCount: 1,
        unlockedWeaponIds: <String>{'kris_needle', 'pana_war_bow'},
        equippedWeaponId: 'pana_war_bow',
        discoveredChamberIds: <String>{'act1_c1_shore', 'act1_c2_grotto'},
      );
      const staleCloud = DungeonProgressSave(
        archipelagoShards: 250,
        elixirCount: 5,
        discoveredChamberIds: <String>{'act1_c1_shore', 'act1_c2_grotto'},
      );
      final noDupMerge = afterSpendLocal.mergeWith(staleCloud);
      expect(noDupMerge.archipelagoShards, 40);
      expect(noDupMerge.elixirCount, 1);
      expect(noDupMerge.unlockedWeaponIds, contains('pana_war_bow'));

      // 7b. Hazard respawn cancels active Meteor Dive & Hook Attack!
      const hazardChamberSpec = DungeonChamberSpec(
        id: 'test_hazard_cancel',
        actNumber: 1,
        title: 'Hazard Cancel Test',
        subtitle: 'Debug Report 3.2 & 3.3',
        asciiGrid: <String>[
          '############',
          '#..........#',
          '#...%......#',
          '#MM^^^^^MMM#',
          '############',
        ],
        defaultSpawnCol: 1,
        defaultSpawnRow: 2,
      );
      final hzChamber = DungeonChamberRuntime(hazardChamberSpec);
      final hzHero = DungeonPlayerPhysicsState(
        x: 4 * kDungeonTileSize,
        y: 3 * kDungeonTileSize - 12.0,
      )
        ..lastSafeGroundX = 1 * kDungeonTileSize
        ..lastSafeGroundY = 2 * kDungeonTileSize
        ..meteorDiveActive = true
        ..hookAttackActive = true
        ..hookAttackTargetId = 'dummy_foe';
      phys.step(
        dt: 1 / 60,
        player: hzHero,
        chamber: hzChamber,
        input: const DungeonPlayerInput(),
      );
      expect(hzHero.meteorDiveActive, isFalse);
      expect(hzHero.hookAttackActive, isFalse);
      expect(hzHero.hookAttackTargetId, isNull);

      // 7c. Closing Timed Gate ejects overlapping player so no soft-lock!
      hzChamber.timedGateTimer = 0.01;
      hzHero
        ..x = 4 * kDungeonTileSize
        ..y = 2 * kDungeonTileSize
        ..invulnTimer = 2.0;
      phys.step(
        dt: 0.02,
        player: hzHero,
        chamber: hzChamber,
        input: const DungeonPlayerInput(),
      );
      expect(hzChamber.timedGateTimer, 0.0);
      expect(hzChamber.isSolidAt(4, 2), isTrue);
      // Player hitbox no longer overlaps tile (4,2)
      final closedGateRect = Rect.fromLTWH(
        4 * kDungeonTileSize,
        2 * kDungeonTileSize,
        kDungeonTileSize,
        kDungeonTileSize,
      );
      expect(hzHero.hitbox.overlaps(closedGateRect), isFalse);

      // 7d. Ambush wave respects Act difficulty scaling!
      final ambMgr = DungeonEnemyManager(seed: 42);
      ambMgr.spawnAdditionalWave(
        const <DungeonEnemySpawnSpec>[
          DungeonEnemySpawnSpec(
            spawnId: 'amb_act7',
            archetypeId: 'barangay_scout',
            col: 5,
            row: 4,
          ),
        ],
        actNumber: 7,
      );
      expect(ambMgr.enemies.first.aiActTier, 7);
      expect(
        ambMgr.enemies.first.maxHp,
        greaterThan(kDungeonEnemyArchetypes['barangay_scout']!.maxHp),
      );

      // 7e. Act IV & Act VII post-boss cutscenes exist, heroNickname renders, and Story Journal spoiler-gates late bosses!
      expect(storySceneById('story_post_boss_commonwealth_warden'), isNotNull);
      expect(storySceneById('story_post_boss_sovereign_guardian'), isNotNull);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DungeonStoryJournalView(
              progress: const DungeonProgressSave(),
              currentActNumber: 1,
            ),
          ),
        ),
      );
      await tester.pump();
      final act7Finder =
          find.textContaining('??? — Act 7 Historical Challenger');
      await tester.scrollUntilVisible(
        act7Finder,
        250.0,
        scrollable: find.byType(Scrollable),
      );
      expect(act7Finder, findsOneWidget);
      expect(tester.takeException(), isNull);

      // 7f. Per-Act sprite sheet subsets exist in kSpecs and keep peak VRAM bounded
      expect(
        DungeonPixelfxSheetCache.kCoreVfxKeys
            .every(DungeonPixelfxSheetCache.kSpecs.containsKey),
        isTrue,
      );
      for (var act = 1; act <= 7; act++) {
        final actKeys = DungeonPixelfxSheetCache.characterKeysForAct(act);
        expect(
          actKeys.every(DungeonPixelfxSheetCache.kSpecs.containsKey),
          isTrue,
        );
      }
      expect(
        DungeonPixelfxSheetCache.characterKeysForAct(1),
        contains('char_lapu_lapu_attack'),
      );
      expect(
        DungeonPixelfxSheetCache.characterKeysForAct(1),
        isNot(contains('char_samurai_boss_attack1')),
      );
      expect(
        DungeonPixelfxSheetCache.characterKeysForAct(5),
        contains('char_samurai_boss_attack1'),
      );
    },
  );
}

class _MockCombatTarget implements DungeonCombatTarget {
  @override
  final String id;
  @override
  final Rect hitbox;
  @override
  int hp;
  @override
  final int maxHp;

  _MockCombatTarget({
    required this.id,
    required this.hitbox,
    required this.hp,
  }) : maxHp = hp;

  @override
  bool get isBoss => false;

  @override
  bool get isShieldedFront => false;

  @override
  int get facing => -1;

  @override
  bool get isAlive => hp > 0;

  @override
  int receiveDamage({
    required int amount,
    required double knockbackVx,
    required double knockbackVy,
    required bool isSkillOrCrit,
    required double attackerCenterX,
    required double attackerCenterY,
  }) {
    hp = hp - amount < 0 ? 0 : hp - amount;
    return amount;
  }
}
