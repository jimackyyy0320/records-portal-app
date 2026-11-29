import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'lobby_agency_agents.dart';
import 'lobby_data_service.dart';
import 'school_lobby_avatar.dart';

part 'school_lobby_campus_map.dart';

/// TinyFloor core tile & character frame constants.
const double kTileSize = 32.0;

/// Expanded 4x Campus World (`48 x 34` tiles = `1536 x 1088` px).
const int kLobbyCols = 48;
const int kLobbyRows = 34;
const double kLobbyWorldWidth = kLobbyCols * kTileSize; // 1536 px
const double kLobbyWorldHeight = kLobbyRows * kTileSize; // 1088 px

const double kPlayerMoveSpeed = 215.0;
const double kPlayerHalfWidth = 11.0;

/// Player default spawn point in the center of the Main School Lobby.
const Offset kPlayerSpawnPoint = Offset(768, 520);

/// The 9 interconnected Campus Rooms of the Walkable Online School (no fast travel):
/// 1. `mainLobby` — Main School Lobby (Spawn • Quest Giver ONLY)
/// 2. `academicHallway` — East Academic Hallway (3 doors: Top G11, Bottom G12, End Faculty)
/// 3. `classroom` — Grade 11 Classroom (G11 Reviewer Chests + 16 Claimable Desks)
/// 4. `grade12Classroom` — Grade 12 Classroom (G12 Reviewer Chests + 16 Claimable Desks)
/// 5. `facultyRoom` — Faculty Office (Subject Teachers & Consultation Lounge)
/// 6. `sportsComplex` — Sports Complex (Sepak Takraw, Badminton, Table Tennis + Benches)
/// 7. `southPromenade` — South Windowed Hallway (Connecting Main Lobby -> Park)
/// 8. `park` — Campus Park (Fountain + Fishes, Swaying Trees, Benches, Hotdog & Palamig)
/// 9. `canteen` — The Cafeteria (Below Park • Buy Foods, Wardrobe Upgrades & Desk Upgrades)
enum LobbyRoomId {
  mainLobby,
  academicHallway,
  classroom,
  grade12Classroom,
  facultyRoom,
  sportsComplex,
  southPromenade,
  park,
  canteen,
}

extension LobbyRoomIdExt on LobbyRoomId {
  bool get isClassroom =>
      this == LobbyRoomId.classroom || this == LobbyRoomId.grade12Classroom;

  int get classroomGradeLevel =>
      this == LobbyRoomId.grade12Classroom ? 12 : 11;

  bool get isOutdoor => this == LobbyRoomId.park;

  String get title {
    switch (this) {
      case LobbyRoomId.mainLobby:
        return 'Main School Lobby';
      case LobbyRoomId.academicHallway:
        return 'Academic Hallway';
      case LobbyRoomId.classroom:
        return 'Grade 11 Classroom';
      case LobbyRoomId.grade12Classroom:
        return 'Grade 12 Classroom';
      case LobbyRoomId.facultyRoom:
        return 'Faculty Office';
      case LobbyRoomId.sportsComplex:
        return 'Sports Complex';
      case LobbyRoomId.southPromenade:
        return 'Park Hallway';
      case LobbyRoomId.park:
        return 'Campus Park';
      case LobbyRoomId.canteen:
        return 'The Cafeteria';
    }
  }

  String get shortLabel {
    switch (this) {
      case LobbyRoomId.mainLobby:
        return 'Main Lobby';
      case LobbyRoomId.academicHallway:
        return 'Hallway';
      case LobbyRoomId.classroom:
        return 'Grade 11';
      case LobbyRoomId.grade12Classroom:
        return 'Grade 12';
      case LobbyRoomId.facultyRoom:
        return 'Faculty Office';
      case LobbyRoomId.sportsComplex:
        return 'Sports Complex';
      case LobbyRoomId.southPromenade:
        return 'Park Hallway';
      case LobbyRoomId.park:
        return 'Park';
      case LobbyRoomId.canteen:
        return 'Cafeteria';
    }
  }

  String get iconEmoji {
    switch (this) {
      case LobbyRoomId.mainLobby:
        return '🏛️';
      case LobbyRoomId.academicHallway:
        return '🚪';
      case LobbyRoomId.classroom:
        return '🏫';
      case LobbyRoomId.grade12Classroom:
        return '🎓';
      case LobbyRoomId.facultyRoom:
        return '📚';
      case LobbyRoomId.sportsComplex:
        return '🏸';
      case LobbyRoomId.southPromenade:
        return '🪟';
      case LobbyRoomId.park:
        return '🌳';
      case LobbyRoomId.canteen:
        return '🍱';
    }
  }

