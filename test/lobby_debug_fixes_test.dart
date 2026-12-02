import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:student_portal_app/models/portal_models.dart';
import 'package:student_portal_app/school_lobby/account_save_sync_service.dart';
import 'package:student_portal_app/school_lobby/lobby_data_service.dart';
import 'package:student_portal_app/school_lobby/lobby_exam_bank.dart';
import 'package:student_portal_app/school_lobby/lobby_moderation_service.dart';
import 'package:student_portal_app/school_lobby/lobby_presence_service.dart';
import 'package:student_portal_app/school_lobby/lobby_radio_service.dart';
import 'package:student_portal_app/school_lobby/lobby_shop_service.dart';
import 'package:student_portal_app/school_lobby/lobby_sports_engine.dart';
import 'package:student_portal_app/school_lobby/lobby_sports_lan_service.dart';
import 'package:student_portal_app/school_lobby/school_lobby_avatar.dart';
import 'package:student_portal_app/school_lobby/school_lobby_config.dart';
import 'package:student_portal_app/services/session_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    AccountSaveSyncService.instance.resetForTesting();
    LobbyPresenceService.instance.enableNetworkTransport = false;
    LobbyPresenceService.instance.stopPresence();
    LobbySportsMatchService.instance.resetForTesting();
    LobbySportsLanService.instance.resetForTesting();
    LobbyRadioService.instance.resetForTesting();
  });

  test(
    'L-1: Unsynced offline Lobby & Avatar edits are preserved on resume instead of clobbered by same-revision cloud snapshot',
    () async {
      final sync = AccountSaveSyncService.instance;
      const student = UserSession(
        id: '2026-88001',
        name: 'Maria Clara',
        isFaculty: false,
        subjects: <SubjectItem>[],
      );
      await SessionService.instance.saveSession(student);

      String? cloudJson;
      var cloudRev = 0;
      var cloudOnline = true;
      var saveCallCount = 0;

      sync.debugLoadOverride = ({required String userId, required bool isFaculty}) async {
        if (!cloudOnline) {
          return (
            accountDeleted: false,
            revision: 0,
            dataJson: null,
            reachable: false,
          );
        }
        return (
          accountDeleted: false,
          revision: cloudRev,
          dataJson: cloudJson,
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
        saveCallCount++;
        if (!cloudOnline) {
          return (success: false, accountDeleted: false, revision: 0);
        }
        cloudRev = revision;
        cloudJson = dataJson;
        return (success: true, accountDeleted: false, revision: revision);
      };

      // 1. Online initial setup + clean push to cloud (rev 1)
      await LobbyDataService.instance.init(student.id, session: student);
      await AvatarSpriteCache.instance.saveNickname(student.id, 'CloudNick');
      await AvatarSpriteCache.instance.saveLook(
        student.id,
        const LobbyAvatarLook(isPreset: true, presetName: 'Amelia'),
      );
      final initialPush = await sync.pushUnifiedAccountSave(
        userId: student.id,
        session: student,
        allowBeforeHydration: true,
      );
      expect(initialPush, isTrue);
      expect(cloudRev, greaterThanOrEqualTo(1));
      expect(await sync.hasUnsyncedLocalEdits(student.id), isFalse);

      // 2. Student goes OFFLINE and edits Avatar Nickname, Look, & Desk Decor
      cloudOnline = false;
      await AvatarSpriteCache.instance.saveNickname(student.id, 'OfflineHero');
      await AvatarSpriteCache.instance.saveLook(
        student.id,
        const LobbyAvatarLook(isPreset: true, presetName: 'Lucy'),
      );
      await LobbyDataService.instance.awardDungeonXp(45);
      // Allow background failed offline push to settle
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(await sync.hasUnsyncedLocalEdits(student.id), isTrue);

      // 3. App resumes online while Google Sheets still holds the SAME older revision
      cloudOnline = true;
      final savesBeforeResume = saveCallCount;
      final resumed = await sync.hydrateFromGoogleSheets(student);
      expect(resumed.ok, isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 40));

      // Offline edits MUST survive (NOT reverted to 'CloudNick' / 'Amelia') AND auto-push!
      expect(
        await AvatarSpriteCache.instance.loadSavedNickname(
          student.id,
          fallbackName: student.name,
        ),
        'OfflineHero',
      );
      final lookAfterResume = await AvatarSpriteCache.instance.loadSavedLook(
        student.id,
        isFaculty: false,
      );
      expect(lookAfterResume.presetName, 'Lucy');
      expect(LobbyDataService.instance.progress.xp, 45);
      expect(saveCallCount, greaterThan(savesBeforeResume));
      expect(cloudJson, contains('OfflineHero'));
    },
  );

  test(
    'L-2: Presence & Sports packet signatures reject tampering on isFaculty, thought, moderation, and radio fields',
    () async {
      final presence = LobbyPresenceService.instance;
      await presence.startPresence(
        session: const UserSession(
          id: '2026-10001',
          name: 'Local Student',
          isFaculty: false,
          subjects: <SubjectItem>[],
        ),
        nickname: 'LocalStudent',
        look: const LobbyAvatarLook(isPreset: true, presetName: 'Adam'),
        equippedBadgeIcon: null,
        initialRoom: LobbyRoomId.mainLobby,
        initialPos: kPlayerSpawnPoint,
      );

      final validPacket = <String, dynamic>{
        'app': 'mis_shs_lobby_v1',
        'type': 'state',
        'peerKey': '2026-20002_99999',
        'userId': '2026-20002',
        'nickname': 'HonestPeer',
        'isFaculty': false,
        'look': 'preset:Alex',
        'room': 'mainLobby',
        'x': 420,
        'y': 420,
        'thought': 'Ready for review!',
        'desk': 'rest_g11_desk_01',
        'decor': const LobbyTableDecorConfig().encodeCompact(),
        'radioId': 'rg_lofi_study',
        'radioTs': 1700000000000,
        'radioBy': 'HonestPeer',
        'sessionMs': 5000,
        'seq': 1,
      };
      validPacket['sig'] =
          LobbyPresenceService.computePresencePacketSignature(validPacket);
      expect(LobbyPresenceService.verifyPacketSignature(validPacket), isTrue);

      // Tamper with `isFaculty`, `thought`, `mutedRooms`, or `radioId` -> signature MUST fail!
      final spoofedFaculty = Map<String, dynamic>.from(validPacket)
        ..['isFaculty'] = true
        ..['mutedRooms'] = 'mainLobby'
        ..['mutedRoomsTs'] = DateTime.now().millisecondsSinceEpoch;
      expect(
        LobbyPresenceService.verifyPacketSignature(spoofedFaculty),
        isFalse,
      );

      final spoofedThought = Map<String, dynamic>.from(validPacket)
        ..['thought'] = 'Tampered message!';
      expect(
        LobbyPresenceService.verifyPacketSignature(spoofedThought),
        isFalse,
      );

      final spoofedRadio = Map<String, dynamic>.from(validPacket)
        ..['radioId'] = 'rg_classical_reading';
      expect(
        LobbyPresenceService.verifyPacketSignature(spoofedRadio),
        isFalse,
      );

      // Tampered signed packet MUST be dropped by handleIncomingPresencePayload
      presence.handleIncomingPresencePayload(spoofedFaculty);
      expect(presence.allRemotePlayers, isEmpty);
      expect(
        LobbyModerationService.instance.isRoomChatMuted(LobbyRoomId.mainLobby),
        isFalse,
      );

      // Valid signed packet is accepted cleanly
      presence.handleIncomingPresencePayload(validPacket);
      expect(presence.allRemotePlayers.length, 1);
      expect(presence.allRemotePlayers.first.nickname, 'HonestPeer');

      // Sports packet signature verification
      final sportPkt = <String, dynamic>{
        'app': 'mis_shs_lobby_v1',
        'type': 'sport_state',
        'peerKey': '2026-20002_99999',
        'matchId': 'match_badminton1v1_1',
        'mode': 'badminton1v1',
        'sport': 'badminton',
        'hostId': '2026-20002',
        'userId': '2026-20002',
        'ts': 1700000001000,
      };
      sportPkt['sig'] =
          LobbyPresenceService.computeSportsPacketSignature(sportPkt);
      expect(LobbyPresenceService.verifyPacketSignature(sportPkt), isTrue);

      final tamperedSport = Map<String, dynamic>.from(sportPkt)
        ..['hostId'] = 'attacker_999';
      expect(LobbyPresenceService.verifyPacketSignature(tamperedSport), isFalse);
    },
  );

  test(
    'L-3: MQTT topic isolation scopes room traffic & subscribes to Sports topic ONLY in Sports Complex or active match',
    () async {
      final presence = LobbyPresenceService.instance;
      await presence.startPresence(
        session: const UserSession(
          id: '2026-10002',
          name: 'Topic Tester',
          isFaculty: false,
          subjects: <SubjectItem>[],
        ),
        nickname: 'TopicTester',
        look: const LobbyAvatarLook(isPreset: true, presetName: 'Adam'),
        equippedBadgeIcon: null,
        initialRoom: LobbyRoomId.canteen,
        initialPos: kPlayerSpawnPoint,
      );

      // In Canteen: subscribed to campus + canteen ONLY (NOT sports, NOT mainLobby)
      expect(
        presence.activeMqttTopics,
        equals(<String>{
          LobbyPresenceService.kMqttCampusTopic,
          LobbyPresenceService.roomTopicFor(LobbyRoomId.canteen),
        }),
      );
      expect(
        presence.activeMqttTopics.contains(LobbyPresenceService.kMqttSportsTopic),
        isFalse,
      );

      // Walk into Sports Complex: unsubscribes Canteen, subscribes Sports Complex + Sports P2P topic
      presence.updateLocalPlayerState(room: LobbyRoomId.sportsComplex);
      expect(
        presence.activeMqttTopics,
        equals(<String>{
          LobbyPresenceService.kMqttCampusTopic,
          LobbyPresenceService.roomTopicFor(LobbyRoomId.sportsComplex),
          LobbyPresenceService.kMqttSportsTopic,
        }),
      );

      // Leave Sports Complex -> unsubscribes Sports topic immediately!
      presence.updateLocalPlayerState(room: LobbyRoomId.park);
      expect(
        presence.activeMqttTopics.contains(LobbyPresenceService.kMqttSportsTopic),
        isFalse,
      );
      expect(
        presence.activeMqttTopics.contains(
          LobbyPresenceService.roomTopicFor(LobbyRoomId.park),
        ),
        isTrue,
      );

      // Verify static packet routing table
      expect(
        LobbyPresenceService.topicForPacketType(
          'sport_state',
          LobbyRoomId.sportsComplex,
        ),
        LobbyPresenceService.kMqttSportsTopic,
      );
      expect(
        LobbyPresenceService.topicForPacketType('state', LobbyRoomId.canteen),
        LobbyPresenceService.roomTopicFor(LobbyRoomId.canteen),
      );
      expect(
        LobbyPresenceService.topicForPacketType(
          'campus_sync',
          LobbyRoomId.canteen,
        ),
        LobbyPresenceService.kMqttCampusTopic,
      );
      expect(
        LobbyPresenceService.topicForPacketType(
          'room_change',
          LobbyRoomId.park,
        ),
        LobbyPresenceService.kMqttCampusTopic,
      );
    },
  );

  test(
    'L-5: LAN Sports watchdog keeps active peers alive and fires onPeerDisconnected for timed-out clients',
    () {
      final lan = LobbySportsLanService.instance;
      final disconnectedPeers = <String>[];
      lan.onPeerDisconnected = disconnectedPeers.add;

      const baseNow = 1000000;
      lan.injectTestClientPeer(
        ip: '192.168.43.10',
        port: 45822,
        lastSeenMs: baseNow - 3000, // active keepalive
      );
      lan.injectTestClientPeer(
        ip: '192.168.43.11',
        port: 45822,
        lastSeenMs: baseNow - (LobbySportsLanService.kPeerTimeoutMs + 2500), // timed out
      );
      expect(lan.connectedClientCount, 2);

      final dropped = lan.pruneStalePeers(nowMs: baseNow);
      expect(dropped, equals(<String>['192.168.43.11:45822']));
      expect(disconnectedPeers, equals(<String>['192.168.43.11:45822']));
      expect(lan.connectedClientCount, 1);
    },
  );

  test(
    'L-6: Campus Radio stations preserve canonical IDs with genre-matched HTTPS streams (no dronezone/lush mismatches)',
    () {
      final ids = LobbyRadioService.kStations.map((s) => s.id).toSet();
      expect(
        ids,
        containsAll(<String>[
          'rg_lofi_study',
          'rg_manila_opm',
          'rg_cebu_fm',
          'rg_classical_reading',
          'rg_canteen_jazz',
          'rg_anime_synth',
        ]),
      );

      for (final station in LobbyRadioService.kStations) {
        expect(station.streamUrl.startsWith('https://'), isTrue);
        expect(station.fallbackStreamUrls, isNotEmpty);
        for (final fb in station.fallbackStreamUrls) {
          expect(fb.startsWith('https://'), isTrue);
        }
      }

      final classical = LobbyRadioService.kStations
          .firstWhere((s) => s.id == 'rg_classical_reading');
      expect(classical.streamUrl.contains('dronezone'), isFalse);
      expect(classical.streamUrl.contains('rsc_de'), isTrue);

      final acoustic = LobbyRadioService.kStations
          .firstWhere((s) => s.id == 'rg_manila_opm');
      expect(acoustic.streamUrl.contains('lush'), isFalse);

      final campusPop = LobbyRadioService.kStations
          .firstWhere((s) => s.id == 'rg_cebu_fm');
      expect(campusPop.streamUrl.contains('indiepop'), isFalse);
    },
  );

  test(
    'L-7: Exam bank is rebalanced (PHILO >= 20, PGP >= 25) with 100% unique IDs and valid answer indices',
    () {
      final seenIds = <String>{};
      final countsBySubject = <String, int>{};

      for (final q in kAuthenticExamQuestionBank) {
        expect(seenIds.add(q.id), isTrue, reason: 'Duplicate exam ID: ${q.id}');
        expect(q.options.length, 4, reason: 'Question ${q.id} must have 4 options');
        expect(
          q.correctIndex >= 0 && q.correctIndex < q.options.length,
          isTrue,
          reason: 'Out-of-range correctIndex on ${q.id}',
        );
        for (final opt in q.options) {
          expect(opt.trim(), isNotEmpty);
        }
        countsBySubject[q.subject] = (countsBySubject[q.subject] ?? 0) + 1;
      }

      expect(countsBySubject['PHILO'], greaterThanOrEqualTo(20));
      expect(countsBySubject['PGP'], greaterThanOrEqualTo(25));
      expect(kAuthenticExamQuestionBank.length, greaterThanOrEqualTo(190));

      // Verify JSON round-trip sanity on AccountSaveSyncService dirty-flag key
      final sampleEnvelope = jsonEncode(<String, dynamic>{
        'schemaVersion': 2,
        'dirtyKey': AccountSaveSyncService.kAccountDirtyPrefix,
      });
      expect(sampleEnvelope, contains('mis_account_save_dirty_'));
    },
  );
}
