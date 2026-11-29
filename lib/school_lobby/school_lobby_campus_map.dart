part of 'school_lobby_config.dart';

/// ═══════════════════════════════════════════════════════════════════════════
///  MIS-SHS 9-ROOM WALKABLE ONLINE SCHOOL CAMPUS TOPOLOGY & LAYOUT DATA
/// ═══════════════════════════════════════════════════════════════════════════
///
/// Connected without fast-travel:
///   Sports Complex ◄──[Left Door]── Main Lobby ──[Right Door]──► Academic Hallway
///                                       │                         ├── [Top] Grade 11 Classroom
///                                  [Bottom Door]                  ├── [Bottom] Grade 12 Classroom
///                                       ▼                         └── [End] Faculty Office
///                             South Windowed Hallway
///                                       │
///                                  [South Door]
///                                       ▼
///                                  Campus Park (Fountain + Fishes, Swaying Trees,
///                                       │       Benches, Hotdog & Palamig Vendors)
///                            [Cafeteria Entrance]
///                                       ▼
///                                  The Cafeteria (Foods, Wardrobe Upgrades, Desk Upgrades)

/// Metadata for a watchable Sports Complex court spot (`Sepak Takraw`, `Badminton`, `Table Tennis`).
class SportsCourtSpotSpec {
  final String id;
  final String label;
  final PlayerSportActivity sport;
  final int side; // 0 = left side, 1 = right side
  final Offset playerPos;
  final AvatarFacing facing;
  final Rect courtBounds;
  final Offset netCenter;

  const SportsCourtSpotSpec({
    required this.id,
    required this.label,
    required this.sport,
    required this.side,
    required this.playerPos,
    required this.facing,
    required this.courtBounds,
    required this.netCenter,
  });
}

/// Swaying outdoor tree placement inside Campus Park.
class ParkTreeSpec {
  final Offset basePos;
  final double canopyScale;
  final int variant; // 0 = emerald narra, 1 = golden acacia, 2 = lush mango

  const ParkTreeSpec({
    required this.basePos,
    this.canopyScale = 1.0,
    this.variant = 0,
  });
}

/// Street-food vendor stall spec inside Campus Park (`hotdog` or `palamig`).
class ParkVendorCartSpec {
  final String id;
  final String title;
  final String vendorName;
  final String kind; // 'hotdog' | 'palamig'
  final Offset center;
  final int accentColor;

  const ParkVendorCartSpec({
    required this.id,
    required this.title,
    required this.vendorName,
    required this.kind,
    required this.center,
    required this.accentColor,
  });
}

const List<ParkTreeSpec> kParkSwayingTrees = <ParkTreeSpec>[
  ParkTreeSpec(basePos: Offset(236, 224), canopyScale: 1.15, variant: 0),
  ParkTreeSpec(basePos: Offset(432, 206), canopyScale: 0.96, variant: 2),
  ParkTreeSpec(basePos: Offset(1092, 210), canopyScale: 1.08, variant: 1),
  ParkTreeSpec(basePos: Offset(1292, 232), canopyScale: 1.18, variant: 0),
  ParkTreeSpec(basePos: Offset(214, 678), canopyScale: 1.12, variant: 2),
  ParkTreeSpec(basePos: Offset(418, 796), canopyScale: 0.98, variant: 0),
  ParkTreeSpec(basePos: Offset(1126, 792), canopyScale: 1.04, variant: 1),
  ParkTreeSpec(basePos: Offset(1312, 674), canopyScale: 1.14, variant: 2),
];

const List<ParkVendorCartSpec> kParkVendorCarts = <ParkVendorCartSpec>[
  ParkVendorCartSpec(
    id: 'vendor_hotdog',
    title: 'Pinoy Hotdog Cart',
    vendorName: 'Kuya Jun',
    kind: 'hotdog',
    center: Offset(348, 456),
    accentColor: 0xFFEF4444,
  ),
  ParkVendorCartSpec(
    id: 'vendor_palamig',
    title: 'Samalamig & Palamig Cart',
    vendorName: 'Ate Lorna',
    kind: 'palamig',
    center: Offset(1188, 456),
    accentColor: 0xFF0EA5E9,
  ),
];

const List<SportsCourtSpotSpec> kSportsCourtSpots = <SportsCourtSpotSpec>[
  // 1. Sepak Takraw Court (Top-Left of Sports Complex)
  SportsCourtSpotSpec(
    id: 'sport_sepak_left',
    label: 'Sepak Takraw (Left Side)',
    sport: PlayerSportActivity.sepakTakraw,
    side: 0,
    playerPos: Offset(312, 314),
    facing: AvatarFacing.right,
    courtBounds: Rect.fromLTWH(168, 192, 464, 244),
    netCenter: Offset(400, 314),
  ),
  SportsCourtSpotSpec(
    id: 'sport_sepak_right',
    label: 'Sepak Takraw (Right Side)',
    sport: PlayerSportActivity.sepakTakraw,
    side: 1,
    playerPos: Offset(488, 314),
    facing: AvatarFacing.left,
    courtBounds: Rect.fromLTWH(168, 192, 464, 244),
    netCenter: Offset(400, 314),
  ),
  // 2. Badminton Court (Bottom-Left of Sports Complex)
  SportsCourtSpotSpec(
    id: 'sport_badminton_left',
    label: 'Badminton (Left Side)',
    sport: PlayerSportActivity.badminton,
    side: 0,
    playerPos: Offset(306, 682),
    facing: AvatarFacing.right,
    courtBounds: Rect.fromLTWH(168, 556, 464, 252),
    netCenter: Offset(400, 682),
  ),
  SportsCourtSpotSpec(
    id: 'sport_badminton_right',
    label: 'Badminton (Right Side)',
    sport: PlayerSportActivity.badminton,
    side: 1,
    playerPos: Offset(494, 682),
    facing: AvatarFacing.left,
    courtBounds: Rect.fromLTWH(168, 556, 464, 252),
    netCenter: Offset(400, 682),
  ),
  // 3. Table Tennis Court (Center-Right of Sports Complex)
  SportsCourtSpotSpec(
    id: 'sport_tt_left',
    label: 'Table Tennis (Left Side)',
    sport: PlayerSportActivity.tableTennis,
    side: 0,
    playerPos: Offset(860, 496),
    facing: AvatarFacing.right,
    courtBounds: Rect.fromLTWH(768, 360, 364, 272),
    netCenter: Offset(950, 496),
  ),
  SportsCourtSpotSpec(
    id: 'sport_tt_right',
    label: 'Table Tennis (Right Side)',
    sport: PlayerSportActivity.tableTennis,
    side: 1,
    playerPos: Offset(1040, 496),
    facing: AvatarFacing.left,
    courtBounds: Rect.fromLTWH(768, 360, 364, 272),
    netCenter: Offset(950, 496),
  ),
];

SportsCourtSpotSpec? findSportsCourtSpotById(String id) {
  for (final s in kSportsCourtSpots) {
    if (s.id == id) return s;
  }
  return null;
}

/// Builds the 16 spacious personal student desks (`4 × 4` grid with generous aisles)
/// for either Grade 11 (`prefix: 'rest_g11_desk_'`) or Grade 12 (`prefix: 'rest_g12_desk_'`).
List<ClassroomDeskGeometry> _buildClassroomDeskGrid({
  required String prefix,
  required String gradeLabel,
  required LobbyRoomId room,
}) {
  const colsX = <double>[224, 432, 640, 848];
  const rowsY = <double>[268, 412, 556, 700];
  final list = <ClassroomDeskGeometry>[];
  var num = 1;
  for (var r = 0; r < rowsY.length; r++) {
    for (var c = 0; c < colsX.length; c++) {
      final padded = num.toString().padLeft(2, '0');
      final dx = colsX[c];
      final dy = rowsY[r];
      list.add(
        ClassroomDeskGeometry(
          spotId: '$prefix$padded',
          deskNumber: num,
          shortLabel: '$gradeLabel #$num',
          room: room,
          deskRect: Rect.fromLTWH(dx, dy, 96, 48),
          chairCenter: Offset(dx + 48, dy + 60),
        ),
      );
      num++;
    }
  }
  return list;
}

final List<ClassroomDeskGeometry> kGrade11DeskGeometries =
    List<ClassroomDeskGeometry>.unmodifiable(
  _buildClassroomDeskGrid(
    prefix: 'rest_g11_desk_',
    gradeLabel: 'G11 Desk',
    room: LobbyRoomId.classroom,
  ),
);