  int get accentColor {
    switch (this) {
      case LobbyRoomId.mainLobby:
        return 0xFFEAB308;
      case LobbyRoomId.academicHallway:
        return 0xFFD97706;
      case LobbyRoomId.classroom:
        return 0xFFF59E0B;
      case LobbyRoomId.grade12Classroom:
        return 0xFF10B981;
      case LobbyRoomId.facultyRoom:
        return 0xFF8B5CF6;
      case LobbyRoomId.sportsComplex:
        return 0xFF0EA5E9;
      case LobbyRoomId.southPromenade:
        return 0xFF14B8A6;
      case LobbyRoomId.park:
        return 0xFF16A34A;
      case LobbyRoomId.canteen:
        return 0xFFF97316;
    }
  }

  Offset get defaultSpawn {
    switch (this) {
      case LobbyRoomId.mainLobby:
        return kPlayerSpawnPoint;
      case LobbyRoomId.academicHallway:
        return const Offset(180, 512);
      case LobbyRoomId.classroom:
        return const Offset(768, 856);
      case LobbyRoomId.grade12Classroom:
        return const Offset(768, 192);
      case LobbyRoomId.facultyRoom:
        return const Offset(260, 512);
      case LobbyRoomId.sportsComplex:
        return const Offset(1320, 512);
      case LobbyRoomId.southPromenade:
        return const Offset(768, 244);
      case LobbyRoomId.park:
        return const Offset(768, 200);
      case LobbyRoomId.canteen:
        return const Offset(768, 200);
    }
  }

  Rect get roomBounds {
    switch (this) {
      case LobbyRoomId.mainLobby:
        return const Rect.fromLTWH(160, 80, 1216, 864);
      case LobbyRoomId.academicHallway:
        return const Rect.fromLTWH(64, 240, 1408, 544);
      case LobbyRoomId.classroom:
        return const Rect.fromLTWH(128, 80, 1280, 880);
      case LobbyRoomId.grade12Classroom:
        return const Rect.fromLTWH(128, 80, 1280, 880);
      case LobbyRoomId.facultyRoom:
        return const Rect.fromLTWH(160, 112, 1216, 800);
      case LobbyRoomId.sportsComplex:
        return const Rect.fromLTWH(96, 80, 1344, 880);
      case LobbyRoomId.southPromenade:
        return const Rect.fromLTWH(512, 144, 512, 720);
      case LobbyRoomId.park:
        return const Rect.fromLTWH(128, 80, 1280, 896);
      case LobbyRoomId.canteen:
        return const Rect.fromLTWH(128, 80, 1280, 880);
    }
  }
}

/// Watchable Sports Complex court animations (avatars rally automatically with 60 FPS visuals).
enum PlayerSportActivity {
  none,
  sepakTakraw,
  badminton,
  tableTennis;

  bool get isPlaying => this != PlayerSportActivity.none;

  String get label {
    switch (this) {
      case PlayerSportActivity.none:
        return 'None';
      case PlayerSportActivity.sepakTakraw:
        return 'Sepak Takraw';
      case PlayerSportActivity.badminton:
        return 'Badminton';
      case PlayerSportActivity.tableTennis:
        return 'Table Tennis';
    }
  }

  String get emoji {
    switch (this) {
      case PlayerSportActivity.none:
        return '';
      case PlayerSportActivity.sepakTakraw:
        return '🏐';
      case PlayerSportActivity.badminton:
        return '🏸';
      case PlayerSportActivity.tableTennis:
        return '🏓';
    }
  }

  static PlayerSportActivity fromWire(String raw) {
    for (final v in PlayerSportActivity.values) {
      if (v.name == raw.trim()) return v;
    }
    return PlayerSportActivity.none;
  }
}

/// Autonomous AI Subject Teacher / Mentor NPC (stationed cleanly inside the Faculty Office —
/// NEVER saturating the Main Lobby!).
class AiSubjectMentorNpc {
  final String id;
  final String name;
  final String subjectCode;
  final String subjectFullTitle;
  final String roleBadge;
  final String presetName;
  final LobbyRoomId primaryRoom;
  final Offset stationPos;
  final List<Offset> patrolWaypoints;
  final int accentColor;
  final String greetingPrompt;
  final List<String> studyThoughts;

  const AiSubjectMentorNpc({
    required this.id,
    required this.name,
    required this.subjectCode,
    required this.subjectFullTitle,
    required this.roleBadge,
    required this.presetName,
    required this.primaryRoom,
    required this.stationPos,
    required this.patrolWaypoints,
    required this.accentColor,
    required this.greetingPrompt,
    required this.studyThoughts,
  });

  String get roleTitle => roleBadge;
  String get fullSubjectTitle => subjectFullTitle;
  String get greeting => greetingPrompt;
}

/// AI Subject Mentors stationed cleanly at separate Faculty Office desks (`>= 340px` apart).
const List<AiSubjectMentorNpc> kAiSubjectMentors = <AiSubjectMentorNpc>[
  AiSubjectMentorNpc(
    id: 'small_chest_1',
    name: 'Guro Lakambini',
    subjectCode: 'PKLP TERM 2',
    subjectFullTitle: 'Pag-aaral ng Kasaysayan at Lipunang Pilipino (PKLP)',
    roleBadge: 'PKLP Mentor',
    presetName: 'Amelia',
    primaryRoom: LobbyRoomId.facultyRoom,
    stationPos: Offset(464, 332),
    patrolWaypoints: [Offset(464, 332), Offset(520, 332)],
    accentColor: 0xFFF97316,
    greetingPrompt:
        'Magandang araw! Ako si Guro Lakambini, ang inyong AI Mentor sa PKLP. Handa ka na ba sa ating pagsusulit?',
    studyThoughts: [
      'Ang kasaysayan ay salamin ng ating lipunan!',
      'Handa ka na ba sa PKLP Daily Exam (+25 XP)?',
    ],
  ),
  AiSubjectMentorNpc(
    id: 'small_chest_2',
    name: 'Atty. Laurel',
    subjectCode: 'PPG',
    subjectFullTitle: 'Philippine Politics and Governance (PPG)',
    roleBadge: 'PPG Mentor',
    presetName: 'Adam',
    primaryRoom: LobbyRoomId.facultyRoom,
    stationPos: Offset(832, 332),
    patrolWaypoints: [Offset(832, 332), Offset(888, 332)],
    accentColor: 0xFFF59E0B,
    greetingPrompt:
        'Good day, future leader! I am Atty. Laurel, your AI Mentor for PPG. Let us test your mastery of State and Governance!',
    studyThoughts: [
      'Remember the 4 elements of a State!',
      'Take your PPG Daily Exam (+25 XP)!',
    ],
  ),
  AiSubjectMentorNpc(
    id: 'small_chest_3',
    name: 'Dr. Jocano',
    subjectCode: 'UCSP',
    subjectFullTitle: 'Understanding Culture, Society and Politics (UCSP)',
    roleBadge: 'UCSP Mentor',
    presetName: 'Bob',
    primaryRoom: LobbyRoomId.facultyRoom,
    stationPos: Offset(464, 664),
    patrolWaypoints: [Offset(464, 664), Offset(520, 664)],
    accentColor: 0xFF10B981,
    greetingPrompt:
        'Welcome, young social scientist! I am Dr. Jocano, your AI Mentor for UCSP. Ready to analyze culture and society?',
    studyThoughts: [
      'Cultural Relativism builds empathy.',
      'Try your daily UCSP Exam Question (+25 XP)!',
    ],
  ),
  AiSubjectMentorNpc(
    id: 'small_chest_8',
    name: 'Dr. Miriam',
    subjectCode: 'PPG',
    subjectFullTitle: 'Philippine Politics and Governance (PPG) & UCSP',
    roleBadge: 'PPG & UCSP Mentor',
    presetName: 'Lucy',
    primaryRoom: LobbyRoomId.facultyRoom,
    stationPos: Offset(832, 664),
    patrolWaypoints: [Offset(832, 664), Offset(888, 664)],
    accentColor: 0xFFA855F7,
    greetingPrompt:
        'Welcome to the Faculty Office! I am Dr. Miriam. Let us sharpen your analytical thinking with an official exam question!',
    studyThoughts: [
      'Legitimacy + Authority = Stable Governance.',
      'Ready for a Faculty Exam Challenge (+25 XP)?',
    ],
  ),
];

AiSubjectMentorNpc? findAiMentorById(String id) {
  for (final m in kAiSubjectMentors) {
    if (m.id == id) return m;
  }
  return null;
}

AiSubjectMentorNpc? findAiSubjectMentor(String id) => findAiMentorById(id);

List<AiSubjectMentorNpc> aiMentorsForRoom(LobbyRoomId room) {
  return kAiSubjectMentors.where((m) => m.primaryRoom == room).toList();
}