final List<ClassroomDeskGeometry> kGrade12DeskGeometries =
    List<ClassroomDeskGeometry>.unmodifiable(
  _buildClassroomDeskGrid(
    prefix: 'rest_g12_desk_',
    gradeLabel: 'G12 Desk',
    room: LobbyRoomId.grade12Classroom,
  ),
);

/// Combined 32 claimable classroom desks across Grade 11 (16) and Grade 12 (16).
final List<ClassroomDeskGeometry> kClassroomDeskGeometries =
    List<ClassroomDeskGeometry>.unmodifiable(<ClassroomDeskGeometry>[
  ...kGrade11DeskGeometries,
  ...kGrade12DeskGeometries,
]);

List<ClassroomDeskGeometry> deskGeometriesForRoom(LobbyRoomId room) {
  if (room == LobbyRoomId.classroom) return kGrade11DeskGeometries;
  if (room == LobbyRoomId.grade12Classroom) return kGrade12DeskGeometries;
  return const <ClassroomDeskGeometry>[];
}

// ═══════════════════════════════════════════════════════════════════════════
//  GUIDED WALK PATHS (HARMONIZED ARCHITECTURAL FLOOR RUNNERS & PARK TRAILS)
// ═══════════════════════════════════════════════════════════════════════════

const List<LobbyWalkPathSegment> _kV3MainLobbyPaths = <LobbyWalkPathSegment>[
  // Center Crest Plaza
  LobbyWalkPathSegment(
    rect: Rect.fromLTWH(688, 448, 160, 144),
    style: 'carpet_gold',
    borderColor: 0xFFD97706,
  ),
  // North Runner to Quest Giver Desk (Aiko)
  LobbyWalkPathSegment(
    rect: Rect.fromLTWH(728, 224, 80, 228),
    style: 'carpet_gold',
    borderColor: 0xFFD97706,
  ),
  // West Runner -> Sports Complex Door
  LobbyWalkPathSegment(
    rect: Rect.fromLTWH(184, 480, 508, 68),
    style: 'wood_aisle',
    borderColor: 0xFF92400E,
  ),
  // East Runner -> Academic Hallway Door
  LobbyWalkPathSegment(
    rect: Rect.fromLTWH(844, 480, 508, 68),
    style: 'wood_aisle',
    borderColor: 0xFF92400E,
  ),
  // South Runner -> South Windowed Hallway Door
  LobbyWalkPathSegment(
    rect: Rect.fromLTWH(728, 588, 80, 326),
    style: 'wood_aisle',
    borderColor: 0xFF92400E,
  ),
];

const List<LobbyWalkPathSegment> _kV3AcademicHallwayPaths =
    <LobbyWalkPathSegment>[
  // Main West-to-East Corridor Runner (Main Lobby <-> Faculty Office)
  LobbyWalkPathSegment(
    rect: Rect.fromLTWH(88, 472, 1360, 80),
    style: 'wood_aisle',
    borderColor: 0xFF92400E,
  ),
  // North Branch -> Top Door (Grade 11 Classroom)
  LobbyWalkPathSegment(
    rect: Rect.fromLTWH(600, 304, 80, 174),
    style: 'carpet_gold',
    borderColor: 0xFFD97706,
  ),
  // South Branch -> Bottom Door (Grade 12 Classroom)
  LobbyWalkPathSegment(
    rect: Rect.fromLTWH(600, 546, 80, 212),
    style: 'carpet_gold',
    borderColor: 0xFFD97706,
  ),
];

const List<LobbyWalkPathSegment> _kV3ClassroomPaths = <LobbyWalkPathSegment>[
  // Front Teaching Walkway
  LobbyWalkPathSegment(
    rect: Rect.fromLTWH(208, 198, 1088, 52),
    style: 'wood_aisle',
    borderColor: 0xFF92400E,
  ),
  // Center Aisle & Chest Wing Walkway
  LobbyWalkPathSegment(
    rect: Rect.fromLTWH(1060, 240, 88, 620),
    style: 'wood_aisle',
    borderColor: 0xFF92400E,
  ),
  LobbyWalkPathSegment(
    rect: Rect.fromLTWH(728, 824, 80, 118),
    style: 'wood_aisle',
    borderColor: 0xFF92400E,
  ),
];

const List<LobbyWalkPathSegment> _kV3Grade12Paths = <LobbyWalkPathSegment>[
  // Entry from Top Door
  LobbyWalkPathSegment(
    rect: Rect.fromLTWH(728, 120, 80, 124),
    style: 'wood_aisle',
    borderColor: 0xFF92400E,
  ),
  // Front Teaching Walkway
  LobbyWalkPathSegment(
    rect: Rect.fromLTWH(208, 198, 1088, 52),
    style: 'wood_aisle',
    borderColor: 0xFF92400E,
  ),
  // East Chest Wing Walkway
  LobbyWalkPathSegment(
    rect: Rect.fromLTWH(1060, 240, 88, 620),
    style: 'wood_aisle',
    borderColor: 0xFF92400E,
  ),
];

const List<LobbyWalkPathSegment> _kV3FacultyPaths = <LobbyWalkPathSegment>[
  LobbyWalkPathSegment(
    rect: Rect.fromLTWH(184, 476, 1020, 72),
    style: 'carpet_royal',
    borderColor: 0xFF78350F,
  ),
  LobbyWalkPathSegment(
    rect: Rect.fromLTWH(640, 224, 84, 592),
    style: 'carpet_royal',
    borderColor: 0xFF78350F,
  ),
];

const List<LobbyWalkPathSegment> _kV3SportsComplexPaths = <LobbyWalkPathSegment>[
  // Central Spine separating West Courts (Sepak Takraw / Badminton) & East Table Tennis
  LobbyWalkPathSegment(
    rect: Rect.fromLTWH(656, 160, 68, 696),
    style: 'wood_aisle',
    borderColor: 0xFFB45309,
  ),
  // North Bypass Aisle cleanly ABOVE the Table Tennis court (`y < 330`)
  LobbyWalkPathSegment(
    rect: Rect.fromLTWH(656, 268, 560, 56),
    style: 'wood_aisle',
    borderColor: 0xFFB45309,
  ),
  // South Bypass Aisle cleanly BELOW the Table Tennis court (`y > 664`)
  LobbyWalkPathSegment(
    rect: Rect.fromLTWH(656, 672, 560, 56),
    style: 'wood_aisle',
    borderColor: 0xFFB45309,
  ),
  // East Perimeter Concourse connecting North & South bypasses to the Main Lobby Door (`x > 1156`, zero overlap with TT court!)
  LobbyWalkPathSegment(
    rect: Rect.fromLTWH(1160, 268, 56, 460),
    style: 'wood_aisle',
    borderColor: 0xFFB45309,
  ),
  LobbyWalkPathSegment(
    rect: Rect.fromLTWH(1160, 472, 264, 68),
    style: 'wood_aisle',
    borderColor: 0xFFB45309,
  ),
];

const List<LobbyWalkPathSegment> _kV3SouthPromenadePaths =
    <LobbyWalkPathSegment>[
  LobbyWalkPathSegment(
    rect: Rect.fromLTWH(716, 176, 104, 668),
    style: 'carpet_gold',
    borderColor: 0xFFD97706,
  ),
];

const List<LobbyWalkPathSegment> _kV3ParkPaths = <LobbyWalkPathSegment>[
  // North Entrance Trail (from South Windowed Hallway) -> Fountain Loop
  LobbyWalkPathSegment(
    rect: Rect.fromLTWH(728, 128, 80, 232),
    style: 'paving',
    borderColor: 0xFF65A30D,
  ),
  // South Trail -> Cafeteria Building Entrance Below Park
  LobbyWalkPathSegment(
    rect: Rect.fromLTWH(728, 608, 80, 326),
    style: 'paving',
    borderColor: 0xFF65A30D,
  ),
  // Fountain Promenade Loop (`x: 576..960, y: 344..616`)
  LobbyWalkPathSegment(
    rect: Rect.fromLTWH(576, 336, 384, 56),
    style: 'paving',
    borderColor: 0xFF65A30D,
  ),
  LobbyWalkPathSegment(
    rect: Rect.fromLTWH(576, 568, 384, 56),
    style: 'paving',
    borderColor: 0xFF65A30D,
  ),
  LobbyWalkPathSegment(
    rect: Rect.fromLTWH(576, 384, 56, 192),
    style: 'paving',
    borderColor: 0xFF65A30D,
  ),
  LobbyWalkPathSegment(
    rect: Rect.fromLTWH(904, 384, 56, 192),
    style: 'paving',
    borderColor: 0xFF65A30D,
  ),
  // West Trail -> Hotdog Vendor Cart
  LobbyWalkPathSegment(
    rect: Rect.fromLTWH(340, 444, 244, 64),
    style: 'paving',
    borderColor: 0xFF65A30D,
  ),
  // East Trail -> Palamig Vendor Cart
  LobbyWalkPathSegment(
    rect: Rect.fromLTWH(952, 444, 244, 64),
    style: 'paving',
    borderColor: 0xFF65A30D,
  ),
];