/// Group Study Space summary retained for compatibility.
class LobbyGroupStudySpace {
  final String id;
  final String title;
  final String subtitle;
  final LobbyRoomId room;
  final Offset center;
  final List<String> seatSpotIds;
  final int accentColor;

  const LobbyGroupStudySpace({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.room,
    required this.center,
    required this.seatSpotIds,
    required this.accentColor,
  });
}

const List<LobbyGroupStudySpace> kGroupStudySpaces = <LobbyGroupStudySpace>[
  LobbyGroupStudySpace(
    id: 'group_study_main_lobby',
    title: 'Main Lobby Lounge',
    subtitle: 'Relax and chat with classmates on the Lobby sofas.',
    room: LobbyRoomId.mainLobby,
    center: Offset(368, 736),
    seatSpotIds: ['rest_lobby_sofa_1', 'rest_lobby_sofa_2'],
    accentColor: 0xFF10B981,
  ),
  LobbyGroupStudySpace(
    id: 'group_study_park',
    title: 'Park Fountain Benches',
    subtitle: 'Rest beside the fountain and watch the swimming koi fishes.',
    room: LobbyRoomId.park,
    center: Offset(580, 288),
    seatSpotIds: [
      'rest_park_bench_1',
      'rest_park_bench_2',
      'rest_park_bench_3',
      'rest_park_bench_4',
    ],
    accentColor: 0xFF10B981,
  ),
  LobbyGroupStudySpace(
    id: 'group_study_canteen',
    title: 'Cafeteria Dining Hall',
    subtitle: 'Eat snacks and discuss reviewers with classmates.',
    room: LobbyRoomId.canteen,
    center: Offset(474, 534),
    seatSpotIds: [
      'rest_canteen_table_1',
      'rest_canteen_table_2',
      'rest_canteen_table_3',
      'rest_canteen_table_4',
    ],
    accentColor: 0xFFF97316,
  ),
];

LobbyGroupStudySpace groupStudySpaceForRoom(LobbyRoomId room) {
  return kGroupStudySpaces.firstWhere(
    (g) => g.room == room,
    orElse: () => kGroupStudySpaces.first,
  );
}

/// Geometry & metadata for one Personal Student Classroom Desk (Grade 11 or Grade 12).
class ClassroomDeskGeometry {
  final String spotId;
  final int deskNumber;
  final String shortLabel;
  final LobbyRoomId room;
  final Rect deskRect;
  final Offset chairCenter;

  const ClassroomDeskGeometry({
    required this.spotId,
    required this.deskNumber,
    required this.shortLabel,
    this.room = LobbyRoomId.classroom,
    required this.deskRect,
    required this.chairCenter,
  });
}

/// Default starter desk ID for previews when a student has not claimed a classroom desk yet.
const String kLocalPlayerClassroomDeskSpotId = 'rest_g11_desk_01';

List<String> get kClassroomPersonalDeskSpotIds =>
    kClassroomDeskGeometries.map((g) => g.spotId).toList(growable: false);

/// Maps legacy v2 `rest_classroom_r*` desk IDs cleanly into v3 `rest_g11_desk_*` IDs.
String? normalizeLegacyDeskSpotId(String? rawSpotId) {
  final clean = rawSpotId?.trim() ?? '';
  if (clean.isEmpty) return null;
  if (clean.startsWith('rest_g11_desk_') || clean.startsWith('rest_g12_desk_')) {
    return clean;
  }
  const legacyMap = <String, String>{
    'rest_classroom_r1_c1': 'rest_g11_desk_01',
    'rest_classroom_r1_c2': 'rest_g11_desk_02',
    'rest_classroom_r1_c3': 'rest_g11_desk_03',
    'rest_classroom_r1_c4': 'rest_g11_desk_04',
    'rest_classroom_r2_c1': 'rest_g11_desk_05',
    'rest_classroom_r2_c2': 'rest_g11_desk_06',
    'rest_classroom_r2_c3': 'rest_g11_desk_07',
    'rest_classroom_r2_c4': 'rest_g11_desk_08',
    'rest_classroom_r3_c1': 'rest_g11_desk_09',
    'rest_classroom_r3_c4': 'rest_g11_desk_12',
  };
  return legacyMap[clean];
}

ClassroomDeskGeometry? classroomDeskGeometryForSpotId(String? spotId) {
  final norm = normalizeLegacyDeskSpotId(spotId);
  if (norm == null) return null;
  for (final g in kClassroomDeskGeometries) {
    if (g.spotId == norm) return g;
  }
  return null;
}

bool isPersonalClassroomDeskSpot(String spotId) {
  return classroomDeskGeometryForSpotId(spotId) != null;
}

/// Resolves a student's explicitly claimed classroom desk (with legacy migration),
/// or falls back deterministically for preview-only callers.
String assignedClassroomDeskSpotIdForStudent(
  String studentId, {
  String? preferredDeskSpotId,
  bool isLocalPrimaryStudent = false,
  int gradeLevel = 11,
}) {
  final normPref = normalizeLegacyDeskSpotId(preferredDeskSpotId);
  if (normPref != null && isPersonalClassroomDeskSpot(normPref)) {
    return normPref;
  }
  final pool =
      gradeLevel == 12 ? kGrade12DeskGeometries : kGrade11DeskGeometries;
  final clean = studentId.trim();
  if (clean.isEmpty || clean == 'local_player' || isLocalPrimaryStudent) {
    return pool.first.spotId;
  }
  var hash = 0;
  for (final code in clean.codeUnits) {
    hash = (hash * 31 + code) & 0x7fffffff;
  }
  return pool[hash % pool.length].spotId;
}

bool canStudentSitAtSpot({
  required String spotId,
  String studentId = 'local_player',
  String? preferredDeskSpotId,
  required bool isFaculty,
  bool isLocalPrimaryStudent = false,
  bool? isLocalPlayer,
}) {
  if (isFaculty) return true;
  if (!isPersonalClassroomDeskSpot(spotId)) return true;
  final normSpot = normalizeLegacyDeskSpotId(spotId);
  final normPref = normalizeLegacyDeskSpotId(preferredDeskSpotId);
  if (normPref != null) return normSpot == normPref;
  // Unclaimed student may sit at / claim any open desk (owner lock checked separately!)
  final owner = LobbyDataService.instance.claimedDesksBySpotId[normSpot];
  if (owner == null || owner.userId == studentId) return true;
  return false;
}

/// Student Rest States (Sit, Nap, Sleep).
enum PlayerRestState {
  none,
  sitting,
  napping,
  sleeping;

  bool get isResting => this != PlayerRestState.none;

  String get label {
    switch (this) {
      case PlayerRestState.none:
        return 'Standing';
      case PlayerRestState.sitting:
        return 'Sitting';
      case PlayerRestState.napping:
        return 'Napping';
      case PlayerRestState.sleeping:
        return 'Sleeping';
    }
  }

  String get emoji {
    switch (this) {
      case PlayerRestState.none:
        return '🚶';
      case PlayerRestState.sitting:
        return '🪑';
      case PlayerRestState.napping:
        return '😪';
      case PlayerRestState.sleeping:
        return '🛌';
    }
  }
}

enum InteractiveZoneKind {
  questCounter,
  subjectChest,
  smallMysteryChest,
  teacherCorner,
  bulletinBoard,
  studentLounge,
  reviewerTreasureArea,
  doorPortal,
  restSpot,
  peerStudent,
  vendingMachine,
  classroomPodium,
  campusShop,
  radioBase,
  storyBookshelfPortal,
  sportsCourt,
  streetVendorHotdog,
  streetVendorPalamig,
  cafeteriaWardrobe,
  cafeteriaDeskUpgrades,
}

class InteractiveZone {
  final String id;
  final String label;
  final String subtitle;
  final InteractiveZoneKind kind;
  final LobbyRoomId room;
  final double x;
  final double y;
  final double radius;
  final int accentColor;
  final String? subjectChestId;
  final LobbyRoomId? targetRoom;
  final Offset? targetSpawn;
  final String? restSpotId;
  final String? peerStudentId;

  const InteractiveZone({
    required this.id,
    required this.label,
    required this.subtitle,
    required this.kind,
    this.room = LobbyRoomId.mainLobby,
    required this.x,
    required this.y,
    this.radius = 68.0,
    required this.accentColor,
    this.subjectChestId,
    this.targetRoom,
    this.targetSpawn,
    this.restSpotId,
    this.peerStudentId,
  });

  Offset get center => Offset(x, y);
}

class LobbyWalkPathSegment {
  final Rect rect;
  final String style;
  final int borderColor;
  final String? arrowDir;

  const LobbyWalkPathSegment({
    required this.rect,
    this.style = 'paving',
    this.borderColor = 0xFF38BDF8,
    this.arrowDir,
  });
}

class LobbyFloorSignpost {
  final Offset center;
  final String text;
  final int colorValue;

  const LobbyFloorSignpost({
    required this.center,
    required this.text,
    required this.colorValue,
  });
}