const List<LobbyWalkPathSegment> _kV3CafeteriaPaths = <LobbyWalkPathSegment>[
  // North Entrance Aisle
  LobbyWalkPathSegment(
    rect: Rect.fromLTWH(728, 124, 80, 740),
    style: 'checker',
    borderColor: 0xFFD97706,
  ),
  // Horizontal Counter Service Promenade (Food <-> Wardrobe <-> Desk Workshop)
  LobbyWalkPathSegment(
    rect: Rect.fromLTWH(240, 268, 1020, 72),
    style: 'checker',
    borderColor: 0xFFD97706,
  ),
];

List<LobbyWalkPathSegment> _walkPathsForV3Room(LobbyRoomId room) {
  switch (room) {
    case LobbyRoomId.mainLobby:
      return _kV3MainLobbyPaths;
    case LobbyRoomId.academicHallway:
      return _kV3AcademicHallwayPaths;
    case LobbyRoomId.classroom:
      return _kV3ClassroomPaths;
    case LobbyRoomId.grade12Classroom:
      return _kV3Grade12Paths;
    case LobbyRoomId.facultyRoom:
      return _kV3FacultyPaths;
    case LobbyRoomId.sportsComplex:
      return _kV3SportsComplexPaths;
    case LobbyRoomId.southPromenade:
      return _kV3SouthPromenadePaths;
    case LobbyRoomId.park:
      return _kV3ParkPaths;
    case LobbyRoomId.canteen:
      return _kV3CafeteriaPaths;
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  ROOM FURNITURE LAYOUTS (CLEAN, UN-CLOGGED, ARCHITECTURALLY BALANCED)
// ═══════════════════════════════════════════════════════════════════════════

const List<LobbyFurniturePiece> _kV3MainLobbyPieces = <LobbyFurniturePiece>[
  // North Windows & School Crest Accents (cleanly spaced along north wall)
  LobbyFurniturePiece(spriteKey: 'window-wide', x: 240, y: 24),
  LobbyFurniturePiece(spriteKey: 'window-wide', x: 512, y: 24),
  LobbyFurniturePiece(spriteKey: 'window-wide', x: 960, y: 24),
  LobbyFurniturePiece(spriteKey: 'window-wide', x: 1200, y: 24),
  // Quest Giver Reception Desk (160x96 centered at x=768 -> 688..848, zero overlap!)
  LobbyFurniturePiece(spriteKey: 'desks-single-maple-1-n4', x: 688, y: 152),
  LobbyFurniturePiece(spriteKey: 'laptop-open', x: 752, y: 162),
  LobbyFurniturePiece(spriteKey: 'ours-books', x: 804, y: 166),
  LobbyFurniturePiece(spriteKey: 'plant-tall', x: 636, y: 156),
  LobbyFurniturePiece(spriteKey: 'plant-tall', x: 868, y: 156),
  // Left Bulletin Board Corner
  LobbyFurniturePiece(spriteKey: 'wall-notice', x: 344, y: 26),
  LobbyFurniturePiece(spriteKey: 'wall-cert', x: 432, y: 26),
  LobbyFurniturePiece(spriteKey: 'plant-tall', x: 204, y: 120),
  // Right Quiet Chronicles Bookshelf (64x96 each, 8px clean spacing)
  LobbyFurniturePiece(spriteKey: 'wall-bookcase', x: 1072, y: 96),
  LobbyFurniturePiece(spriteKey: 'wall-bookcase-pale', x: 1144, y: 96),
  LobbyFurniturePiece(spriteKey: 'plant-tall', x: 1296, y: 120),
  // Waiting Sofas centered cleanly on 128x96 Rugs (zero edge overhang!)
  LobbyFurniturePiece(spriteKey: 'rug-blue', x: 288, y: 696, isFloorRug: true),
  LobbyFurniturePiece(spriteKey: 'sofa-three', x: 320, y: 710),
  LobbyFurniturePiece(spriteKey: 'plant-small', x: 240, y: 724),
  LobbyFurniturePiece(spriteKey: 'ours-rug-lagoon', x: 1024, y: 696, isFloorRug: true),
  LobbyFurniturePiece(spriteKey: 'sofa-three', x: 1056, y: 710),
  LobbyFurniturePiece(spriteKey: 'plant-small', x: 1188, y: 724),
];

const List<LobbyFurniturePiece> _kV3AcademicHallwayPieces =
    <LobbyFurniturePiece>[
  // North Hallway Windows & Framed Honor Certificates (pinned to y=200 wall)
  LobbyFurniturePiece(spriteKey: 'window-wide', x: 192, y: 200),
  LobbyFurniturePiece(spriteKey: 'wall-cert', x: 356, y: 198),
  LobbyFurniturePiece(spriteKey: 'wall-notice', x: 428, y: 198),
  LobbyFurniturePiece(spriteKey: 'window-wide', x: 832, y: 200),
  LobbyFurniturePiece(spriteKey: 'wall-trophy', x: 1024, y: 198),
  LobbyFurniturePiece(spriteKey: 'window-wide', x: 1168, y: 200),
  // School Lockers / Cabinets & Potted Plants flanking the corridor (zero overlap!)
  LobbyFurniturePiece(spriteKey: 'wall-cabinet', x: 240, y: 268),
  LobbyFurniturePiece(spriteKey: 'wall-cabinet', x: 312, y: 268),
  LobbyFurniturePiece(spriteKey: 'plant-tall', x: 488, y: 274),
  LobbyFurniturePiece(spriteKey: 'plant-tall', x: 760, y: 274),
  LobbyFurniturePiece(spriteKey: 'wall-cabinet', x: 920, y: 268),
  LobbyFurniturePiece(spriteKey: 'wall-cabinet', x: 992, y: 268),
  LobbyFurniturePiece(spriteKey: 'plant-tall', x: 1264, y: 274),
  // South Corridor Benches (flanking the Bottom Door to Grade 12)
  LobbyFurniturePiece(spriteKey: 'bench-pale', x: 288, y: 696),
  LobbyFurniturePiece(spriteKey: 'bench-pale', x: 960, y: 696),
  LobbyFurniturePiece(spriteKey: 'plant-small', x: 224, y: 702),
  LobbyFurniturePiece(spriteKey: 'plant-small', x: 1104, y: 702),
];

List<LobbyFurniturePiece> _buildClassroomFurniture(
  List<ClassroomDeskGeometry> desks,
) {
  // Note: All 16 student desks & chairs are rendered directly by the crisp 96x48
  // SpriteCast pixel desk & split-layer chair painter (zero 160x96 sprite overlap!).
  return const <LobbyFurniturePiece>[
    // North Windows flanking the Chalkboard
    LobbyFurniturePiece(spriteKey: 'window-wide', x: 196, y: 24),
    LobbyFurniturePiece(spriteKey: 'window-wide', x: 344, y: 24),
    LobbyFurniturePiece(spriteKey: 'window-wide', x: 1084, y: 24),
    LobbyFurniturePiece(spriteKey: 'window-wide', x: 1236, y: 24),
    // Front Teacher Podium (160x96, well clear of student row 1 at y=268)
    LobbyFurniturePiece(spriteKey: 'desks-single-walnut-1-n4', x: 448, y: 104),
    LobbyFurniturePiece(spriteKey: 'laptop-open', x: 512, y: 112),
    LobbyFurniturePiece(spriteKey: 'plant-tall', x: 164, y: 112),
    // East Reviewer Chest Alcove Bookshelf Backdrop (cleanly spaced, zero overlap!)
    LobbyFurniturePiece(spriteKey: 'wall-bookcase', x: 1216, y: 96),
    LobbyFurniturePiece(spriteKey: 'wall-bookcase-pale', x: 1288, y: 96),
    LobbyFurniturePiece(spriteKey: 'plant-tall', x: 1364, y: 112),
  ];
}

final List<LobbyFurniturePiece> _kV3Grade11Furniture =
    List<LobbyFurniturePiece>.unmodifiable(
  _buildClassroomFurniture(kGrade11DeskGeometries),
);

final List<LobbyFurniturePiece> _kV3Grade12Furniture =
    List<LobbyFurniturePiece>.unmodifiable(
  _buildClassroomFurniture(kGrade12DeskGeometries),
);

const List<LobbyFurniturePiece> _kV3FacultyPieces = <LobbyFurniturePiece>[
  LobbyFurniturePiece(spriteKey: 'window-wide', x: 256, y: 38),
  LobbyFurniturePiece(spriteKey: 'window-wide', x: 640, y: 38),
  LobbyFurniturePiece(spriteKey: 'window-wide', x: 1024, y: 38),
  LobbyFurniturePiece(spriteKey: 'wall-bookcase', x: 416, y: 116),
  LobbyFurniturePiece(spriteKey: 'wall-bookcase-pale', x: 864, y: 116),
  // 4 Spaced AI Subject Mentor Consultation Desks (160x96 each, >200px clear floor aisle!)
  LobbyFurniturePiece(spriteKey: 'desks-single-walnut-1-n4', x: 384, y: 236),
  LobbyFurniturePiece(spriteKey: 'laptop-open', x: 448, y: 244),
  LobbyFurniturePiece(spriteKey: 'desks-single-walnut-1-n4', x: 752, y: 236),
  LobbyFurniturePiece(spriteKey: 'laptop-open', x: 816, y: 244),
  LobbyFurniturePiece(spriteKey: 'desks-single-walnut-1-n4', x: 384, y: 568),
  LobbyFurniturePiece(spriteKey: 'laptop-open', x: 448, y: 576),
  LobbyFurniturePiece(spriteKey: 'desks-single-walnut-1-n4', x: 752, y: 568),
  LobbyFurniturePiece(spriteKey: 'laptop-open', x: 816, y: 576),
  // Head Faculty Advisory Desk (East Wing — 160x96)
  LobbyFurniturePiece(spriteKey: 'desks-single-maple-1-n4', x: 1104, y: 232),
  LobbyFurniturePiece(spriteKey: 'monitors-dual', x: 1168, y: 242),
  LobbyFurniturePiece(spriteKey: 'plant-tall', x: 1296, y: 240),
  // Faculty Consultation Lounge (Southeast — 128x96 rug framing sofa + table cleanly)
  LobbyFurniturePiece(spriteKey: 'rug-blue', x: 1088, y: 636, isFloorRug: true),
  LobbyFurniturePiece(spriteKey: 'sofa-three', x: 1120, y: 644),
  LobbyFurniturePiece(spriteKey: 'coffee-table', x: 1120, y: 726),
];

const List<LobbyFurniturePiece> _kV3SportsComplexPieces = <LobbyFurniturePiece>[
  // High Clerestory Gym Windows
  LobbyFurniturePiece(spriteKey: 'window-wide', x: 224, y: 24),
  LobbyFurniturePiece(spriteKey: 'window-wide', x: 544, y: 24),
  LobbyFurniturePiece(spriteKey: 'window-wide', x: 864, y: 24),
  LobbyFurniturePiece(spriteKey: 'window-wide', x: 1184, y: 24),
  // Top Spectator & Rest Benches (64x48 each, clear of courts)
  LobbyFurniturePiece(spriteKey: 'bench-pale', x: 224, y: 106),
  LobbyFurniturePiece(spriteKey: 'bench-pale', x: 448, y: 106),
  LobbyFurniturePiece(spriteKey: 'bench-pale', x: 880, y: 106),
  // Bottom Sideline Rest Benches
  LobbyFurniturePiece(spriteKey: 'bench-pale', x: 224, y: 868),
  LobbyFurniturePiece(spriteKey: 'bench-pale', x: 448, y: 868),
  LobbyFurniturePiece(spriteKey: 'bench-pale', x: 880, y: 868),
  // Water Coolers & Potted Plants
  LobbyFurniturePiece(spriteKey: 'water-cooler', x: 1248, y: 124),
  LobbyFurniturePiece(spriteKey: 'plant-tall', x: 128, y: 106),
  LobbyFurniturePiece(spriteKey: 'plant-tall', x: 1344, y: 106),
  LobbyFurniturePiece(spriteKey: 'plant-tall', x: 128, y: 856),
];

const List<LobbyFurniturePiece> _kV3SouthPromenadePieces =
    <LobbyFurniturePiece>[
  LobbyFurniturePiece(spriteKey: 'plant-tall', x: 544, y: 204),
  LobbyFurniturePiece(spriteKey: 'plant-tall', x: 960, y: 204),
  LobbyFurniturePiece(spriteKey: 'bench-pale', x: 552, y: 468),
  LobbyFurniturePiece(spriteKey: 'bench-pale', x: 896, y: 468),
  LobbyFurniturePiece(spriteKey: 'plant-tall', x: 544, y: 744),
  LobbyFurniturePiece(spriteKey: 'plant-tall', x: 960, y: 744),
];

const List<LobbyFurniturePiece> _kV3ParkPieces = <LobbyFurniturePiece>[
  // Shaded Park Benches around the Fountain & Paths
  LobbyFurniturePiece(spriteKey: 'bench-pale', x: 540, y: 268),
  LobbyFurniturePiece(spriteKey: 'bench-pale', x: 916, y: 268),
  LobbyFurniturePiece(spriteKey: 'bench-pale', x: 540, y: 656),
  LobbyFurniturePiece(spriteKey: 'bench-pale', x: 916, y: 656),
  LobbyFurniturePiece(spriteKey: 'bench-pale', x: 280, y: 608),
  LobbyFurniturePiece(spriteKey: 'bench-pale', x: 1172, y: 608),
  // Flowers & Decorative Rocks (clear of paths & benches)
  LobbyFurniturePiece(spriteKey: 'flowers', x: 464, y: 306),
  LobbyFurniturePiece(spriteKey: 'flowers-pink', x: 1036, y: 306),
  LobbyFurniturePiece(spriteKey: 'flowers', x: 464, y: 696),
  LobbyFurniturePiece(spriteKey: 'flowers-pink', x: 1036, y: 696),
  LobbyFurniturePiece(spriteKey: 'rocks-small', x: 600, y: 398),
  LobbyFurniturePiece(spriteKey: 'rocks-small', x: 912, y: 540),
];

const List<LobbyFurniturePiece> _kV3CafeteriaPieces = <LobbyFurniturePiece>[
  // North Cafeteria Windows
  LobbyFurniturePiece(spriteKey: 'window-wide', x: 224, y: 24),
  LobbyFurniturePiece(spriteKey: 'window-wide', x: 464, y: 24),
  LobbyFurniturePiece(spriteKey: 'window-wide', x: 976, y: 24),
  LobbyFurniturePiece(spriteKey: 'window-wide', x: 1216, y: 24),
  // 1. Food Service Counter (160x96 cleanly flanked by 64x80 vending machines — zero overlap!)
  LobbyFurniturePiece(spriteKey: 'vending-drinks', x: 184, y: 156),
  LobbyFurniturePiece(spriteKey: 'desks-single-maple-1-n4', x: 280, y: 164),
  LobbyFurniturePiece(spriteKey: 'vending-snacks', x: 472, y: 156),
  // 2. Wardrobe Boutique Counter (160x96 — zero overlap!)
  LobbyFurniturePiece(spriteKey: 'desks-single-white-1-n4', x: 1088, y: 164),
  LobbyFurniturePiece(spriteKey: 'wall-art', x: 1152, y: 36),
  LobbyFurniturePiece(spriteKey: 'plant-tall', x: 1304, y: 168),
  // 3. Desk Workshop Counter (160x96 — zero overlap!)
  LobbyFurniturePiece(spriteKey: 'lamp-blue', x: 1036, y: 500),
  LobbyFurniturePiece(spriteKey: 'desks-single-oak-1-n4', x: 1088, y: 496),
  LobbyFurniturePiece(spriteKey: 'ours-books', x: 1152, y: 508),
  // Campus Radio Corner (Mid-Left — cleanly separated)
  LobbyFurniturePiece(spriteKey: 'ours-speaker', x: 172, y: 568),
  LobbyFurniturePiece(spriteKey: 'side-table', x: 216, y: 564),
  LobbyFurniturePiece(spriteKey: 'ours-radio', x: 224, y: 556),
  // Student Dining Tables (160x96 each) & Chairs (spaced cleanly with wide aisles!)
  LobbyFurniturePiece(spriteKey: 'meeting-table-small', x: 384, y: 424),
  LobbyFurniturePiece(spriteKey: 'chair-tan', x: 416, y: 506),
  LobbyFurniturePiece(spriteKey: 'chair-tan', x: 484, y: 506),
  LobbyFurniturePiece(spriteKey: 'meeting-table-small', x: 384, y: 656),
  LobbyFurniturePiece(spriteKey: 'chair-tan', x: 416, y: 738),
  LobbyFurniturePiece(spriteKey: 'chair-tan', x: 484, y: 738),
  LobbyFurniturePiece(spriteKey: 'meeting-table-small', x: 832, y: 656),
  LobbyFurniturePiece(spriteKey: 'chair-tan', x: 864, y: 738),
  LobbyFurniturePiece(spriteKey: 'chair-tan', x: 932, y: 738),
];

List<LobbyFurniturePiece> _furnitureForV3Room(LobbyRoomId room) {
  switch (room) {
    case LobbyRoomId.mainLobby:
      return _kV3MainLobbyPieces;
    case LobbyRoomId.academicHallway:
      return _kV3AcademicHallwayPieces;
    case LobbyRoomId.classroom:
      return _kV3Grade11Furniture;
    case LobbyRoomId.grade12Classroom:
      return _kV3Grade12Furniture;
    case LobbyRoomId.facultyRoom:
      return _kV3FacultyPieces;
    case LobbyRoomId.sportsComplex:
      return _kV3SportsComplexPieces;
    case LobbyRoomId.southPromenade:
      return _kV3SouthPromenadePieces;
    case LobbyRoomId.park:
      return _kV3ParkPieces;
    case LobbyRoomId.canteen:
      return _kV3CafeteriaPieces;
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  REST SPOTS ACROSS ALL 9 ROOMS (INCLUDING 16 G11 + 16 G12 DESKS & BENCHES)
// ═══════════════════════════════════════════════════════════════════════════

List<LobbyRestSpot> _buildV3RestSpots() {
  final list = <LobbyRestSpot>[
    // Main Lobby quiet waiting sofas (aligned cleanly to 64x64 sofa-three centers!)
    const LobbyRestSpot(
      id: 'rest_lobby_sofa_1',
      label: 'West Lobby Sofa',
      room: LobbyRoomId.mainLobby,
      x: 352,
      y: 742,
      facing: AvatarFacing.down,
      canSleepFlat: true,
      standX: 352,
      standY: 786,
    ),
    const LobbyRestSpot(
      id: 'rest_lobby_sofa_2',
      label: 'East Lobby Sofa',
      room: LobbyRoomId.mainLobby,
      x: 1088,
      y: 742,
      facing: AvatarFacing.down,
      canSleepFlat: true,
      standX: 1088,
      standY: 786,
    ),
    // Academic Hallway corridor benches
    const LobbyRestSpot(
      id: 'rest_hallway_bench_1',
      label: 'West Hallway Bench',
      room: LobbyRoomId.academicHallway,
      x: 328,
      y: 710,
      facing: AvatarFacing.up,
      canSleepFlat: false,
      standX: 328,
      standY: 668,
    ),
    const LobbyRestSpot(
      id: 'rest_hallway_bench_2',
      label: 'East Hallway Bench',
      room: LobbyRoomId.academicHallway,
      x: 1000,
      y: 710,
      facing: AvatarFacing.up,
      canSleepFlat: false,
      standX: 1000,
      standY: 668,
    ),
    // Faculty Office Lounge
    const LobbyRestSpot(
      id: 'rest_faculty_lounge_sofa',
      label: 'Faculty Consultation Sofa',
      room: LobbyRoomId.facultyRoom,
      x: 1160,
      y: 668,
      facing: AvatarFacing.down,
      canSleepFlat: true,
      standX: 1160,
      standY: 758,
    ),
    // Sports Complex Spectator & Rest Benches (6 benches!)
    const LobbyRestSpot(
      id: 'rest_sports_bench_1',
      label: 'Takraw North Bench',
      room: LobbyRoomId.sportsComplex,
      x: 264,
      y: 122,
      facing: AvatarFacing.down,
      canSleepFlat: false,
      standX: 264,
      standY: 162,
    ),
    const LobbyRestSpot(
      id: 'rest_sports_bench_2',
      label: 'Center Gym Bench',
      room: LobbyRoomId.sportsComplex,
      x: 488,
      y: 122,
      facing: AvatarFacing.down,
      canSleepFlat: false,
      standX: 488,
      standY: 162,
    ),
    const LobbyRestSpot(
      id: 'rest_sports_bench_3',
      label: 'Table Tennis North Bench',
      room: LobbyRoomId.sportsComplex,
      x: 920,
      y: 122,
      facing: AvatarFacing.down,
      canSleepFlat: false,
      standX: 920,
      standY: 162,
    ),
    const LobbyRestSpot(
      id: 'rest_sports_bench_4',
      label: 'Badminton South Bench',
      room: LobbyRoomId.sportsComplex,
      x: 264,
      y: 882,
      facing: AvatarFacing.up,
      canSleepFlat: false,
      standX: 264,
      standY: 842,
    ),
    const LobbyRestSpot(
      id: 'rest_sports_bench_5',
      label: 'Gym South Bench',
      room: LobbyRoomId.sportsComplex,
      x: 488,
      y: 882,
      facing: AvatarFacing.up,
      canSleepFlat: false,
      standX: 488,
      standY: 842,
    ),
    const LobbyRestSpot(
      id: 'rest_sports_bench_6',
      label: 'East Sideline Bench',
      room: LobbyRoomId.sportsComplex,
      x: 920,
      y: 882,
      facing: AvatarFacing.up,
      canSleepFlat: false,
      standX: 920,
      standY: 842,
    ),
    // South Windowed Hallway Benches
    const LobbyRestSpot(
      id: 'rest_promenade_bench_l',
      label: 'West Window Bench',
      room: LobbyRoomId.southPromenade,
      x: 592,
      y: 482,
      facing: AvatarFacing.right,
      canSleepFlat: false,
      standX: 644,
      standY: 482,
    ),
    const LobbyRestSpot(
      id: 'rest_promenade_bench_r',
      label: 'East Window Bench',
      room: LobbyRoomId.southPromenade,
      x: 936,
      y: 482,
      facing: AvatarFacing.left,
      canSleepFlat: false,
      standX: 884,
      standY: 482,
    ),
    // Campus Park Benches (6 shaded benches!)
    const LobbyRestSpot(
      id: 'rest_park_bench_1',
      label: 'North-West Fountain Bench',
      room: LobbyRoomId.park,
      x: 580,
      y: 288,
      facing: AvatarFacing.down,
      canSleepFlat: true,
      standX: 580,
      standY: 328,
    ),
    const LobbyRestSpot(
      id: 'rest_park_bench_2',
      label: 'North-East Fountain Bench',
      room: LobbyRoomId.park,
      x: 956,
      y: 288,
      facing: AvatarFacing.down,
      canSleepFlat: true,
      standX: 956,
      standY: 328,
    ),
    const LobbyRestSpot(
      id: 'rest_park_bench_3',
      label: 'South-West Fountain Bench',
      room: LobbyRoomId.park,
      x: 580,
      y: 670,
      facing: AvatarFacing.up,
      canSleepFlat: true,
      standX: 580,
      standY: 630,
    ),
    const LobbyRestSpot(
      id: 'rest_park_bench_4',
      label: 'South-East Fountain Bench',
      room: LobbyRoomId.park,
      x: 956,
      y: 670,
      facing: AvatarFacing.up,
      canSleepFlat: true,
      standX: 956,
      standY: 630,
    ),
    const LobbyRestSpot(
      id: 'rest_park_bench_5',
      label: 'Hotdog Cart Shade Bench',
      room: LobbyRoomId.park,
      x: 320,
      y: 622,
      facing: AvatarFacing.up,
      canSleepFlat: false,
      standX: 320,
      standY: 582,
    ),
    const LobbyRestSpot(
      id: 'rest_park_bench_6',
      label: 'Palamig Stand Shade Bench',
      room: LobbyRoomId.park,
      x: 1212,
      y: 622,
      facing: AvatarFacing.up,
      canSleepFlat: false,
      standX: 1212,
      standY: 582,
    ),
    // Cafeteria Dining Seats (aligned cleanly to 160x96 dining table chairs!)
    const LobbyRestSpot(
      id: 'rest_canteen_table_1',
      label: 'Cafeteria Table 1A',
      room: LobbyRoomId.canteen,
      x: 432,
      y: 534,
      facing: AvatarFacing.up,
      canSleepFlat: false,
      standX: 432,
      standY: 576,
    ),
    const LobbyRestSpot(
      id: 'rest_canteen_table_2',
      label: 'Cafeteria Table 1B',
      room: LobbyRoomId.canteen,
      x: 500,
      y: 534,
      facing: AvatarFacing.up,
      canSleepFlat: false,
      standX: 500,
      standY: 576,
    ),
    const LobbyRestSpot(
      id: 'rest_canteen_table_3',
      label: 'Cafeteria Table 2A',
      room: LobbyRoomId.canteen,
      x: 432,
      y: 766,
      facing: AvatarFacing.up,
      canSleepFlat: false,
      standX: 432,
      standY: 808,
    ),
    const LobbyRestSpot(
      id: 'rest_canteen_table_4',
      label: 'Cafeteria Table 3A',
      room: LobbyRoomId.canteen,
      x: 880,
      y: 766,
      facing: AvatarFacing.up,
      canSleepFlat: false,
      standX: 880,
      standY: 808,
    ),
  ];

  // Add all 16 Grade 11 + 16 Grade 12 Personal Claimable Desks!
  for (final g in kClassroomDeskGeometries) {
    list.add(
      LobbyRestSpot(
        id: g.spotId,
        label: g.shortLabel,
        room: g.room,
        x: g.chairCenter.dx,
        y: g.chairCenter.dy,
        facing: AvatarFacing.up,
        canSleepFlat: false,
        standX: g.chairCenter.dx,
        standY: g.chairCenter.dy + 34.0,
      ),
    );
  }
  return list;
}

final List<LobbyRestSpot> kV3LobbyRestSpots =
    List<LobbyRestSpot>.unmodifiable(_buildV3RestSpots());

// ═══════════════════════════════════════════════════════════════════════════
//  INTERACTIVE ZONES & DOOR GRAPH ACROSS ALL 9 ROOMS
// ═══════════════════════════════════════════════════════════════════════════

const List<InteractiveZone> kV3CampusZones = <InteractiveZone>[
  // ── 1. MAIN LOBBY (Spawn • Quest Giver ONLY, NO NPC Teachers!) ─────────
  InteractiveZone(
    id: 'quest_counter',
    label: 'Quest Counter (Aiko)',
    subtitle: 'View SHS Quest Activities & Earn XP Badges',
    kind: InteractiveZoneKind.questCounter,
    room: LobbyRoomId.mainLobby,
    x: 768,
    y: 238,
    radius: 92,
    accentColor: 0xFFEAB308,
  ),
  InteractiveZone(
    id: 'bulletin_board',
    label: 'Campus Bulletin',
    subtitle: 'MIS-SHS Campus Map & Announcements',
    kind: InteractiveZoneKind.bulletinBoard,
    room: LobbyRoomId.mainLobby,
    x: 360,
    y: 126,
    radius: 78,
    accentColor: 0xFF38BDF8,
  ),
  InteractiveZone(
    id: 'story_bookshelf_portal',
    label: 'Chronicles of the Sovereign',
    subtitle: 'Enter the 2D Philippine History Story RPG',
    kind: InteractiveZoneKind.storyBookshelfPortal,
    room: LobbyRoomId.mainLobby,
    x: 1136,
    y: 162,
    radius: 86,
    accentColor: 0xFFFACC15,
  ),
  InteractiveZone(
    id: 'door_lobby_to_sports',
    label: 'Sports Complex',
    subtitle: 'Sepak Takraw, Badminton, Table Tennis & Benches',
    kind: InteractiveZoneKind.doorPortal,
    room: LobbyRoomId.mainLobby,
    x: 204,
    y: 512,
    radius: 84,
    accentColor: 0xFF0EA5E9,
    targetRoom: LobbyRoomId.sportsComplex,
    targetSpawn: Offset(1320, 512),
  ),
  InteractiveZone(
    id: 'door_lobby_to_hallway',
    label: 'Academic Hallway',
    subtitle: 'To Grade 11, Grade 12 Classrooms & Faculty Office',
    kind: InteractiveZoneKind.doorPortal,
    room: LobbyRoomId.mainLobby,
    x: 1332,
    y: 512,
    radius: 84,
    accentColor: 0xFFD97706,
    targetRoom: LobbyRoomId.academicHallway,
    targetSpawn: Offset(164, 512),
  ),
  InteractiveZone(
    id: 'door_lobby_to_south_hall',
    label: 'Park Hallway',
    subtitle: 'Short Windowed Walkway to Campus Park',
    kind: InteractiveZoneKind.doorPortal,
    room: LobbyRoomId.mainLobby,
    x: 768,
    y: 904,
    radius: 84,
    accentColor: 0xFF10B981,
    targetRoom: LobbyRoomId.southPromenade,
    targetSpawn: Offset(768, 244),
  ),

  // ── 2. EAST ACADEMIC HALLWAY (3 Doors: Top G11, Bottom G12, End Faculty) ─
  InteractiveZone(
    id: 'door_hallway_to_lobby',
    label: 'Main Lobby',
    subtitle: 'Return to Main School Lobby',
    kind: InteractiveZoneKind.doorPortal,
    room: LobbyRoomId.academicHallway,
    x: 108,
    y: 512,
    radius: 84,
    accentColor: 0xFF38BDF8,
    targetRoom: LobbyRoomId.mainLobby,
    targetSpawn: Offset(1264, 512),
  ),
  InteractiveZone(
    id: 'door_hallway_to_g11',
    label: 'Grade 11 Classroom',
    subtitle: 'Grade 11 Reviewer Chests & Claimable Desks',
    kind: InteractiveZoneKind.doorPortal,
    room: LobbyRoomId.academicHallway,
    x: 640,
    y: 312,
    radius: 84,
    accentColor: 0xFFF59E0B,
    targetRoom: LobbyRoomId.classroom,
    targetSpawn: Offset(768, 856),
  ),
  InteractiveZone(
    id: 'door_hallway_to_g12',
    label: 'Grade 12 Classroom',
    subtitle: 'Grade 12 Reviewer Chests & Claimable Desks',
    kind: InteractiveZoneKind.doorPortal,
    room: LobbyRoomId.academicHallway,
    x: 640,
    y: 744,
    radius: 84,
    accentColor: 0xFF10B981,
    targetRoom: LobbyRoomId.grade12Classroom,
    targetSpawn: Offset(768, 192),
  ),
  InteractiveZone(
    id: 'door_hallway_to_faculty',
    label: 'Faculty Office',
    subtitle: 'Consult Teachers & Subject AI Mentors',
    kind: InteractiveZoneKind.doorPortal,
    room: LobbyRoomId.academicHallway,
    x: 1426,
    y: 512,
    radius: 84,
    accentColor: 0xFFA855F7,
    targetRoom: LobbyRoomId.facultyRoom,
    targetSpawn: Offset(256, 512),
  ),

  // ── 3. GRADE 11 CLASSROOM (Top Door) ───────────────────────────────────
  InteractiveZone(
    id: 'door_g11_to_hallway',
    label: 'Academic Hallway',
    subtitle: 'Exit to Academic Hallway',
    kind: InteractiveZoneKind.doorPortal,
    room: LobbyRoomId.classroom,
    x: 768,
    y: 920,
    radius: 84,
    accentColor: 0xFFD97706,
    targetRoom: LobbyRoomId.academicHallway,
    targetSpawn: Offset(640, 382),
  ),
  InteractiveZone(
    id: 'g11_podium',
    label: 'Grade 11 Podium',
    subtitle: 'View Grade 11 Activities & Homeroom Guide',
    kind: InteractiveZoneKind.classroomPodium,
    room: LobbyRoomId.classroom,
    x: 528,
    y: 176,
    radius: 84,
    accentColor: 0xFFF59E0B,
  ),

  // ── 4. GRADE 12 CLASSROOM (Bottom Door) ────────────────────────────────
  InteractiveZone(
    id: 'door_g12_to_hallway',
    label: 'Academic Hallway',
    subtitle: 'Exit to Academic Hallway',
    kind: InteractiveZoneKind.doorPortal,
    room: LobbyRoomId.grade12Classroom,
    x: 768,
    y: 134,
    radius: 84,
    accentColor: 0xFFD97706,
    targetRoom: LobbyRoomId.academicHallway,
    targetSpawn: Offset(640, 676),
  ),
  InteractiveZone(
    id: 'g12_podium',
    label: 'Grade 12 Podium',
    subtitle: 'View Grade 12 Activities & Homeroom Guide',
    kind: InteractiveZoneKind.classroomPodium,
    room: LobbyRoomId.grade12Classroom,
    x: 528,
    y: 176,
    radius: 84,
    accentColor: 0xFF10B981,
  ),

  // ── 5. FACULTY OFFICE (End of Hallway Door) ────────────────────────────
  InteractiveZone(
    id: 'door_faculty_to_hallway',
    label: 'Academic Hallway',
    subtitle: 'Return to Academic Hallway',
    kind: InteractiveZoneKind.doorPortal,
    room: LobbyRoomId.facultyRoom,
    x: 204,
    y: 512,
    radius: 84,
    accentColor: 0xFFD97706,
    targetRoom: LobbyRoomId.academicHallway,
    targetSpawn: Offset(1352, 512),
  ),
  InteractiveZone(
    id: 'teacher_corner',
    label: "Sir Jim Mark's Desk",
    subtitle: 'Faculty Advisory & Link Management Console',
    kind: InteractiveZoneKind.teacherCorner,
    room: LobbyRoomId.facultyRoom,
    x: 1184,
    y: 316,
    radius: 94,
    accentColor: 0xFFA855F7,
  ),
  // Spaced AI Subject Teachers stationed cleanly inside Faculty Office!
  InteractiveZone(
    id: 'small_chest_1',
    label: 'Guro Lakambini (PKLP)',
    subtitle: 'PKLP Study Chat & Daily Exam (+25 XP)',
    kind: InteractiveZoneKind.smallMysteryChest,
    room: LobbyRoomId.facultyRoom,
    x: 464,
    y: 332,
    radius: 96,
    accentColor: 0xFFF97316,
  ),
  InteractiveZone(
    id: 'small_chest_2',
    label: 'Atty. Laurel (PPG)',
    subtitle: 'PPG Study Chat & Daily Exam (+25 XP)',
    kind: InteractiveZoneKind.smallMysteryChest,
    room: LobbyRoomId.facultyRoom,
    x: 832,
    y: 332,
    radius: 96,
    accentColor: 0xFFF59E0B,
  ),
  InteractiveZone(
    id: 'small_chest_3',
    label: 'Dr. Jocano (UCSP)',
    subtitle: 'UCSP Study Chat & Daily Exam (+25 XP)',
    kind: InteractiveZoneKind.smallMysteryChest,
    room: LobbyRoomId.facultyRoom,
    x: 464,
    y: 664,
    radius: 96,
    accentColor: 0xFF10B981,
  ),
  InteractiveZone(
    id: 'small_chest_8',
    label: 'Dr. Miriam (PPG & UCSP)',
    subtitle: 'Constitutional & Social Science Quiz (+25 XP)',
    kind: InteractiveZoneKind.smallMysteryChest,
    room: LobbyRoomId.facultyRoom,
    x: 832,
    y: 664,
    radius: 96,
    accentColor: 0xFFA855F7,
  ),

  // ── 6. SPORTS COMPLEX (Left Door of Main Lobby) ────────────────────────
  InteractiveZone(
    id: 'door_sports_to_lobby',
    label: 'Main Lobby',
    subtitle: 'Return to Main School Lobby',
    kind: InteractiveZoneKind.doorPortal,
    room: LobbyRoomId.sportsComplex,
    x: 1392,
    y: 512,
    radius: 84,
    accentColor: 0xFF38BDF8,
    targetRoom: LobbyRoomId.mainLobby,
    targetSpawn: Offset(272, 512),
  ),
  InteractiveZone(
    id: 'sport_sepak_left',
    label: 'Play Sepak Takraw',
    subtitle: 'Watch your avatar rally with sipa kicks & spikes!',
    kind: InteractiveZoneKind.sportsCourt,
    room: LobbyRoomId.sportsComplex,
    x: 312,
    y: 314,
    radius: 96,
    accentColor: 0xFFF59E0B,
  ),
  InteractiveZone(
    id: 'sport_sepak_right',
    label: 'Play Sepak Takraw (Right)',
    subtitle: 'Join the opposite side of the Takraw net!',
    kind: InteractiveZoneKind.sportsCourt,
    room: LobbyRoomId.sportsComplex,
    x: 488,
    y: 314,
    radius: 96,
    accentColor: 0xFFF59E0B,
  ),
  InteractiveZone(
    id: 'sport_badminton_left',
    label: 'Play Badminton',
    subtitle: 'Watch your avatar smash & clear the shuttlecock!',
    kind: InteractiveZoneKind.sportsCourt,
    room: LobbyRoomId.sportsComplex,
    x: 306,
    y: 682,
    radius: 96,
    accentColor: 0xFF10B981,
  ),
  InteractiveZone(
    id: 'sport_badminton_right',
    label: 'Play Badminton (Right)',
    subtitle: 'Rally across the Badminton net with friends!',
    kind: InteractiveZoneKind.sportsCourt,
    room: LobbyRoomId.sportsComplex,
    x: 494,
    y: 682,
    radius: 96,
    accentColor: 0xFF10B981,
  ),
  InteractiveZone(
    id: 'sport_tt_left',
    label: 'Play Table Tennis',
    subtitle: 'Watch your avatar play a fast ping-pong rally!',
    kind: InteractiveZoneKind.sportsCourt,
    room: LobbyRoomId.sportsComplex,
    x: 860,
    y: 496,
    radius: 92,
    accentColor: 0xFF38BDF8,
  ),
  InteractiveZone(
    id: 'sport_tt_right',
    label: 'Play Table Tennis (Right)',
    subtitle: 'Join the opposite side of the ping-pong table!',
    kind: InteractiveZoneKind.sportsCourt,
    room: LobbyRoomId.sportsComplex,
    x: 1040,
    y: 496,
    radius: 92,
    accentColor: 0xFF38BDF8,
  ),

  // ── 7. SOUTH WINDOWED HALLWAY (Bottom Door of Main Lobby -> Park) ──────
  InteractiveZone(
    id: 'door_south_hall_to_lobby',
    label: 'Main Lobby',
    subtitle: 'Return to Main School Lobby',
    kind: InteractiveZoneKind.doorPortal,
    room: LobbyRoomId.southPromenade,
    x: 768,
    y: 188,
    radius: 84,
    accentColor: 0xFF38BDF8,
    targetRoom: LobbyRoomId.mainLobby,
    targetSpawn: Offset(768, 842),
  ),
  InteractiveZone(
    id: 'door_south_hall_to_park',
    label: 'Campus Park',
    subtitle: 'Step outside to the Fountain, Trees & Street Vendors',
    kind: InteractiveZoneKind.doorPortal,
    room: LobbyRoomId.southPromenade,
    x: 768,
    y: 822,
    radius: 84,
    accentColor: 0xFF10B981,
    targetRoom: LobbyRoomId.park,
    targetSpawn: Offset(768, 200),
  ),

  // ── 8. CAMPUS PARK (Fountain + Fishes, Trees, Hotdog & Palamig, Cafe) ──
  InteractiveZone(
    id: 'door_park_to_south_hall',
    label: 'Park Hallway',
    subtitle: 'Walk back inside to Main Lobby',
    kind: InteractiveZoneKind.doorPortal,
    room: LobbyRoomId.park,
    x: 768,
    y: 132,
    radius: 84,
    accentColor: 0xFF38BDF8,
    targetRoom: LobbyRoomId.southPromenade,
    targetSpawn: Offset(768, 756),
  ),
  InteractiveZone(
    id: 'vendor_hotdog',
    label: 'Pinoy Hotdog Cart',
    subtitle: 'Buy Hotdog on Stick, Waffle Dog & Footlong from Kuya Jun!',
    kind: InteractiveZoneKind.streetVendorHotdog,
    room: LobbyRoomId.park,
    x: 348,
    y: 492,
    radius: 96,
    accentColor: 0xFFEF4444,
  ),
  InteractiveZone(
    id: 'vendor_palamig',
    label: 'Palamig Vendor Cart',
    subtitle: "Buy Sago't Gulaman, Buko Pandan & Calamansi Palamig!",
    kind: InteractiveZoneKind.streetVendorPalamig,
    room: LobbyRoomId.park,
    x: 1188,
    y: 492,
    radius: 96,
    accentColor: 0xFF0EA5E9,
  ),
  InteractiveZone(
    id: 'door_park_to_cafeteria',
    label: 'The Cafeteria',
    subtitle: 'Buy Foods, Wardrobe Upgrades & Classroom Desk Upgrades',
    kind: InteractiveZoneKind.doorPortal,
    room: LobbyRoomId.park,
    x: 768,
    y: 924,
    radius: 88,
    accentColor: 0xFFF97316,
    targetRoom: LobbyRoomId.canteen,
    targetSpawn: Offset(768, 200),
  ),

  // ── 9. THE CAFETERIA (Foods + Wardrobe Upgrades + Desk Upgrades) ───────
  InteractiveZone(
    id: 'door_cafeteria_to_park',
    label: 'Campus Park',
    subtitle: 'Step back out to Campus Park',
    kind: InteractiveZoneKind.doorPortal,
    room: LobbyRoomId.canteen,
    x: 768,
    y: 132,
    radius: 84,
    accentColor: 0xFF10B981,
    targetRoom: LobbyRoomId.park,
    targetSpawn: Offset(768, 852),
  ),
  InteractiveZone(
    id: 'cafeteria_food_counter',
    label: 'Cafeteria Food Counter',
    subtitle: 'Buy Meals, Snacks & Drinks from Chef Marco',
    kind: InteractiveZoneKind.vendingMachine,
    room: LobbyRoomId.canteen,
    x: 368,
    y: 266,
    radius: 96,
    accentColor: 0xFFF97316,
  ),
  InteractiveZone(
    id: 'cafeteria_wardrobe_counter',
    label: 'Wardrobe Boutique',
    subtitle: 'Buy & Equip Avatar Outfits, Hair, Hats & Accessories',
    kind: InteractiveZoneKind.cafeteriaWardrobe,
    room: LobbyRoomId.canteen,
    x: 1184,
    y: 266,
    radius: 96,
    accentColor: 0xFFA855F7,
  ),
  InteractiveZone(
    id: 'cafeteria_desk_counter',
    label: 'Desk Upgrades Workshop',
    subtitle: 'Buy Chairs, Mats, Lamps & Props for Your Classroom Desk',
    kind: InteractiveZoneKind.cafeteriaDeskUpgrades,
    room: LobbyRoomId.canteen,
    x: 1152,
    y: 582,
    radius: 96,
    accentColor: 0xFFEAB308,
  ),
  InteractiveZone(
    id: 'radio_base',
    label: 'Cafeteria Radio Jukebox',
    subtitle: 'Tune Campus Lofi & OPM Streams (1-Hour Lock)',
    kind: InteractiveZoneKind.radioBase,
    room: LobbyRoomId.canteen,
    x: 244,
    y: 622,
    radius: 86,
    accentColor: 0xFF38BDF8,
  ),
];

// ═══════════════════════════════════════════════════════════════════════════
//  SOLID COLLISION RECTANGLES FOR ALL 9 ROOMS
// ═══════════════════════════════════════════════════════════════════════════

List<Rect> _buildV3RoomSolids(LobbyRoomId room) {
  final solids = <Rect>[];
  final bounds = room.roomBounds;

  // Perimeter boundary walls
  solids.add(Rect.fromLTWH(0, 0, kLobbyWorldWidth, bounds.top + 12));
  solids.add(Rect.fromLTWH(0, 0, bounds.left, kLobbyWorldHeight));
  solids.add(
    Rect.fromLTWH(
      bounds.right,
      0,
      kLobbyWorldWidth - bounds.right,
      kLobbyWorldHeight,
    ),
  );
  solids.add(
    Rect.fromLTWH(
      0,
      bounds.bottom,
      kLobbyWorldWidth,
      kLobbyWorldHeight - bounds.bottom,
    ),
  );

  switch (room) {
    case LobbyRoomId.mainLobby:
      solids.add(const Rect.fromLTWH(688, 174, 160, 56)); // Quest Giver Desk
      solids.add(const Rect.fromLTWH(1070, 96, 138, 60)); // Bookshelf
      solids.add(const Rect.fromLTWH(318, 712, 68, 46)); // West Sofa
      solids.add(const Rect.fromLTWH(1054, 712, 68, 46)); // East Sofa
      break;
    case LobbyRoomId.academicHallway:
      solids.add(const Rect.fromLTWH(238, 268, 138, 52)); // West lockers
      solids.add(const Rect.fromLTWH(918, 268, 138, 52)); // East lockers
      solids.add(const Rect.fromLTWH(286, 696, 68, 36));
      solids.add(const Rect.fromLTWH(958, 696, 68, 36));
      break;
    case LobbyRoomId.classroom:
      solids.add(const Rect.fromLTWH(448, 126, 160, 52)); // Podium desk
      for (final d in kGrade11DeskGeometries) {
        solids.add(Rect.fromLTWH(d.deskRect.left + 4, d.deskRect.top + 6, 88, 38));
      }
      break;
    case LobbyRoomId.grade12Classroom:
      solids.add(const Rect.fromLTWH(448, 126, 160, 52)); // Podium desk
      for (final d in kGrade12DeskGeometries) {
        solids.add(Rect.fromLTWH(d.deskRect.left + 4, d.deskRect.top + 6, 88, 38));
      }
      break;
    case LobbyRoomId.facultyRoom:
      solids.add(const Rect.fromLTWH(384, 256, 160, 52));
      solids.add(const Rect.fromLTWH(752, 256, 160, 52));
      solids.add(const Rect.fromLTWH(384, 588, 160, 52));
      solids.add(const Rect.fromLTWH(752, 588, 160, 52));
      solids.add(const Rect.fromLTWH(1104, 252, 160, 52));
      solids.add(const Rect.fromLTWH(1118, 646, 68, 46)); // Lounge sofa
      solids.add(const Rect.fromLTWH(1118, 728, 68, 36)); // Coffee table
      break;
    case LobbyRoomId.sportsComplex:
      // Ping-pong table solid center (players stand cleanly on left/right sides!)
      solids.add(const Rect.fromLTWH(896, 466, 108, 60));
      // Top & bottom spectator bench bodies (64x48)
      solids.add(const Rect.fromLTWH(224, 106, 64, 34));
      solids.add(const Rect.fromLTWH(448, 106, 64, 34));
      solids.add(const Rect.fromLTWH(880, 106, 64, 34));
      solids.add(const Rect.fromLTWH(224, 868, 64, 34));
      solids.add(const Rect.fromLTWH(448, 868, 64, 34));
      solids.add(const Rect.fromLTWH(880, 868, 64, 34));
      break;
    case LobbyRoomId.southPromenade:
      solids.add(const Rect.fromLTWH(552, 468, 64, 38));
      solids.add(const Rect.fromLTWH(896, 468, 64, 38));
      break;
    case LobbyRoomId.park:
      // Central Stone Fountain & Koi Pond (walk smoothly around it!)
      solids.add(const Rect.fromLTWH(640, 396, 256, 168));
      // Street Vendor Carts
      solids.add(const Rect.fromLTWH(300, 412, 96, 56)); // Hotdog Cart
      solids.add(const Rect.fromLTWH(1140, 412, 96, 56)); // Palamig Cart
      // Tree trunks (small base colliders so avatars can walk beneath canopy!)
      for (final t in kParkSwayingTrees) {
        solids.add(
          Rect.fromCenter(
            center: Offset(t.basePos.dx, t.basePos.dy - 4),
            width: 28,
            height: 20,
          ),
        );
      }
      break;
    case LobbyRoomId.canteen:
      solids.add(const Rect.fromLTWH(184, 178, 352, 58)); // Food Counter + Venders
      solids.add(const Rect.fromLTWH(1088, 184, 160, 56)); // Wardrobe Counter
      solids.add(const Rect.fromLTWH(1088, 516, 160, 56)); // Desk Workshop Counter
      solids.add(const Rect.fromLTWH(388, 444, 152, 58)); // Dining Table 1
      solids.add(const Rect.fromLTWH(388, 676, 152, 58)); // Dining Table 2
      solids.add(const Rect.fromLTWH(836, 676, 152, 58)); // Dining Table 3
      break;
  }

  return solids;
}

/// Anchors for Grade 11 and Grade 12 Subject Reviewer Chests lined neatly along
/// the East Alcove of each classroom (`x = 1264`, spaced cleanly by `112px`).
Offset classroomSubjectChestPosition(int index) {
  const ys = <double>[236, 356, 476, 596, 716, 824];
  final idx = index.clamp(0, ys.length - 1);
  return Offset(1264, ys[idx]);
}