class LobbyRestSpot {
  final String id;
  final String label;
  final LobbyRoomId room;
  final double x;
  final double y;
  final AvatarFacing facing;
  final bool canSleepFlat;
  final double? standX;
  final double? standY;
  final double? sortY;

  const LobbyRestSpot({
    required this.id,
    required this.label,
    required this.room,
    required this.x,
    required this.y,
    this.facing = AvatarFacing.down,
    this.canSleepFlat = true,
    this.standX,
    this.standY,
    this.sortY,
  });

  Offset get position => Offset(x, y);

  Offset get standPosition => Offset(
        standX ?? x,
        standY ?? (facing == AvatarFacing.up ? y + 30.0 : y + 32.0),
      );

  double get effectiveSortY => sortY ?? (y + 38.0);
}

class LobbyPeerStudent {
  final String id;
  final String name;
  final String roleTag;
  final String presetName;
  final LobbyRoomId room;
  final double x;
  final double y;
  final AvatarFacing facing;
  final PlayerRestState restState;
  final String defaultThought;
  final List<String> sampleReplies;

  const LobbyPeerStudent({
    required this.id,
    required this.name,
    this.roleTag = 'Student',
    required this.presetName,
    required this.room,
    required this.x,
    required this.y,
    this.facing = AvatarFacing.down,
    this.restState = PlayerRestState.none,
    required this.defaultThought,
    required this.sampleReplies,
  });

  Offset get position => Offset(x, y);
}

class LobbyFurniturePiece {
  final String spriteKey;
  final double x;
  final double y;
  final bool isFloorRug;

  const LobbyFurniturePiece({
    required this.spriteKey,
    required this.x,
    required this.y,
    this.isFloorRug = false,
  });
}

class LobbyNpc {
  final String id;
  final String name;
  final String roleTag;
  final bool isGoldTag;
  final String presetName;
  final LobbyRoomId room;
  final double x;
  final double y;
  final AvatarFacing facing;

  const LobbyNpc({
    required this.id,
    required this.name,
    required this.roleTag,
    required this.isGoldTag,
    required this.presetName,
    this.room = LobbyRoomId.mainLobby,
    required this.x,
    required this.y,
    this.facing = AvatarFacing.down,
  });
}

/// Cleanly stationed, non-overlapping Campus NPCs:
/// - **Main Lobby**: ONLY the Quest Giver (Aiko) — ZERO NPC Teachers!
/// - **Faculty Office**: Sir Jim Mark (+ spaced AI Subject Mentors).
/// - **Campus Park**: Kuya Jun (Hotdog Cart) & Ate Lorna (Palamig Cart).
/// - **The Cafeteria**: Chef Marco (Food Counter), Mina (Wardrobe), Kuya Ben (Desk Upgrades).
const List<LobbyNpc> kLobbyNpcs = <LobbyNpc>[
  LobbyNpc(
    id: 'npc_receptionist',
    name: 'Aiko',
    roleTag: 'Quest Giver',
    isGoldTag: true,
    presetName: 'Amelia',
    room: LobbyRoomId.mainLobby,
    x: 768,
    y: 158,
    facing: AvatarFacing.down,
  ),
  LobbyNpc(
    id: 'npc_teacher',
    name: 'Sir Jim Mark',
    roleTag: 'Faculty Head',
    isGoldTag: true,
    presetName: 'Edward',
    room: LobbyRoomId.facultyRoom,
    x: 1184,
    y: 230,
    facing: AvatarFacing.down,
  ),
  LobbyNpc(
    id: 'npc_hotdog_vendor',
    name: 'Kuya Jun',
    roleTag: 'Hotdog Cart',
    isGoldTag: false,
    presetName: 'Bob',
    room: LobbyRoomId.park,
    x: 348,
    y: 404,
    facing: AvatarFacing.down,
  ),
  LobbyNpc(
    id: 'npc_palamig_vendor',
    name: 'Ate Lorna',
    roleTag: 'Palamig Cart',
    isGoldTag: false,
    presetName: 'Lucy',
    room: LobbyRoomId.park,
    x: 1188,
    y: 404,
    facing: AvatarFacing.down,
  ),
  LobbyNpc(
    id: 'npc_canteen_barista',
    name: 'Chef Marco',
    roleTag: 'Food Counter',
    isGoldTag: true,
    presetName: 'Adam',
    room: LobbyRoomId.canteen,
    x: 368,
    y: 178,
    facing: AvatarFacing.down,
  ),
  LobbyNpc(
    id: 'npc_shopkeeper',
    name: 'Mina',
    roleTag: 'Wardrobe',
    isGoldTag: true,
    presetName: 'Jenny',
    room: LobbyRoomId.canteen,
    x: 1184,
    y: 178,
    facing: AvatarFacing.down,
  ),
  LobbyNpc(
    id: 'npc_desk_crafter',
    name: 'Kuya Ben',
    roleTag: 'Desk Upgrades',
    isGoldTag: true,
    presetName: 'Ash',
    room: LobbyRoomId.canteen,
    x: 1152,
    y: 498,
    facing: AvatarFacing.down,
  ),
];

/// Optional offline practice classmates (hidden by default to keep campus spacious).
const List<LobbyPeerStudent> kLobbyPeerStudents = <LobbyPeerStudent>[
  LobbyPeerStudent(
    id: 'peer_park_bea',
    name: 'Bea (G11)',
    presetName: 'Molly',
    room: LobbyRoomId.park,
    x: 580,
    y: 288,
    facing: AvatarFacing.down,
    restState: PlayerRestState.sitting,
    defaultThought: 'Look at the little fishes swimming in the fountain!',
    sampleReplies: [
      'Try the Palamig cart on the east path — super refreshing!',
      'I decorated my desk in the Grade 11 Classroom!',
    ],
  ),
  LobbyPeerStudent(
    id: 'peer_canteen_enz',
    name: 'Enzo (G12)',
    presetName: 'Alex',
    room: LobbyRoomId.canteen,
    x: 448,
    y: 534,
    facing: AvatarFacing.up,
    restState: PlayerRestState.sitting,
    defaultThought: 'Grabbing merienda before checking Grade 12 PPG reviewers!',
    sampleReplies: [
      'Mina has new outfits at the Wardrobe counter!',
      'Let us rally Badminton at the Sports Complex later!',
    ],
  ),
];

const List<InteractiveZone> INTERACTIVE_ZONES = kV3CampusZones;
const List<InteractiveZone> kSubRoomDoorZones = kV3CampusZones;
List<LobbyRestSpot> get kLobbyRestSpots => kV3LobbyRestSpots;

List<LobbyWalkPathSegment> walkPathsForRoom(LobbyRoomId room) =>
    _walkPathsForV3Room(room);

/// Intentionally empty by default to eliminate floating floor text clutter!
List<LobbyFloorSignpost> floorSignpostsForRoom(LobbyRoomId room) =>
    const <LobbyFloorSignpost>[];

List<LobbyFurniturePiece> furnitureForRoom(LobbyRoomId room) =>
    _furnitureForV3Room(room);

List<LobbyNpc> npcsForRoom(LobbyRoomId room) =>
    kLobbyNpcs.where((n) => n.room == room).toList();

List<LobbyPeerStudent> peersForRoom(LobbyRoomId room) =>
    kLobbyPeerStudents.where((p) => p.room == room).toList();

List<LobbyRestSpot> restSpotsForRoom(LobbyRoomId room) =>
    kV3LobbyRestSpots.where((r) => r.room == room).toList();

List<Rect> buildLobbySolids(
  List<SubjectChest> chests, {
  LobbyRoomId room = LobbyRoomId.mainLobby,
}) =>
    _buildV3RoomSolids(room);

/// Anchor helper retained for compatibility (returns Grade 11/12 Classroom chest alcove positions).
Offset subjectChestPosition(int index) => classroomSubjectChestPosition(index);

const int kSmallChestRelocationIntervalMs = 2 * 60 * 60 * 1000;

Offset smallChestPositionFor2HourWindow(String smallChestId, {int? nowMs}) {
  final mentor = findAiMentorById(smallChestId);
  if (mentor == null) return const Offset(464, 332);
  if (mentor.patrolWaypoints.length >= 2) {
    final t = nowMs ?? DateTime.now().millisecondsSinceEpoch;
    final window = t ~/ kSmallChestRelocationIntervalMs;
    return mentor.patrolWaypoints[window % mentor.patrolWaypoints.length];
  }
  return mentor.stationPos;
}

/// Builds the full list of active `InteractiveZone`s in [room]:
/// - Doors, counters, sports courts, street vendors, and spaced Faculty Office mentors
/// - Grade 11 Subject Reviewer Chests inside `LobbyRoomId.classroom`
/// - Grade 12 Subject Reviewer Chests inside `LobbyRoomId.grade12Classroom`
/// - Rest spots (benches, sofas, dining chairs, and 16 Grade 11 / 16 Grade 12 claimable desks)
List<InteractiveZone> staticZonesForRoom(LobbyRoomId room) {
  return INTERACTIVE_ZONES.where((z) => z.room == room).toList();
}

List<InteractiveZone> buildActiveInteractiveZones(
  List<SubjectChest> subjectChests, {
  LobbyRoomId room = LobbyRoomId.mainLobby,
  int? nowMs,
  String? localAssignedDeskSpotId,
}) {
  final zones = <InteractiveZone>[];

  for (final z in kV3CampusZones.where((z) => z.room == room)) {
    if (z.kind == InteractiveZoneKind.smallMysteryChest) {
      final runtimeState = nowMs == null
          ? LobbyAgencyAgentsService.instance.runtimeStateForId(z.id)
          : null;
      final pos = (runtimeState != null && runtimeState.spec.room == room)
          ? runtimeState.currentPos
          : z.center;
      final mentor = findAiMentorById(z.id);
      zones.add(
        InteractiveZone(
          id: z.id,
          label: mentor != null
              ? '${mentor.name} (${mentor.subjectCode})'
              : z.label,
          subtitle: mentor != null
              ? '${mentor.subjectFullTitle} • Study Chat & Exam (+25 XP)'
              : z.subtitle,
          kind: z.kind,
          room: z.room,
          x: pos.dx,
          y: pos.dy,
          radius: 96.0,
          accentColor: mentor?.accentColor ?? z.accentColor,
        ),
      );
    } else {
      zones.add(z);
    }
  }

  // Place Grade 11 Reviewer Chests in Grade 11 Classroom, and Grade 12 Chests in Grade 12 Classroom!
  if (room.isClassroom) {
    final targetGrade = room.classroomGradeLevel;
    final roomChests =
        subjectChests.where((c) => c.gradeLevel == targetGrade).toList();
    for (var i = 0; i < roomChests.length; i++) {
      final chest = roomChests[i];
      final pos = classroomSubjectChestPosition(i);
      zones.add(
        InteractiveZone(
          id: 'subject_chest_${chest.id}',
          label: '${chest.subjectName} Reviewer Chest',
          subtitle: chest.reviewers.isEmpty
              ? 'Grade $targetGrade Vault • Teacher can add Reviewer Links'
              : '${chest.reviewers.length} Reviewer Link(s) ready • Tap Interact',
          kind: InteractiveZoneKind.subjectChest,
          room: room,
          x: pos.dx,
          y: pos.dy,
          radius: 92.0,
          accentColor: chest.colorValue,
          subjectChestId: chest.id,
        ),
      );
    }
  }

  // Add Rest Spots & Claimable Personal Desks for this room
  final normLocalDesk = normalizeLegacyDeskSpotId(localAssignedDeskSpotId);
  final claimedMap = LobbyDataService.instance.claimedDesksBySpotId;
  for (final spot in restSpotsForRoom(room)) {
    final isPersonalDesk = isPersonalClassroomDeskSpot(spot.id);
    final isMine = isPersonalDesk && normLocalDesk == spot.id;
    final ownerEntry = isPersonalDesk ? claimedMap[spot.id] : null;
    final deskSubtitle = isMine
        ? 'Your Claimed Desk • Sit, Nap, or Customize'
        : (ownerEntry != null
            ? "${ownerEntry.nickname}'s Claimed Desk"
            : 'Open Student Desk • Tap Interact to Claim & Decorate');
    zones.add(
      InteractiveZone(
        id: 'rest_zone_${spot.id}',
        label: isMine
            ? '${spot.label} (Yours)'
            : (ownerEntry != null
                ? "${ownerEntry.nickname}'s ${spot.label}"
                : spot.label),
        subtitle: isPersonalDesk
            ? deskSubtitle
            : (spot.canSleepFlat
                ? 'Sit, Nap, or Sleep at this bench'
                : 'Take a break and Sit or Nap here'),
        kind: InteractiveZoneKind.restSpot,
        room: room,
        x: spot.x,
        y: spot.y,
        radius: 82.0,
        accentColor: isMine ? 0xFFEAB308 : 0xFF10B981,
        restSpotId: spot.id,
      ),
    );
  }

  // Optional offline practice peers
  for (final peer in peersForRoom(room)) {
    zones.add(
      InteractiveZone(
        id: 'peer_zone_${peer.id}',
        label: 'Chat with ${peer.name}',
        subtitle: peer.defaultThought,
        kind: InteractiveZoneKind.peerStudent,
        room: room,
        x: peer.x,
        y: peer.y,
        radius: 86.0,
        accentColor: 0xFF38BDF8,
        peerStudentId: peer.id,
      ),
    );
  }

  return zones;
}
