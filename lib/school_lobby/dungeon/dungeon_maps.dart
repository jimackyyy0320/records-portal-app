import 'dungeon_enemies.dart';
import 'dungeon_missions.dart';
import 'dungeon_models.dart';

/// Metadata describing one of the 7 Historical Era Metroidvania Dungeons.
class DungeonActWorldSpec {
  final int actNumber;
  final String title;
  final String eraYear;
  final String subtitle;
  final String entryChamberId;
  final String sanctuaryChamberId;
  final String bossChamberId;
  final String bossId;
  final String charterSealName;
  final DungeonSilkSkillId? unlockedSkillOnClear;
  final List<String> chamberIds;

  const DungeonActWorldSpec({
    required this.actNumber,
    required this.title,
    required this.eraYear,
    required this.subtitle,
    required this.entryChamberId,
    required this.sanctuaryChamberId,
    required this.bossChamberId,
    required this.bossId,
    required this.charterSealName,
    this.unlockedSkillOnClear,
    required this.chamberIds,
  });
}

/// Reward granted when opening a dungeon Treasure Chest (`'K'`).
class DungeonChestRewardSpec {
  final String id;
  final String title;
  final String description;
  final int shards;
  final String? unlockCharmId;
  final bool grantsResolveMaskShard;
  final bool grantsSilkSpoolBoost;
  final int bonusElixirs;

  const DungeonChestRewardSpec({
    required this.id,
    required this.title,
    required this.description,
    this.shards = 35,
    this.unlockCharmId,
    this.grantsResolveMaskShard = false,
    this.grantsSilkSpoolBoost = false,
    this.bonusElixirs = 0,
  });
}

/// *Saligang Tala* historical lore tablet inscribed inside dungeon chambers (`'L'`).
class DungeonLoreTabletSpec {
  final String id;
  final int actNumber;
  final String title;
  final String eraTag;
  final String body;
  final String constitutionLink;

  const DungeonLoreTabletSpec({
    required this.id,
    required this.actNumber,
    required this.title,
    required this.eraTag,
    required this.body,
    required this.constitutionLink,
  });
}

// ═══════════════════════════════════════════════════════════════════════════
//  ALL 7 ERA DUNGEON ACTS (35 3X-EXPANDED METROIDVANIA CHAMBERS TOTAL)
// ═══════════════════════════════════════════════════════════════════════════

const List<DungeonActWorldSpec> kDungeonActWorlds = <DungeonActWorldSpec>[
  DungeonActWorldSpec(
    actNumber: 1,
    title: 'Coastal Caverns of the Barangay',
    eraYear: 'Pre-1565',
    subtitle: 'Tidal Grottoes & Sanduguan Altar',
    entryChamberId: 'act1_c1_shore',
    sanctuaryChamberId: 'act1_c3_sanctuary',
    bossChamberId: 'act1_c5_boss_sanduguan',
    bossId: 'boss_datu_makisig',
    charterSealName: 'Seal of the Sanduguan',
    unlockedSkillOnClear: DungeonSilkSkillId.sanduguanThread,
    chamberIds: <String>[
      'act1_c1_shore',
      'act1_c2_grotto',
      'act1_c3_sanctuary',
      'act1_c4_gauntlet',
      'act1_c5_boss_sanduguan',
    ],
  ),
  DungeonActWorldSpec(
    actNumber: 2,
    title: 'Intramuros Belltower & Citadel',
    eraYear: '1565–1896',
    subtitle: 'Stone Ramparts, Spanish Garrison & Press Vaults',
    entryChamberId: 'act2_c1_gates',
    sanctuaryChamberId: 'act2_c3_sanctuary',
    bossChamberId: 'act2_c5_boss_valdes',
    bossId: 'boss_valdes',
    charterSealName: 'Seal of La Solidaridad',
    unlockedSkillOnClear: DungeonSilkSkillId.scalesTempest,
    chamberIds: <String>[
      'act2_c1_gates',
      'act2_c2_belltower',
      'act2_c3_sanctuary',
      'act2_c4_mateo_courtyard',
      'act2_c5_boss_valdes',
    ],
  ),
  DungeonActWorldSpec(
    actNumber: 3,
    title: 'Malolos Catacombs & Barasoain Crypt',
    eraYear: '1898–1899',
    subtitle: 'Candlelit Nave & First Republic Vaults',
    entryChamberId: 'act3_c1_nave',
    sanctuaryChamberId: 'act3_c3_sanctuary',
    bossChamberId: 'act3_c5_boss_calderon',
    bossId: 'boss_calderon',
    charterSealName: 'Seal of the Malolos Republic',
    unlockedSkillOnClear: DungeonSilkSkillId.habeasAegis,
    chamberIds: <String>[
      'act3_c1_nave',
      'act3_c2_catacombs',
      'act3_c3_sanctuary',
      'act3_c4_switch_crypt',
      'act3_c5_boss_calderon',
    ],
  ),
  DungeonActWorldSpec(
    actNumber: 4,
    title: 'Commonwealth Sky-Bridges',
    eraYear: '1935–1941',
    subtitle: 'Art-Deco Viaducts & Clockwork Towers',
    entryChamberId: 'act4_c1_viaduct',
    sanctuaryChamberId: 'act4_c3_sanctuary',
    bossChamberId: 'act4_c5_boss_warden',
    bossId: 'boss_commonwealth_warden',
    charterSealName: 'Seal of Checks & Balances',
    chamberIds: <String>[
      'act4_c1_viaduct',
      'act4_c2_clocktower',
      'act4_c3_sanctuary',
      'act4_c4_sky_gauntlet',
      'act4_c5_boss_warden',
    ],
  ),
  DungeonActWorldSpec(
    actNumber: 5,
    title: 'Corregidor Malinta Bunkers',
    eraYear: '1942–1945',
    subtitle: 'Fortified Tunnels, Katana Garrisons & Artillery Trenches',
    entryChamberId: 'act5_c1_tunnel',
    sanctuaryChamberId: 'act5_c3_sanctuary',
    bossChamberId: 'act5_c5_boss_commander',
    bossId: 'boss_imperial_commander',
    charterSealName: 'Seal of Unbroken Sovereignty',
    chamberIds: <String>[
      'act5_c1_tunnel',
      'act5_c2_trenches',
      'act5_c3_sanctuary',
      'act5_c4_mateo_bunker',
      'act5_c5_boss_commander',
    ],
  ),
  DungeonActWorldSpec(
    actNumber: 6,
    title: 'The Obsidian Vault of Martial Law',
    eraYear: '1972–1986',
    subtitle: 'Blackout Checkpoints & Panopticon Shaft',
    entryChamberId: 'act6_c1_precinct',
    sanctuaryChamberId: 'act6_c3_sanctuary',
    bossChamberId: 'act6_c5_boss_censor',
    bossId: 'boss_iron_censor',
    charterSealName: 'Seal of Habeas Corpus',
    unlockedSkillOnClear: DungeonSilkSkillId.sovereignSunburst,
    chamberIds: <String>[
      'act6_c1_precinct',
      'act6_c2_panopticon',
      'act6_c3_sanctuary',
      'act6_c4_vault_gauntlet',
      'act6_c5_boss_censor',
    ],
  ),
  DungeonActWorldSpec(
    actNumber: 7,
    title: 'Golden Altar of the 1987 Charter',
    eraYear: '1987–Present',
    subtitle: 'Steps of People Power & Sovereign Trial',
    entryChamberId: 'act7_c1_ascension',
    sanctuaryChamberId: 'act7_c3_sanctuary',
    bossChamberId: 'act7_c5_boss_sovereign',
    bossId: 'boss_sovereign_guardian',
    charterSealName: 'Crown of the 1987 Charter',
    chamberIds: <String>[
      'act7_c1_ascension',
      'act7_c2_scales',
      'act7_c3_sanctuary',
      'act7_c4_hall_of_charters',
      'act7_c5_boss_sovereign',
    ],
  ),
];

// ═══════════════════════════════════════════════════════════════════════════
//  CHEST REWARDS & SALIGANG TALA LORE TABLETS
// ═══════════════════════════════════════════════════════════════════════════

const Map<String, DungeonChestRewardSpec> kDungeonChestRewards =
    <String, DungeonChestRewardSpec>{
  'chest_act1_secret_shore': DungeonChestRewardSpec(
    id: 'chest_act1_secret_shore',
    title: 'Tide-Carved Charm Casket',
    description: 'Unlocks the Magnet Shard Charm & grants 35 Archipelago Shards.',
    shards: 35,
    unlockCharmId: 'magnet_shard',
  ),
  'chest_act1_sanctuary_cache': DungeonChestRewardSpec(
    id: 'chest_act1_sanctuary_cache',
    title: 'Babaylan Vitality Vessel',
    description: 'Grants +1 Max Resolve Mask Shard & 1 Resolve Elixir.',
    shards: 25,
    grantsResolveMaskShard: true,
    bonusElixirs: 1,
  ),
  'chest_act2_rampart_secret': DungeonChestRewardSpec(
    id: 'chest_act2_rampart_secret',
    title: 'Intramuros Duelist Reliquary',
    description: 'Unlocks Quick-Slash Bolo Charm & grants 45 Archipelago Shards.',
    shards: 45,
    unlockCharmId: 'quick_slash_bolo',
  ),
  'chest_act2_press_vault': DungeonChestRewardSpec(
    id: 'chest_act2_press_vault',
    title: 'La Solidaridad Silk Spool',
    description: 'Unlocks Scholar\'s Silk Charm & expands Max Silk Spool.',
    shards: 40,
    unlockCharmId: 'scholars_silk',
    grantsSilkSpoolBoost: true,
  ),
  'chest_act3_nave_relic': DungeonChestRewardSpec(
    id: 'chest_act3_nave_relic',
    title: 'Barasoain Needle Case',
    description: 'Unlocks Long-Needle Reach Charm & grants 55 Archipelago Shards.',
    shards: 55,
    unlockCharmId: 'long_needle',
  ),
  'chest_act3_assembly_vault': DungeonChestRewardSpec(
    id: 'chest_act3_assembly_vault',
    title: 'Malolos Sanctuary Elixir Crate',
    description: 'Unlocks Babaylan Fast-Bind Charm & grants +1 Resolve Elixir.',
    shards: 50,
    unlockCharmId: 'babaylan_bind',
    bonusElixirs: 1,
  ),
  'chest_act4_viaduct_cache': DungeonChestRewardSpec(
    id: 'chest_act4_viaduct_cache',
    title: 'Sky-Bridge Acrobatic Greaves',
    description: 'Unlocks Double-Pogo Boots Charm & grants 65 Archipelago Shards.',
    shards: 65,
    unlockCharmId: 'double_pogo_boots',
  ),
  'chest_act4_concourse_vault': DungeonChestRewardSpec(
    id: 'chest_act4_concourse_vault',
    title: 'Commonwealth Resolve Shard',
    description: 'Grants +1 Max Resolve Mask Shard & 60 Archipelago Shards.',
    shards: 60,
    grantsResolveMaskShard: true,
  ),
  'chest_act5_armory_secret': DungeonChestRewardSpec(
    id: 'chest_act5_armory_secret',
    title: 'Malinta Iron Parry Crest',
    description: 'Unlocks Iron Parry Crest Charm & grants 75 Archipelago Shards.',
    shards: 75,
    unlockCharmId: 'iron_parry_crest',
  ),
  'chest_act5_radio_cache': DungeonChestRewardSpec(
    id: 'chest_act5_radio_cache',
    title: 'Corregidor Supply Trunk',
    description: 'Expands Max Silk Spool & grants +2 Resolve Elixirs.',
    shards: 70,
    grantsSilkSpoolBoost: true,
    bonusElixirs: 2,
  ),
  'chest_act6_samizdat_vault': DungeonChestRewardSpec(
    id: 'chest_act6_samizdat_vault',
    title: 'Underground Charter Ward',
    description: 'Unlocks Charter Ward Charm & grants 90 Archipelago Shards.',
    shards: 90,
    unlockCharmId: 'charter_ward',
  ),
  'chest_act6_edsa_vigil_chest': DungeonChestRewardSpec(
    id: 'chest_act6_edsa_vigil_chest',
    title: 'People Power Resolve Vessel',
    description: 'Grants +1 Max Resolve Mask Shard & 85 Archipelago Shards.',
    shards: 85,
    grantsResolveMaskShard: true,
  ),
  'chest_act7_steps_vault': DungeonChestRewardSpec(
    id: 'chest_act7_steps_vault',
    title: 'Sovereign Heart Reliquary',
    description: 'Unlocks the Sovereign Heart Charm (+2 Max Resolve) & 110 Shards.',
    shards: 110,
    unlockCharmId: 'sovereign_heart',
  ),
  'chest_act7_sanctuary_final': DungeonChestRewardSpec(
    id: 'chest_act7_sanctuary_final',
    title: 'Golden Charter Reserve',
    description: 'Grants 140 Archipelago Shards, Max Silk boost & +2 Elixirs.',
    shards: 140,
    grantsSilkSpoolBoost: true,
    bonusElixirs: 2,
  ),
  // Push-Block & Pressure-Plate Vault Rewards (Acts I–VII)
  'chest_act1_puzzle_vault': DungeonChestRewardSpec(
    id: 'chest_act1_puzzle_vault',
    title: 'Balangay Pressure-Vault Chest',
    description: 'Reward for solving the Barangay Relic Block puzzle (+30 Shards, +1 Elixir).',
    shards: 30,
    bonusElixirs: 1,
  ),
  'chest_act2_puzzle_vault': DungeonChestRewardSpec(
    id: 'chest_act2_puzzle_vault',
    title: 'Bastion Counterweight Cache',
    description: 'Reward for unlocking the Intramuros Plate Gate (+40 Shards, +1 Elixir).',
    shards: 40,
    bonusElixirs: 1,
  ),
  'chest_act3_puzzle_vault': DungeonChestRewardSpec(
    id: 'chest_act3_puzzle_vault',
    title: 'Barasoain Seal Coffer',
    description: 'Reward for activating the Malolos Pressure Plate (+45 Shards, +1 Elixir).',
    shards: 45,
    bonusElixirs: 1,
  ),
  'chest_act4_puzzle_vault': DungeonChestRewardSpec(
    id: 'chest_act4_puzzle_vault',
    title: 'Deco Counterweight Vault',
    description: 'Reward for solving the Viaduct Block puzzle (+55 Shards, +1 Elixir).',
    shards: 55,
    bonusElixirs: 1,
  ),
  'chest_act5_puzzle_vault': DungeonChestRewardSpec(
    id: 'chest_act5_puzzle_vault',
    title: 'Malinta Munitions Lockbox',
    description: 'Reward for unlocking the Tunnel Plate Gate (+65 Shards, +1 Elixir).',
    shards: 65,
    bonusElixirs: 1,
  ),
  'chest_act6_puzzle_vault': DungeonChestRewardSpec(
    id: 'chest_act6_puzzle_vault',
    title: 'Samizdat Archive Strongbox',
    description: 'Reward for solving the Precinct Counterweight puzzle (+75 Shards, +1 Elixir).',
    shards: 75,
    bonusElixirs: 1,
  ),
  'chest_act7_puzzle_vault': DungeonChestRewardSpec(
    id: 'chest_act7_puzzle_vault',
    title: 'People Power Civic Reliquary',
    description: 'Reward for opening the Rotunda Plate Vault (+90 Shards, +1 Elixir).',
    shards: 90,
    bonusElixirs: 1,
  ),
};

const Map<String, DungeonLoreTabletSpec> kDungeonLoreTablets =
    <String, DungeonLoreTabletSpec>{
  'lore_act1_barangay_law': DungeonLoreTabletSpec(
    id: 'lore_act1_barangay_law',
    actNumber: 1,
    title: 'Customary Law of the Barangay',
    eraTag: 'Pre-1565 • PKLP',
    body:
        'Before colonial charters, each coastal barangay governed itself through oral customs, elder councils (Maginoo), and the Sanduguan pact of mutual trust.',
    constitutionLink: 'Root of Local Autonomy & Community Governance',
  ),
  'lore_act1_umalahokan': DungeonLoreTabletSpec(
    id: 'lore_act1_umalahokan',
    actNumber: 1,
    title: 'Voice of the Umalahokan',
    eraTag: 'Pre-1565 • PKLP',
    body:
        'Public notice was essential even in ancient times: the Umalahokan announced newly agreed barangay rules across settlements so no citizen was punished in secret.',
    constitutionLink: 'Principle of Publication & Due Process',
  ),
  'lore_act2_propaganda_press': DungeonLoreTabletSpec(
    id: 'lore_act2_propaganda_press',
    actNumber: 2,
    title: 'Ink of La Solidaridad',
    eraTag: '1889 • PKLP / PPG',
    body:
        'Rizal, Del Pilar, and Lopez Jaena wielded essays and newspapers to demand freedom of speech, press liberties, and equal representation under law.',
    constitutionLink: 'Art. III, Sec. 4 — Freedom of Speech & the Press',
  ),
  'lore_act2_katipunan_kartilya': DungeonLoreTabletSpec(
    id: 'lore_act2_katipunan_kartilya',
    actNumber: 2,
    title: 'Kartilya ng Katipunan',
    eraTag: '1896 • PKLP / PHILO',
    body:
        'Emilio Jacinto taught that true nobility rests on honor, compassion, and equality of all persons regardless of birth or skin color.',
    constitutionLink: 'Art. III, Sec. 1 — Equal Protection of the Laws',
  ),
  'lore_act3_barasoain_assembly': DungeonLoreTabletSpec(
    id: 'lore_act3_barasoain_assembly',
    actNumber: 3,
    title: 'The Malolos Congress',
    eraTag: '1899 • PPG',
    body:
        'Inside Barasoain Church, delegates drafted Asia\'s first democratic republican constitution, affirming popular sovereignty and an extensive Bill of Rights.',
    constitutionLink: '1899 Malolos Constitution — Title IV Rights',
  ),
  'lore_act3_separation_powers': DungeonLoreTabletSpec(
    id: 'lore_act3_separation_powers',
    actNumber: 3,
    title: 'Three Pillars Against Absolutism',
    eraTag: '1899 • PPG',
    body:
        'Felipe Calderón insisted that legislative, executive, and judicial authority must never be merged in a single pair of hands.',
    constitutionLink: 'Separation of Powers Doctrine',
  ),
  'lore_act4_commonwealth_charter': DungeonLoreTabletSpec(
    id: 'lore_act4_commonwealth_charter',
    actNumber: 4,
    title: 'The 1935 Constitutional Convention',
    eraTag: '1935 • PPG / UCSP',
    body:
        'Drafted to guide the 10-year Commonwealth transition to independence, the 1935 Charter instituted a presidential system and strengthened social justice.',
    constitutionLink: '1935 Constitution — Social Justice & Judiciary',
  ),
  'lore_act4_womens_suffrage': DungeonLoreTabletSpec(
    id: 'lore_act4_womens_suffrage',
    actNumber: 4,
    title: '1937 Plebiscite for Women\'s Suffrage',
    eraTag: '1937 • UCSP / PPG',
    body:
        'Over 447,000 Filipino women voted overwhelmingly in the 1937 plebiscite, securing full electoral suffrage across the archipelago.',
    constitutionLink: 'Art. V — Universal Equal Suffrage',
  ),
  'lore_act5_malinta_resistance': DungeonLoreTabletSpec(
    id: 'lore_act5_malinta_resistance',
    actNumber: 5,
    title: 'Consent vs. Occupation',
    eraTag: '1943 • PKLP / PPG',
    body:
        'A constitution imposed under military occupation lacks popular ratification; true constitutional authority returns only when citizens choose freely.',
    constitutionLink: 'Popular Ratification & National Sovereignty',
  ),
  'lore_act5_guerrilla_unity': DungeonLoreTabletSpec(
    id: 'lore_act5_guerrilla_unity',
    actNumber: 5,
    title: 'Civilian Courage in Malinta',
    eraTag: '1942–1945 • PKLP',
    body:
        'Community networks across Luzon, Visayas, and Mindanao preserved civic solidarity even under blackout conditions.',
    constitutionLink: 'Art. II, Sec. 3 — Civilian Supremacy',
  ),
  'lore_act6_writ_habeas': DungeonLoreTabletSpec(
    id: 'lore_act6_writ_habeas',
    actNumber: 6,
    title: 'Shield of Habeas Corpus',
    eraTag: '1972–1986 • PPG',
    body:
        'The Writ of Habeas Corpus commands authorities to bring any detained person before an independent court to test whether detention is lawful.',
    constitutionLink: 'Art. III, Sec. 15 & Art. VII, Sec. 18 Safeguards',
  ),
  'lore_act6_edsa_vigil': DungeonLoreTabletSpec(
    id: 'lore_act6_edsa_vigil',
    actNumber: 6,
    title: 'Peaceful People Power',
    eraTag: 'February 1986 • PKLP / UCSP',
    body:
        'Millions of Filipinos stood peacefully along EDSA, demonstrating that civic unity and non-violent solidarity can peacefully restore constitutional democracy.',
    constitutionLink: 'Peaceful Assembly & Democratic Restoration',
  ),
  'lore_act7_bill_of_rights': DungeonLoreTabletSpec(
    id: 'lore_act7_bill_of_rights',
    actNumber: 7,
    title: 'Article III — The Bill of Rights',
    eraTag: '1987 • PPG',
    body:
        'Every person is guaranteed due process, equal protection, privacy of communication, free speech, peaceful assembly, and protection against unreasonable searches.',
    constitutionLink: '1987 Constitution — Article III',
  ),
  'lore_act7_sovereign_people': DungeonLoreTabletSpec(
    id: 'lore_act7_sovereign_people',
    actNumber: 7,
    title: 'We, the Sovereign Filipino People',
    eraTag: '1987 • PPG / PHILO',
    body:
        'The Preamble and Article II, Section 1 declare that sovereignty resides in the people and all government authority emanates from them.',
    constitutionLink: '1987 Constitution — Preamble & Art. II, Sec. 1',
  ),
};

// ═══════════════════════════════════════════════════════════════════════════
//  3X-SCALE METROIDVANIA CHAMBER BUILDER (PUZZLES, VERTICALITY & ERA VARIETY)
// ═══════════════════════════════════════════════════════════════════════════

class _GridBuilder {
  final int cols;
  final int rows;
  final String floorChar;
  final List<List<String>> _cells;

  _GridBuilder(
    this.cols,
    this.rows, {
    String borderChar = '#',
    this.floorChar = 'M',
  }) : _cells = List<List<String>>.generate(
          rows,
          (r) => List<String>.generate(cols, (c) {
            if (r == 0 || c == 0 || c == cols - 1) return borderChar;
            if (r == rows - 1) return borderChar;
            if (r == rows - 2) return floorChar;
            return '.';
          }),
        );

  void put(int c, int r, String ch) {
    if (r >= 0 && r < rows && c >= 0 && c < cols) {
      _cells[r][c] = ch;
    }
  }

  void hLine(int c1, int c2, int r, String ch) {
    for (var c = c1; c <= c2; c++) {
      put(c, r, ch);
    }
  }

  void vLine(int c, int r1, int r2, String ch) {
    for (var r = r1; r <= r2; r++) {
      put(c, r, ch);
    }
  }

  void fillRect(int c1, int r1, int c2, int r2, String ch) {
    for (var r = r1; r <= r2; r++) {
      for (var c = c1; c <= c2; c++) {
        put(c, r, ch);
      }
    }
  }

  void spikeTrench(int c1, int c2) {
    hLine(c1, c2, rows - 2, '^');
  }

  void secretAlcoveRight({
    required int wallCol,
    required int topRow,
    required int bottomRow,
    required int chamberRightCol,
    String lootChar = 'K',
    String secondChar = '*',
  }) {
    hLine(wallCol, chamberRightCol, topRow - 1, '#');
    hLine(wallCol, chamberRightCol, bottomRow + 1, floorChar);
    fillRect(wallCol + 1, topRow, chamberRightCol, bottomRow, '.');
    vLine(wallCol, topRow, bottomRow, '?');
    put(wallCol + 2, bottomRow, secondChar);
    put(chamberRightCol - 1, bottomRow, lootChar);
    put(wallCol + 2, topRow, 'T');
  }

  /// Adds distinct Era-specific upper ceiling architecture (stalactites, vaults,
  /// buttresses, deco ribs, bunker beams, panopticon arches) in safe top rows
  /// (`rows 1..4`) so each Act has its own unmistakable silhouette.
  void _applyEraCeilingRibs(int actNumber, {int skipStart = -1, int skipEnd = -1}) {
    final step = switch (actNumber) {
      1 => 14, // Organic coastal cavern stalactites
      2 => 16, // Spanish stone fortification arches
      3 => 12, // Gothic Barasoain vault ribs
      4 => 18, // Wide Art-Deco viaduct trusses
      5 => 10, // Heavy reinforced Malinta concrete beams
      6 => 14, // Brutalist panopticon overhangs
      _ => 16, // Grand rotunda colonnade ribs
    };
    for (var c = 10; c < cols - 10; c += step) {
      if (c >= skipStart && c <= skipEnd) continue;
      if (actNumber == 1) {
        hLine(c - 1, c + 1, 1, 'M');
        put(c, 2, 'M');
        if (c % 28 == 10) put(c, 3, 'M');
      } else if (actNumber == 2 || actNumber == 3) {
        hLine(c - 2, c + 2, 1, '#');
        hLine(c - 1, c + 1, 2, '#');
        put(c, 3, 'T');
      } else if (actNumber == 4 || actNumber == 7) {
        hLine(c - 2, c + 2, 1, '#');
        put(c - 2, 2, '#');
        put(c + 2, 2, '#');
        put(c, 2, 'T');
      } else if (actNumber == 5) {
        fillRect(c - 1, 1, c + 1, 2, '#');
        put(c, 3, 'T');
      } else {
        hLine(c - 1, c + 1, 1, '#');
        put(c, 2, '#');
      }
    }
  }

  /// 3× Expanded Outskirts / Landing / Plaza (`186x28`, `standRow = 25`).
  /// Features:
  /// - Quest-Giver NPC plaza (`col 8, row 25`)
  /// - Multi-tier combat balconies & ladders (`cols 14..58`)
  /// - Push-Block (`@`) + Pressure-Plate (`_`) + Plate Gate (`&`) Relic Vault (`cols 66..102`)
  /// - Mid-chamber Waystone (`W` at `108, 25`)
  /// - Moving-Platform Ravine + High-Road Grapple Lore Overlook (`cols 114..144`)
  /// - East Garrison Plaza (`cols 148..178`) + Breakable Secret Alcove (`cols 180..184`)
  void buildExpandedOutskirts({
    required bool hasLeftPortal,
    required int actNumber,
  }) {
    _applyEraCeilingRibs(actNumber);
    if (hasLeftPortal) {
      put(2, 25, 'P');
    }

    // Section A: West tiered outskirts & combat balconies (cols 14..58)
    hLine(20, 34, 20, '=');
    vLine(21, 20, 25, 'H');
    hLine(42, 56, 17, '=');
    vLine(54, 17, 25, 'H');
    // Act-varied high overlook balcony
    final upperCol = 28 + (actNumber % 3) * 4;
    hLine(upperCol, upperCol + 10, 12, '=');
    put(upperCol + 5, 11, '*');
    put(16, 25, 'X');
    put(17, 25, 'X');
    put(45, 25, 'X');
    put(36, 14, 'G');

    // Section B: Push-Block & Pressure-Plate Relic Vault Puzzle (cols 66..102)
    // Flat floor cols 66..85; Push Block at (74,25) pushes right onto Plate (85,25)
    // to unlock Plate Gate '&' at col 86 (rows 22..25)!
    put(74, 25, '@');
    put(85, 25, '_');
    // Vault enclosure: roof at row 21, back wall at col 98, gate at col 86
    hLine(86, 98, 21, '#');
    vLine(98, 21, 25, '#');
    vLine(86, 22, 25, '&');
    put(90, 25, '*');
    put(94, 25, 'K'); // Puzzle Vault Chest!
    put(92, 22, 'T');
    // Overhead bypass walkway so player can climb over the vault roof (row 20)
    hLine(66, 85, 21, '=');
    vLine(66, 21, 25, 'H');
    hLine(99, 102, 21, '=');
    vLine(100, 21, 25, 'H');

    // Section C: Waystone Checkpoint & Moving Platform Ravine (cols 108..146)
    put(108, 25, 'W');
    spikeTrench(114, 144);
    // High-road grapple & Lore Tablet overlooking the chasm
    put(116, 13, 'G');
    hLine(122, 134, 15, '=');
    put(128, 14, 'L');
    put(132, 14, '*');
    put(140, 13, 'G');
    // Optional stepped approach piers
    hLine(110, 113, 22, '=');
    hLine(145, 149, 22, '=');

    // Section D: East Plaza, Exit Portal & Secret Wall Alcove (cols 150..185)
    hLine(156, 170, 20, '=');
    vLine(169, 20, 25, 'H');
    hLine(152, 162, 14, '=');
    put(157, 13, '*');
    put(150, 25, 'X');
    put(178, 25, 'P');
    secretAlcoveRight(
      wallCol: 180,
      topRow: 22,
      bottomRow: 25,
      chamberRightCol: 184,
      lootChar: 'K',
      secondChar: '*',
    );

    // Atmospheric wall torches across the 3x expanse
    for (final tc in const <int>[10, 28, 48, 68, 106, 128, 152, 172]) {
      put(tc, 18, 'T');
    }
    put(6, 22, 'T');
    put(111, 22, 'T');
    put(176, 22, 'T');

    // Environmental Traps (scale cleanly from Act I -> Act VII; never block NPCs, spawns, or Push-Block path!)
    put(38, 2, 'Y'); // Falling Stalactite between west balconies
    put(62, 16, 'V'); // Swinging Pendulum Blade before the Push-Block vault
    put(49, 25, 'R'); // Retractable Floor Spikes on east balcony approach
    put(50, 25, 'R');
    if (actNumber >= 2) {
      put(162, 2, 'Y'); // East plaza stalactite
      put(26, 25, 'E'); // Rhythmic floor flame vent
      put(165, 25, 'E');
      put(98, 24, '>'); // Wall Dart Turret flush in vault's solid back wall!
    }
    if (actNumber >= 3) {
      put(153, 25, 'R');
      put(154, 25, 'R');
    }
  }

  /// 3× Expanded Multi-Path Deep Cavern / Spire / Ravine (`210x32`, `standRow = 29`).
  /// Features:
  /// - West Ascent Tower + Vertical Moving Lift (`cols 35..38`)
  /// - Grand Pogo-Lantern & Crumble Chasm (`cols 56..104`) with Mid-Chasm Island & Upper Grapple Skyway
  /// - Mid-chamber Waystone (`W` at `112, 29`)
  /// - Timed Brass Bell (`!` at `122, 24`) -> Parkour Sprint -> Timed Gate (`%` at `col 154`)
  /// - Captive Citizen Outpost (`NPC at 176, 29`) & Guarded Terrace (`cols 160..206`)
  void buildExpandedMultiPathChasm({required int actNumber}) {
    _applyEraCeilingRibs(actNumber, skipStart: 151, skipEnd: 158);
    put(2, 29, 'P');

    // Section A: West Ascent Tower & Vertical Lift Shaft (cols 8..54)
    hLine(10, 22, 24, '=');
    vLine(12, 24, 29, 'H');
    hLine(18, 32, 18, '=');
    vLine(20, 18, 24, 'H');
    put(14, 29, 'X');
    put(28, 17, '*');
    // Open lift shaft at cols 35..38 for vertical Moving Platform
    hLine(40, 54, 15, '=');
    hLine(42, 52, 23, '=');
    vLine(50, 23, 29, 'H');

    // Section B: Grand Multi-Path Chasm (cols 56..104)
    spikeTrench(56, 104);
    // Mid-chasm stone island (cols 76..84, solid rows 29..30 -> stand at row 28)
    hLine(76, 84, 30, floorChar);
    hLine(76, 84, 29, floorChar);
    put(78, 28, 'X');
    // Lower Pogo-Lantern & Crumble route
    put(61, 27, 'O');
    hLine(64, 67, 26, 'C');
    put(70, 27, 'O');
    put(90, 27, 'O');
    hLine(93, 96, 26, 'C');
    put(99, 27, 'O');
    // Upper Grapple & Skyway route
    put(59, 12, 'G');
    put(72, 12, 'G');
    hLine(74, 86, 15, '=');
    put(80, 14, 'L');
    put(84, 14, '*');
    put(88, 12, 'G');
    put(101, 12, 'G');
    hLine(105, 110, 18, '=');
    vLine(108, 18, 29, 'H');

    // Section C: Waystone & Timed Brass Bell Parkour Sprint (cols 112..156)
    put(112, 29, 'W');
    hLine(118, 124, 25, '=');
    vLine(119, 25, 29, 'H');
    put(122, 24, '!'); // Strike to open Timed Gate at col 154 for 11 seconds!
    // Thrilling short crumble hops along the timed sprint
    spikeTrench(132, 134);
    hLine(132, 134, 28, 'C');
    spikeTrench(144, 146);
    hLine(144, 146, 28, 'C');
    // Timed Gate wall sealing East Outpost until bell is rung
    fillRect(154, 1, 155, 25, '#');
    vLine(154, 26, 29, '%');

    // Section D: Captive Citizen Outpost & Garrison Terrace (cols 158..208)
    // Solid floor under col 176, row 29 where the Captive NPC stands!
    hLine(164, 184, 23, '=');
    vLine(182, 23, 29, 'H');
    hLine(186, 198, 19, '=');
    put(162, 29, 'X');
    put(194, 18, '*');
    put(206, 29, 'P');

    // Warm lanterns across all 4 sections
    for (final tc in const <int>[10, 26, 46, 66, 80, 96, 114, 138, 166, 188, 202]) {
      put(tc, 21, 'T');
    }
    put(122, 21, 'T');
    put(150, 26, 'T');

    // Environmental Traps across the Chasm, Timed Bell Sprint & Garrison
    put(25, 2, 'Y'); // West tower falling stalactite
    put(70, 17, 'V'); // Swinging pendulum over west chasm
    put(94, 17, 'V'); // Swinging pendulum over east chasm
    put(45, 29, 'R'); // Retractable floor spikes near lift exit
    put(46, 29, 'R');
    put(126, 29, 'E'); // Flame floor vent on timed sprint approach
    put(138, 2, 'Y'); // Falling stalactite mid-sprint
    if (actNumber >= 2) {
      put(154, 24, '<'); // Wall Dart Turret flush in Timed Gate masonry wall!
      put(167, 29, 'R');
      put(168, 29, 'R');
      put(190, 2, 'Y');
      put(197, 29, 'E');
    }
  }

  /// 3× Expanded Campfire Bench Sanctuary (`126x24`, `standRow = 21`).
  void buildExpandedSanctuary({
    required bool secretRightAlcove,
    required int actNumber,
  }) {
    _applyEraCeilingRibs(actNumber);
    put(2, 21, 'P');
    put(46, 21, 'L');
    put(54, 21, 'B');

    // Symmetrical vaulted sanctuary balconies & grapple loft
    hLine(16, 38, 16, '=');
    vLine(18, 16, 21, 'H');
    hLine(66, 90, 16, '=');
    vLine(88, 16, 21, 'H');
    hLine(44, 66, 11, '=');
    put(40, 12, 'G');
    put(68, 12, 'G');

    for (final tc in const <int>[12, 30, 48, 60, 78, 98, 110]) {
      put(tc, 18, 'T');
    }
    put(54, 13, 'T');

    if (secretRightAlcove) {
      put(114, 21, 'P');
      secretAlcoveRight(
        wallCol: 118,
        topRow: 18,
        bottomRow: 21,
        chamberRightCol: 124,
        lootChar: 'K',
        secondChar: '*',
      );
    } else {
      put(55, 10, 'K');
      put(58, 10, '*');
      put(122, 21, 'P');
    }
  }

  /// 3× Expanded Fortified Gauntlet & Lock-In Ambush Arena (`216x30`, `standRow = 27`).
  /// Features:
  /// - Section A: Approach Ramparts or Moving-Platform Chasm (`cols 8..60`)
  /// - Section B: Lock-In "Trial of Resolve" Ambush Arena (`A` at `84, 27`, `cols 66..120`)
  /// - Mid-chamber Waystone (`W` at `124, 27`)
  /// - Section C: High Charter Switch Citadel (`S` at `158, 12`) & Locked Gate (`D` at `col 192`)
  /// - Section D: Boss Threshold (`cols 196..214`)
  void buildExpandedGauntlet({
    required bool includeChasm,
    required int actNumber,
  }) {
    _applyEraCeilingRibs(actNumber, skipStart: 189, skipEnd: 196);
    put(2, 27, 'P');

    // Section A: Approach Chasm or Fortified Barricades (cols 8..62)
    if (includeChasm) {
      spikeTrench(20, 48);
      put(28, 25, 'O');
      put(40, 25, 'O');
      hLine(24, 44, 17, '=');
      put(18, 15, 'G');
      put(48, 15, 'G');
      hLine(10, 18, 22, '=');
      vLine(12, 22, 27, 'H');
      hLine(50, 58, 22, '=');
      vLine(56, 22, 27, 'H');
    } else {
      hLine(16, 28, 22, '=');
      vLine(18, 22, 27, 'H');
      hLine(34, 48, 19, '=');
      vLine(46, 19, 27, 'H');
      put(24, 27, 'X');
      put(38, 27, 'X');
    }

    // Section B: Lock-In Trial of Resolve Ambush Arena (cols 66..120)
    put(84, 27, 'A');
    hLine(70, 82, 22, '=');
    hLine(104, 116, 22, '=');
    hLine(86, 100, 17, '=');
    put(93, 16, '*');
    put(76, 14, 'G');
    put(110, 14, 'G');

    // Mid-Gauntlet Waystone right after Ambush Arena
    put(124, 27, 'W');

    // Section C: High Charter Switch Citadel & Locked Gate (cols 130..193)
    hLine(132, 146, 22, '=');
    vLine(134, 22, 27, 'H');
    hLine(168, 184, 22, '=');
    vLine(182, 22, 27, 'H');
    hLine(140, 152, 17, '=');
    vLine(142, 17, 22, 'H');
    hLine(164, 176, 17, '=');
    vLine(174, 17, 22, 'H');
    // High Central Switch Tower
    hLine(152, 164, 13, '=');
    put(158, 12, 'S');
    put(148, 11, 'G');
    put(168, 11, 'G');
    put(150, 27, 'X');
    // Fortified Locked Gate blocking Boss Threshold until Switch 'S' is struck!
    fillRect(192, 1, 193, 23, '#');
    vLine(192, 24, 27, 'D');

    // Section D: Boss Threshold (cols 196..214)
    put(202, 27, '*');
    put(212, 27, 'P');

    for (final tc in const <int>[12, 34, 56, 74, 93, 112, 126, 144, 158, 176, 200, 209]) {
      put(tc, 20, 'T');
    }
    put(158, 9, 'T');

    // Environmental Traps across the Fortified Gauntlet & Switch Citadel
    put(14, 27, 'R');
    put(15, 27, 'R');
    put(32, 2, 'Y');
    put(59, 18, 'V');
    put(130, 27, 'E');
    put(138, 2, 'Y');
    put(142, 27, 'R');
    put(143, 27, 'R');
    put(158, 17, 'V'); // Swinging pendulum below the Central Switch Tower!
    put(172, 27, 'R');
    put(173, 27, 'R');
    put(178, 2, 'Y');
    put(186, 27, 'E');
    if (actNumber >= 2) {
      put(192, 22, '<'); // Wall Dart Turret flush in Locked Gate citadel wall!
    }
  }

  /// 3× Expanded Boss Approach Processional + Grand Multi-Phase Arena (`144x24`, `standRow = 21`).
  void buildExpandedBossArena({
    required bool hasRightExit,
    required int actNumber,
  }) {
    _applyEraCeilingRibs(actNumber);
    put(2, 21, 'P');

    // Section A: Atmospheric Boss Processional Hall (cols 6..74)
    hLine(14, 28, 16, '=');
    vLine(16, 16, 21, 'H');
    hLine(38, 52, 16, '=');
    vLine(50, 16, 21, 'H');
    put(20, 21, 'X');
    put(45, 15, '*');
    put(70, 21, 'W'); // Pre-boss Waystone checkpoint!

    // Section B: Grand Multi-Tier Boss Arena (cols 80..138)
    hLine(88, 98, 17, '=');
    hLine(120, 130, 17, '=');
    hLine(104, 114, 13, '=');
    put(101, 17, 'O');
    put(117, 17, 'O');
    put(95, 9, 'G');
    put(123, 9, 'G');

    for (final tc in const <int>[10, 24, 42, 60, 74, 92, 109, 126, 136]) {
      put(tc, 14, 'T');
    }
    put(109, 10, 'T');

    // Dramatic processional approach traps only (Boss Arena cols 80..138 stays clean!)
    put(33, 2, 'Y');
    put(56, 13, 'V');
    if (actNumber >= 3) {
      put(26, 21, 'R');
      put(27, 21, 'R');
      put(62, 21, 'E');
    }

    if (hasRightExit) {
      put(140, 21, 'P');
    }
  }

  List<String> build() => _cells.map((row) => row.join()).toList(growable: false);
}

// ═══════════════════════════════════════════════════════════════════════════
//  35 3X-EXPANDED INTERCONNECTED DUNGEON CHAMBERS (5 PER ACT × 7 ACTS)
// ═══════════════════════════════════════════════════════════════════════════

final Map<String, DungeonChamberSpec> kDungeonChambersById = _buildAll35Chambers();

Map<String, DungeonChamberSpec> _buildAll35Chambers() {
  final rooms = <DungeonChamberSpec>[
    ..._buildAct1Chambers(),
    ..._buildAct2Chambers(),
    ..._buildAct3Chambers(),
    ..._buildAct4Chambers(),
    ..._buildAct5Chambers(),
    ..._buildAct6Chambers(),
    ..._buildAct7Chambers(),
  ];
  return <String, DungeonChamberSpec>{
    for (final room in rooms) room.id: room,
  };
}

/// Deterministically populates rich, era-authentic non-moving scenery props
/// (palm trees, mangrove roots, balangay hulls, broken cannons, Barasoain pews,
/// Art-Deco gears, WWII sandbags, Martial Law barricades, marble obelisks, etc.)
/// strictly on open floor/balcony tiles clear of portals, NPCs, benches, puzzles,
/// and traps. Baked into each chamber's static `ui.Picture` cache for zero FPS cost!
List<DungeonWorldPropSpec> _generateEraWorldProps({
  required int actNumber,
  required List<String> grid,
  required int chamberIndex,
  bool isSanctuary = false,
  bool isBossArena = false,
}) {
  final palette = switch (actNumber) {
    1 => const <DungeonWorldPropKind>[
        DungeonWorldPropKind.palmTree,
        DungeonWorldPropKind.mangroveRoots,
        DungeonWorldPropKind.balangayHull,
        DungeonWorldPropKind.woodenTotem,
        DungeonWorldPropKind.mossyBoulder,
      ],
    2 => const <DungeonWorldPropKind>[
        DungeonWorldPropKind.brokenCannon,
        DungeonWorldPropKind.cannonballStack,
        DungeonWorldPropKind.colonialBanner,
        DungeonWorldPropKind.ironStreetLamp,
        DungeonWorldPropKind.printingPress,
      ],
    3 => const <DungeonWorldPropKind>[
        DungeonWorldPropKind.churchPew,
        DungeonWorldPropKind.brassCandelabra,
        DungeonWorldPropKind.brokenColumn,
        DungeonWorldPropKind.stainedGlassArch,
        DungeonWorldPropKind.scrollLectern,
      ],
    4 => const <DungeonWorldPropKind>[
        DungeonWorldPropKind.decoPillar,
        DungeonWorldPropKind.clockworkGear,
        DungeonWorldPropKind.telegraphPole,
        DungeonWorldPropKind.brassStanchion,
      ],
    5 => const <DungeonWorldPropKind>[
        DungeonWorldPropKind.destroyedArtillery,
        DungeonWorldPropKind.sandbagNest,
        DungeonWorldPropKind.ammoCratePile,
        DungeonWorldPropKind.radioMast,
        DungeonWorldPropKind.barbedWirePost,
      ],
    6 => const <DungeonWorldPropKind>[
        DungeonWorldPropKind.concreteBarricade,
        DungeonWorldPropKind.cctvMast,
        DungeonWorldPropKind.newspaperStack,
        DungeonWorldPropKind.steelDrum,
      ],
    _ => const <DungeonWorldPropKind>[
        DungeonWorldPropKind.marbleObelisk,
        DungeonWorldPropKind.goldenBrazier,
        DungeonWorldPropKind.flowerArch,
        DungeonWorldPropKind.sunBanner,
        DungeonWorldPropKind.palmTree,
      ],
  };

  final rows = grid.length;
  final cols = rows == 0 ? 0 : grid.first.length;
  final props = <DungeonWorldPropSpec>[];
  if (rows < 5 || cols < 12) return props;

  const reservedChars = <String>{
    'P', 'B', 'K', 'L', 'W', 'S', '!', '@', '_', '&', '%', 'D', 'A', 'X',
    '^', 'R', 'E', 'V', 'Y', '<', '>', 'H', 'C', '?',
  };

  bool isQuietClearSlot(int c, int r) {
    if (c < 6 || c >= cols - 6 || r < 4 || r >= rows - 2) return false;
    // Keep NPC greeting spots (col 8 in c1, col 176 in c2) & Boss Arena core uncluttered
    if (chamberIndex == 1 && (c >= 6 && c <= 11)) return false;
    if (chamberIndex == 2 && (c >= 173 && c <= 179)) return false;
    if (isBossArena && c >= 84 && c <= 134 && r == rows - 3) return false;
    if (grid[r][c] != '.') return false;
    if (grid[r - 1][c] != '.') return false;
    final below = grid[r + 1][c];
    if (below != '#' && below != 'M' && below != '=') return false;
    // Ensure 1-tile neighbors are not interactive tiles or traps
    for (var dc = -1; dc <= 1; dc++) {
      final ch = grid[r][c + dc];
      if (reservedChars.contains(ch)) return false;
    }
    return true;
  }

  final groundRow = rows - 3;
  final stride = isSanctuary ? 9 : 11;
  var propIdx = actNumber * 7 + chamberIndex * 3;

  // 1. Place ground-floor landmarks across the chamber expanse
  for (var c = 11; c < cols - 10; c += stride) {
    final probeCol = c + ((propIdx * 3) % 4) - 1;
    if (!isQuietClearSlot(probeCol, groundRow)) continue;
    final kind = palette[propIdx % palette.length];
    final isLowAccent = kind == DungeonWorldPropKind.cannonballStack ||
        kind == DungeonWorldPropKind.mossyBoulder ||
        kind == DungeonWorldPropKind.newspaperStack ||
        kind == DungeonWorldPropKind.ammoCratePile ||
        kind == DungeonWorldPropKind.steelDrum;
    props.add(
      DungeonWorldPropSpec(
        kind: kind,
        col: probeCol,
        row: groundRow,
        flipX: (propIdx % 2) == 1,
        behindPlayer: !isLowAccent || (propIdx % 3 != 0),
        scale: isLowAccent ? 0.95 : (0.94 + (propIdx % 3) * 0.08),
      ),
    );
    propIdx++;
  }

  // 2. Place elevated balcony scenery props on mid/upper ledges for rich vertical sightlines
  for (var r = 9; r < groundRow - 3; r++) {
    for (var c = 14; c < cols - 14; c += 17) {
      if (!isQuietClearSlot(c, r)) continue;
      if (grid[r + 1][c] != '=') continue;
      final kind = palette[(propIdx + 1) % palette.length];
      props.add(
        DungeonWorldPropSpec(
          kind: kind,
          col: c,
          row: r,
          flipX: (propIdx % 2) == 0,
          behindPlayer: true,
          scale: 0.86,
        ),
      );
      propIdx++;
    }
  }

  return props;
}

/// Shared structural builder wiring all 5 3×-scale chambers of an Act so every
/// portal, landing coordinate, moving platform, chest map, and lore map is exact.
List<DungeonChamberSpec> _buildActSuite({
  required int actNumber,
  required String c1Floor,
  required String c2Floor,
  required String c3Floor,
  required String c4Floor,
  required String c5Floor,
  required bool secretSanctuaryAlcove,
  required bool gauntletHasChasm,
  required bool c1Dark,
  required bool c2Dark,
  required bool c4Dark,
  required bool c5Dark,
  String? prevBossRoomId,
  String? prevBossLabel,
  String? nextActEntryRoomId,
  String? nextActLabel,
  String? c1EntryStorySceneId,
  required String c1Id,
  required String c1Title,
  required String c1Subtitle,
  required String c1LoreId,
  required String c1SecretChestId,
  required String c1PuzzleChestId,
  required List<DungeonEnemySpawnSpec> c1Enemies,
  required String c2Id,
  required String c2Title,
  required String c2Subtitle,
  required String c2LoreId,
  required List<DungeonEnemySpawnSpec> c2Enemies,
  required String c3Id,
  required String c3Title,
  required String c3Subtitle,
  required String c3LoreId,
  required String c3ChestId,
  required String c4Id,
  required String c4Title,
  required String c4Subtitle,
  required List<DungeonEnemySpawnSpec> c4Enemies,
  required List<DungeonAmbushWaveSpec> c4AmbushWaves,
  required String c5Id,
  required String c5Title,
  required String c5Subtitle,
  required String bossId,
  int bossSpawnRow = 21,
  required List<DungeonEnemySpawnSpec> c5HonorGuards,
}) {
  final minimapRow = actNumber - 1;
  final c3RightPortalCol = secretSanctuaryAlcove ? 114 : 122;
  final c3ReturnCol = secretSanctuaryAlcove ? 111 : 119;
  final c3ChestKey = secretSanctuaryAlcove ? '123_21' : '55_10';

  final g1 = _GridBuilder(186, 28, floorChar: c1Floor)
    ..buildExpandedOutskirts(
      hasLeftPortal: prevBossRoomId != null,
      actNumber: actNumber,
    );
  final g2 = _GridBuilder(210, 32, floorChar: c2Floor)
    ..buildExpandedMultiPathChasm(actNumber: actNumber);
  final g3 = _GridBuilder(126, 24, floorChar: c3Floor)
    ..buildExpandedSanctuary(
      secretRightAlcove: secretSanctuaryAlcove,
      actNumber: actNumber,
    );
  final g4 = _GridBuilder(216, 30, floorChar: c4Floor)
    ..buildExpandedGauntlet(
      includeChasm: gauntletHasChasm,
      actNumber: actNumber,
    );
  final g5 = _GridBuilder(144, 24, floorChar: c5Floor)
    ..buildExpandedBossArena(
      hasRightExit: nextActEntryRoomId != null,
      actNumber: actNumber,
    );

  final g1Grid = g1.build();
  final g2Grid = g2.build();
  final g3Grid = g3.build();
  final g4Grid = g4.build();
  final g5Grid = g5.build();

  return <DungeonChamberSpec>[
    // ── CHAMBER 1: 186×28 OUTSKIRTS / PUZZLE VAULT / RAVINE ──
    DungeonChamberSpec(
      id: c1Id,
      actNumber: actNumber,
      title: c1Title,
      subtitle: c1Subtitle,
      asciiGrid: g1Grid,
      worldProps: _generateEraWorldProps(
        actNumber: actNumber,
        grid: g1Grid,
        chamberIndex: 1,
      ),
      defaultSpawnCol: 4,
      defaultSpawnRow: 25,
      isDarkCavern: c1Dark,
      minimapCol: 0,
      minimapRow: minimapRow,
      entryStorySceneId: c1EntryStorySceneId,
      loreTabletIds: <String>[c1LoreId],
      loreTabletsByTile: <String, String>{'128_14': c1LoreId},
      chestRewardIds: <String>[c1SecretChestId, c1PuzzleChestId],
      chestRewardsByTile: <String, String>{
        '183_25': c1SecretChestId,
        '94_25': c1PuzzleChestId,
      },
      movingPlatforms: <DungeonMovingPlatformSpec>[
        DungeonMovingPlatformSpec(
          id: 'mp_a${actNumber}_c1_ravine',
          startCol: 116,
          startRow: 23,
          endCol: 138,
          endRow: 23,
          widthTiles: 4,
          speedPxPerSec: 38.0,
        ),
      ],
      exits: <DungeonRoomExit>[
        if (prevBossRoomId != null)
          DungeonRoomExit(
            col: 2,
            row: 25,
            targetRoomId: prevBossRoomId,
            targetSpawnCol: 137,
            targetSpawnRow: 21,
            label: prevBossLabel ?? '← Previous Era Sanctum',
          ),
        DungeonRoomExit(
          col: 178,
          row: 25,
          targetRoomId: c2Id,
          targetSpawnCol: 4,
          targetSpawnRow: 29,
          label: '$c2Title →',
        ),
      ],
      enemySpawns: c1Enemies,
    ),

    // ── CHAMBER 2: 210×32 MULTI-PATH CHASM / TIMED BELL SPRINT / CAPTIVE OUTPOST ──
    DungeonChamberSpec(
      id: c2Id,
      actNumber: actNumber,
      title: c2Title,
      subtitle: c2Subtitle,
      asciiGrid: g2Grid,
      worldProps: _generateEraWorldProps(
        actNumber: actNumber,
        grid: g2Grid,
        chamberIndex: 2,
      ),
      defaultSpawnCol: 4,
      defaultSpawnRow: 29,
      isDarkCavern: c2Dark,
      minimapCol: 1,
      minimapRow: minimapRow,
      loreTabletIds: <String>[c2LoreId],
      loreTabletsByTile: <String, String>{'80_14': c2LoreId},
      movingPlatforms: <DungeonMovingPlatformSpec>[
        DungeonMovingPlatformSpec(
          id: 'mp_a${actNumber}_c2_lift',
          startCol: 35,
          startRow: 27,
          endCol: 35,
          endRow: 15,
          widthTiles: 3,
          speedPxPerSec: 34.0,
        ),
      ],
      exits: <DungeonRoomExit>[
        DungeonRoomExit(
          col: 2,
          row: 29,
          targetRoomId: c1Id,
          targetSpawnCol: 175,
          targetSpawnRow: 25,
          label: '← $c1Title',
        ),
        DungeonRoomExit(
          col: 206,
          row: 29,
          targetRoomId: c3Id,
          targetSpawnCol: 4,
          targetSpawnRow: 21,
          label: '$c3Title →',
        ),
      ],
      enemySpawns: c2Enemies,
    ),

    // ── CHAMBER 3: 126×24 CAMPFIRE BENCH SANCTUARY ──
    DungeonChamberSpec(
      id: c3Id,
      actNumber: actNumber,
      title: c3Title,
      subtitle: c3Subtitle,
      asciiGrid: g3Grid,
      worldProps: _generateEraWorldProps(
        actNumber: actNumber,
        grid: g3Grid,
        chamberIndex: 3,
        isSanctuary: true,
      ),
      defaultSpawnCol: 4,
      defaultSpawnRow: 21,
      isBenchSanctuary: true,
      minimapCol: 2,
      minimapRow: minimapRow,
      loreTabletIds: <String>[c3LoreId],
      loreTabletsByTile: <String, String>{'46_21': c3LoreId},
      chestRewardIds: <String>[c3ChestId],
      chestRewardsByTile: <String, String>{c3ChestKey: c3ChestId},
      exits: <DungeonRoomExit>[
        DungeonRoomExit(
          col: 2,
          row: 21,
          targetRoomId: c2Id,
          targetSpawnCol: 203,
          targetSpawnRow: 29,
          label: '← $c2Title',
        ),
        DungeonRoomExit(
          col: c3RightPortalCol,
          row: 21,
          targetRoomId: c4Id,
          targetSpawnCol: 4,
          targetSpawnRow: 27,
          label: '$c4Title →',
        ),
      ],
    ),

    // ── CHAMBER 4: 216×30 GAUNTLET / LOCK-IN AMBUSH / CHARTER SWITCH CITADEL ──
    DungeonChamberSpec(
      id: c4Id,
      actNumber: actNumber,
      title: c4Title,
      subtitle: c4Subtitle,
      asciiGrid: g4Grid,
      worldProps: _generateEraWorldProps(
        actNumber: actNumber,
        grid: g4Grid,
        chamberIndex: 4,
      ),
      defaultSpawnCol: 4,
      defaultSpawnRow: 27,
      isDarkCavern: c4Dark,
      minimapCol: 3,
      minimapRow: minimapRow,
      movingPlatforms: gauntletHasChasm
          ? <DungeonMovingPlatformSpec>[
              DungeonMovingPlatformSpec(
                id: 'mp_a${actNumber}_c4_chasm',
                startCol: 22,
                startRow: 24,
                endCol: 44,
                endRow: 24,
                widthTiles: 4,
                speedPxPerSec: 40.0,
              ),
            ]
          : const <DungeonMovingPlatformSpec>[],
      ambushWaves: c4AmbushWaves,
      exits: <DungeonRoomExit>[
        DungeonRoomExit(
          col: 2,
          row: 27,
          targetRoomId: c3Id,
          targetSpawnCol: c3ReturnCol,
          targetSpawnRow: 21,
          label: '← $c3Title',
        ),
        DungeonRoomExit(
          col: 212,
          row: 27,
          targetRoomId: c5Id,
          targetSpawnCol: 4,
          targetSpawnRow: 21,
          label: '$c5Title →',
        ),
      ],
      enemySpawns: c4Enemies,
    ),

    // ── CHAMBER 5: 144×24 BOSS PROCESSIONAL & GRAND MULTI-PHASE ARENA ──
    DungeonChamberSpec(
      id: c5Id,
      actNumber: actNumber,
      title: c5Title,
      subtitle: c5Subtitle,
      asciiGrid: g5Grid,
      worldProps: _generateEraWorldProps(
        actNumber: actNumber,
        grid: g5Grid,
        chamberIndex: 5,
        isBossArena: true,
      ),
      defaultSpawnCol: 4,
      defaultSpawnRow: 21,
      isBossArena: true,
      isDarkCavern: c5Dark,
      bossId: bossId,
      bossSpawnCol: 122,
      bossSpawnRow: bossSpawnRow,
      minimapCol: 4,
      minimapRow: minimapRow,
      exits: <DungeonRoomExit>[
        DungeonRoomExit(
          col: 2,
          row: 21,
          targetRoomId: c4Id,
          targetSpawnCol: 209,
          targetSpawnRow: 27,
          label: '← $c4Title',
        ),
        if (nextActEntryRoomId != null)
          DungeonRoomExit(
            col: 140,
            row: 21,
            targetRoomId: nextActEntryRoomId,
            targetSpawnCol: 4,
            targetSpawnRow: 25,
            label: nextActLabel ?? 'Next Era →',
            requiresBossDefeat: true,
          ),
      ],
      enemySpawns: c5HonorGuards,
    ),
  ];
}

// ─────────────────────────── ACT I — PRE-1565 BARANGAY ───────────────────────────

List<DungeonChamberSpec> _buildAct1Chambers() {
  return _buildActSuite(
    actNumber: 1,
    c1Floor: 'M',
    c2Floor: 'M',
    c3Floor: 'M',
    c4Floor: 'M',
    c5Floor: 'M',
    secretSanctuaryAlcove: false,
    gauntletHasChasm: true,
    c1Dark: false,
    c2Dark: true,
    c4Dark: true,
    c5Dark: false,
    nextActEntryRoomId: 'act2_c1_gates',
    nextActLabel: 'Act II: Intramuros Bastion →',
    c1Id: 'act1_c1_shore',
    c1Title: 'Moonlit Barangay Landing',
    c1Subtitle: 'Act I • Coastal Barangay & Hiraya\'s Plea',
    c1LoreId: 'lore_act1_barangay_law',
    c1SecretChestId: 'chest_act1_secret_shore',
    c1PuzzleChestId: 'chest_act1_puzzle_vault',
    c1Enemies: const <DungeonEnemySpawnSpec>[
      DungeonEnemySpawnSpec(spawnId: 'a1_c1_scout1', archetypeId: 'barangay_scout', col: 22, row: 25, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a1_c1_archer1', archetypeId: 'tribe_archer', col: 27, row: 19, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a1_c1_hound1', archetypeId: 'tribe_hound', col: 36, row: 25, patrolRadiusTiles: 6),
      DungeonEnemySpawnSpec(spawnId: 'a1_c1_wisp1', archetypeId: 'cave_alimaong', col: 38, row: 12, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a1_c1_archer2', archetypeId: 'tribe_archer', col: 49, row: 16, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a1_c1_raider1', archetypeId: 'raider_leaper', col: 52, row: 25, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a1_c1_scout2', archetypeId: 'barangay_scout', col: 92, row: 20, patrolRadiusTiles: 4),
      DungeonEnemySpawnSpec(spawnId: 'a1_c1_wisp2', archetypeId: 'cave_alimaong', col: 128, row: 11, patrolRadiusTiles: 6),
      DungeonEnemySpawnSpec(spawnId: 'a1_c1_hound2', archetypeId: 'tribe_hound', col: 154, row: 25, patrolRadiusTiles: 6),
      DungeonEnemySpawnSpec(spawnId: 'a1_c1_archer3', archetypeId: 'tribe_archer', col: 163, row: 19, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a1_c1_scout3', archetypeId: 'barangay_scout', col: 168, row: 25, patrolRadiusTiles: 5),
    ],
    c2Id: 'act1_c2_grotto',
    c2Title: 'Sunken Sanduguan Grotto',
    c2Subtitle: 'Act I • Multi-Path Trench, Timed Bell & Lakan\'s Rescue',
    c2LoreId: 'lore_act1_umalahokan',
    c2Enemies: const <DungeonEnemySpawnSpec>[
      DungeonEnemySpawnSpec(spawnId: 'a1_c2_archer1', archetypeId: 'tribe_archer', col: 16, row: 23, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a1_c2_hound1', archetypeId: 'tribe_hound', col: 26, row: 29, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a1_c2_scout1', archetypeId: 'barangay_scout', col: 25, row: 17, patrolRadiusTiles: 4),
      DungeonEnemySpawnSpec(spawnId: 'a1_c2_raider1', archetypeId: 'raider_leaper', col: 46, row: 29, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a1_c2_archer2', archetypeId: 'tribe_archer', col: 47, row: 14, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a1_c2_wisp1', archetypeId: 'cave_alimaong', col: 66, row: 10, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a1_c2_scout2', archetypeId: 'barangay_scout', col: 80, row: 28, patrolRadiusTiles: 3),
      DungeonEnemySpawnSpec(spawnId: 'a1_c2_wisp2', archetypeId: 'cave_alimaong', col: 94, row: 10, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a1_c2_hound2', archetypeId: 'tribe_hound', col: 164, row: 29, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a1_c2_archer3', archetypeId: 'tribe_archer', col: 174, row: 22, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a1_c2_raider2', archetypeId: 'raider_leaper', col: 192, row: 29, patrolRadiusTiles: 5),
    ],
    c3Id: 'act1_c3_sanctuary',
    c3Title: 'Bahay-Pulungan Tide Sanctuary',
    c3Subtitle: 'Act I • Campfire Bench Checkpoint',
    c3LoreId: 'lore_act1_barangay_law',
    c3ChestId: 'chest_act1_sanctuary_cache',
    c4Id: 'act1_c4_gauntlet',
    c4Title: 'Reef Raider Chasm',
    c4Subtitle: 'Act I • Trial of Resolve Ambush & Charter Switch',
    c4Enemies: const <DungeonEnemySpawnSpec>[
      DungeonEnemySpawnSpec(spawnId: 'a1_c4_scout1', archetypeId: 'barangay_scout', col: 14, row: 27, patrolRadiusTiles: 4),
      DungeonEnemySpawnSpec(spawnId: 'a1_c4_archer1', archetypeId: 'tribe_archer', col: 34, row: 16, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a1_c4_hound1', archetypeId: 'tribe_hound', col: 56, row: 27, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a1_c4_scout2', archetypeId: 'barangay_scout', col: 142, row: 27, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a1_c4_archer2', archetypeId: 'tribe_archer', col: 139, row: 21, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a1_c4_raider1', archetypeId: 'raider_leaper', col: 162, row: 27, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a1_c4_archer3', archetypeId: 'tribe_archer', col: 176, row: 21, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a1_c4_wisp1', archetypeId: 'cave_alimaong', col: 158, row: 16, patrolRadiusTiles: 5),
    ],
    c4AmbushWaves: const <DungeonAmbushWaveSpec>[
      DungeonAmbushWaveSpec(spawns: <DungeonEnemySpawnSpec>[
        DungeonEnemySpawnSpec(spawnId: 'a1_amb_w1_1', archetypeId: 'barangay_scout', col: 74, row: 27, patrolRadiusTiles: 8),
        DungeonEnemySpawnSpec(spawnId: 'a1_amb_w1_2', archetypeId: 'tribe_hound', col: 108, row: 27, patrolRadiusTiles: 8),
        DungeonEnemySpawnSpec(spawnId: 'a1_amb_w1_3', archetypeId: 'tribe_archer', col: 76, row: 21, patrolRadiusTiles: 3),
      ]),
      DungeonAmbushWaveSpec(spawns: <DungeonEnemySpawnSpec>[
        DungeonEnemySpawnSpec(spawnId: 'a1_amb_w2_1', archetypeId: 'raider_leaper', col: 72, row: 27, patrolRadiusTiles: 9),
        DungeonEnemySpawnSpec(spawnId: 'a1_amb_w2_2', archetypeId: 'tribe_hound', col: 96, row: 27, patrolRadiusTiles: 9),
        DungeonEnemySpawnSpec(spawnId: 'a1_amb_w2_3', archetypeId: 'barangay_scout', col: 112, row: 27, patrolRadiusTiles: 8),
        DungeonEnemySpawnSpec(spawnId: 'a1_amb_w2_4', archetypeId: 'cave_alimaong', col: 92, row: 15, patrolRadiusTiles: 6),
      ]),
    ],
    c5Id: 'act1_c5_boss_sanduguan',
    c5Title: 'Altar of the Sanduguan',
    c5Subtitle: 'Act I Boss • Datu Lapu-Lapu (Makisig)',
    bossId: 'boss_datu_makisig',
    c5HonorGuards: const <DungeonEnemySpawnSpec>[
      DungeonEnemySpawnSpec(spawnId: 'a1_c5_guard1', archetypeId: 'barangay_scout', col: 26, row: 21, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a1_c5_guard2', archetypeId: 'tribe_archer', col: 45, row: 15, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a1_c5_guard3', archetypeId: 'tribe_hound', col: 52, row: 21, patrolRadiusTiles: 5),
    ],
  );
}

// ─────────────────────────── ACT II — SPANISH INTRAMUROS SIEGE ──────────────────────────

List<DungeonChamberSpec> _buildAct2Chambers() {
  return _buildActSuite(
    actNumber: 2,
    c1Floor: '#',
    c2Floor: '#',
    c3Floor: '#',
    c4Floor: '#',
    c5Floor: '#',
    secretSanctuaryAlcove: true,
    gauntletHasChasm: false,
    c1Dark: false,
    c2Dark: true,
    c4Dark: false,
    c5Dark: false,
    prevBossRoomId: 'act1_c5_boss_sanduguan',
    prevBossLabel: '← Act I: Sanduguan Altar',
    nextActEntryRoomId: 'act3_c1_nave',
    nextActLabel: 'Act III: Barasoain Nave →',
    c1EntryStorySceneId: 'story_act2_entry',
    c1Id: 'act2_c1_gates',
    c1Title: 'Bastion Outer Wall',
    c1Subtitle: 'Act II • Fend Off the Spanish Conquistadors',
    c1LoreId: 'lore_act2_propaganda_press',
    c1SecretChestId: 'chest_act2_rampart_secret',
    c1PuzzleChestId: 'chest_act2_puzzle_vault',
    c1Enemies: const <DungeonEnemySpawnSpec>[
      DungeonEnemySpawnSpec(spawnId: 'a2_c1_conq1', archetypeId: 'spanish_conquistador', col: 22, row: 25, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a2_c1_musk1', archetypeId: 'intramuros_musketeer', col: 27, row: 19, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a2_c1_horse1', archetypeId: 'spanish_horseman', col: 38, row: 25, patrolRadiusTiles: 7),
      DungeonEnemySpawnSpec(spawnId: 'a2_c1_cannon1', archetypeId: 'spanish_cannon', col: 49, row: 16, patrolRadiusTiles: 0),
      DungeonEnemySpawnSpec(spawnId: 'a2_c1_lancer1', archetypeId: 'guardia_lancer', col: 54, row: 25, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a2_c1_conq2', archetypeId: 'spanish_conquistador', col: 92, row: 20, patrolRadiusTiles: 4),
      DungeonEnemySpawnSpec(spawnId: 'a2_c1_bat1', archetypeId: 'belltower_bat', col: 128, row: 11, patrolRadiusTiles: 6),
      DungeonEnemySpawnSpec(spawnId: 'a2_c1_horse2', archetypeId: 'spanish_horseman', col: 154, row: 25, patrolRadiusTiles: 6),
      DungeonEnemySpawnSpec(spawnId: 'a2_c1_musk2', archetypeId: 'intramuros_musketeer', col: 163, row: 19, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a2_c1_cannon2', archetypeId: 'spanish_cannon', col: 169, row: 25, patrolRadiusTiles: 0),
    ],
    c2Id: 'act2_c2_belltower',
    c2Title: 'Spire of the Nightwings',
    c2Subtitle: 'Act II • Spanish Garrison, Timed Bell & Elias\'s Cell',
    c2LoreId: 'lore_act2_katipunan_kartilya',
    c2Enemies: const <DungeonEnemySpawnSpec>[
      DungeonEnemySpawnSpec(spawnId: 'a2_c2_musk1', archetypeId: 'intramuros_musketeer', col: 16, row: 23, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a2_c2_conq1', archetypeId: 'spanish_conquistador', col: 26, row: 29, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a2_c2_cannon1', archetypeId: 'spanish_cannon', col: 25, row: 17, patrolRadiusTiles: 0),
      DungeonEnemySpawnSpec(spawnId: 'a2_c2_horse1', archetypeId: 'spanish_horseman', col: 46, row: 29, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a2_c2_musk2', archetypeId: 'intramuros_musketeer', col: 47, row: 14, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a2_c2_bat1', archetypeId: 'belltower_bat', col: 66, row: 10, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a2_c2_lancer1', archetypeId: 'guardia_lancer', col: 80, row: 28, patrolRadiusTiles: 3),
      DungeonEnemySpawnSpec(spawnId: 'a2_c2_bat2', archetypeId: 'belltower_bat', col: 94, row: 10, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a2_c2_conq2', archetypeId: 'spanish_conquistador', col: 164, row: 29, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a2_c2_cannon2', archetypeId: 'spanish_cannon', col: 174, row: 22, patrolRadiusTiles: 0),
      DungeonEnemySpawnSpec(spawnId: 'a2_c2_horse2', archetypeId: 'spanish_horseman', col: 192, row: 29, patrolRadiusTiles: 6),
    ],
    c3Id: 'act2_c3_sanctuary',
    c3Title: 'La Solidaridad Press Sanctuary',
    c3Subtitle: 'Act II • Campfire Bench Checkpoint',
    c3LoreId: 'lore_act2_propaganda_press',
    c3ChestId: 'chest_act2_press_vault',
    c4Id: 'act2_c4_mateo_courtyard',
    c4Title: 'Cloister of the Sworn Duel',
    c4Subtitle: 'Act II • Ambush Trial, Rival Mateo & Conquistador Escort',
    c4Enemies: const <DungeonEnemySpawnSpec>[
      DungeonEnemySpawnSpec(spawnId: 'a2_c4_conq1', archetypeId: 'spanish_conquistador', col: 14, row: 27, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a2_c4_musk1', archetypeId: 'intramuros_musketeer', col: 22, row: 21, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a2_c4_cannon1', archetypeId: 'spanish_cannon', col: 41, row: 18, patrolRadiusTiles: 0),
      DungeonEnemySpawnSpec(spawnId: 'a2_c4_horse1', archetypeId: 'spanish_horseman', col: 54, row: 27, patrolRadiusTiles: 6),
      DungeonEnemySpawnSpec(spawnId: 'a2_c4_conq2', archetypeId: 'spanish_conquistador', col: 142, row: 27, patrolRadiusTiles: 4),
      DungeonEnemySpawnSpec(spawnId: 'a2_c4_musk2', archetypeId: 'intramuros_musketeer', col: 139, row: 21, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a2_c4_rival_mateo', archetypeId: 'rival_mateo', col: 162, row: 27, patrolRadiusTiles: 9),
      DungeonEnemySpawnSpec(spawnId: 'a2_c4_cannon2', archetypeId: 'spanish_cannon', col: 176, row: 21, patrolRadiusTiles: 0),
    ],
    c4AmbushWaves: const <DungeonAmbushWaveSpec>[
      DungeonAmbushWaveSpec(spawns: <DungeonEnemySpawnSpec>[
        DungeonEnemySpawnSpec(spawnId: 'a2_amb_w1_1', archetypeId: 'spanish_conquistador', col: 74, row: 27, patrolRadiusTiles: 8),
        DungeonEnemySpawnSpec(spawnId: 'a2_amb_w1_2', archetypeId: 'spanish_horseman', col: 108, row: 27, patrolRadiusTiles: 9),
        DungeonEnemySpawnSpec(spawnId: 'a2_amb_w1_3', archetypeId: 'intramuros_musketeer', col: 76, row: 21, patrolRadiusTiles: 2),
      ]),
      DungeonAmbushWaveSpec(spawns: <DungeonEnemySpawnSpec>[
        DungeonEnemySpawnSpec(spawnId: 'a2_amb_w2_1', archetypeId: 'guardia_lancer', col: 72, row: 27, patrolRadiusTiles: 8),
        DungeonEnemySpawnSpec(spawnId: 'a2_amb_w2_2', archetypeId: 'spanish_conquistador', col: 96, row: 27, patrolRadiusTiles: 8),
        DungeonEnemySpawnSpec(spawnId: 'a2_amb_w2_3', archetypeId: 'spanish_cannon', col: 110, row: 21, patrolRadiusTiles: 0),
        DungeonEnemySpawnSpec(spawnId: 'a2_amb_w2_4', archetypeId: 'belltower_bat', col: 92, row: 15, patrolRadiusTiles: 6),
      ]),
    ],
    c5Id: 'act2_c5_boss_valdes',
    c5Title: 'Viceroy\'s Garrison Hall',
    c5Subtitle: 'Act II Boss • Admiral Magellan',
    bossId: 'boss_valdes',
    c5HonorGuards: const <DungeonEnemySpawnSpec>[
      DungeonEnemySpawnSpec(spawnId: 'a2_c5_guard1', archetypeId: 'spanish_conquistador', col: 26, row: 21, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a2_c5_guard2', archetypeId: 'intramuros_musketeer', col: 45, row: 15, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a2_c5_guard3', archetypeId: 'spanish_horseman', col: 52, row: 21, patrolRadiusTiles: 6),
    ],
  );
}

// ─────────────────────────── ACT III — MALOLOS CATACOMBS ───────────────────────────

List<DungeonChamberSpec> _buildAct3Chambers() {
  return _buildActSuite(
    actNumber: 3,
    c1Floor: 'M',
    c2Floor: 'M',
    c3Floor: 'M',
    c4Floor: '#',
    c5Floor: '#',
    secretSanctuaryAlcove: false,
    gauntletHasChasm: true,
    c1Dark: false,
    c2Dark: true,
    c4Dark: true,
    c5Dark: false,
    prevBossRoomId: 'act2_c5_boss_valdes',
    prevBossLabel: '← Act II: Garrison Hall',
    nextActEntryRoomId: 'act4_c1_viaduct',
    nextActLabel: 'Act IV: Commonwealth Sky-Bridges →',
    c1EntryStorySceneId: 'story_act3_entry',
    c1Id: 'act3_c1_nave',
    c1Title: 'Candlelit Barasoain Nave',
    c1Subtitle: 'Act III • Malolos Republic Defense',
    c1LoreId: 'lore_act3_barasoain_assembly',
    c1SecretChestId: 'chest_act3_nave_relic',
    c1PuzzleChestId: 'chest_act3_puzzle_vault',
    c1Enemies: const <DungeonEnemySpawnSpec>[
      DungeonEnemySpawnSpec(spawnId: 'a3_c1_sword1', archetypeId: 'malolos_swordsman', col: 22, row: 25, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a3_c1_gren1', archetypeId: 'crypt_grenadier', col: 27, row: 19, patrolRadiusTiles: 3),
      DungeonEnemySpawnSpec(spawnId: 'a3_c1_banner1', archetypeId: 'tercio_banner_guard', col: 38, row: 25, patrolRadiusTiles: 4),
      DungeonEnemySpawnSpec(spawnId: 'a3_c1_acolyte1', archetypeId: 'tribunal_acolyte', col: 38, row: 12, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a3_c1_gren2', archetypeId: 'crypt_grenadier', col: 49, row: 16, patrolRadiusTiles: 3),
      DungeonEnemySpawnSpec(spawnId: 'a3_c1_sword2', archetypeId: 'malolos_swordsman', col: 54, row: 25, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a3_c1_conq1', archetypeId: 'spanish_conquistador', col: 92, row: 20, patrolRadiusTiles: 4),
      DungeonEnemySpawnSpec(spawnId: 'a3_c1_acolyte2', archetypeId: 'tribunal_acolyte', col: 128, row: 11, patrolRadiusTiles: 6),
      DungeonEnemySpawnSpec(spawnId: 'a3_c1_banner2', archetypeId: 'tercio_banner_guard', col: 154, row: 25, patrolRadiusTiles: 4),
      DungeonEnemySpawnSpec(spawnId: 'a3_c1_gren3', archetypeId: 'crypt_grenadier', col: 163, row: 19, patrolRadiusTiles: 3),
      DungeonEnemySpawnSpec(spawnId: 'a3_c1_sword3', archetypeId: 'malolos_swordsman', col: 168, row: 25, patrolRadiusTiles: 5),
    ],
    c2Id: 'act3_c2_catacombs',
    c2Title: 'Sunken Charter Catacombs',
    c2Subtitle: 'Act III • Crumble Abyss, Timed Bell & Teodoro\'s Scrolls',
    c2LoreId: 'lore_act3_separation_powers',
    c2Enemies: const <DungeonEnemySpawnSpec>[
      DungeonEnemySpawnSpec(spawnId: 'a3_c2_gren1', archetypeId: 'crypt_grenadier', col: 16, row: 23, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a3_c2_sword1', archetypeId: 'malolos_swordsman', col: 26, row: 29, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a3_c2_banner1', archetypeId: 'tercio_banner_guard', col: 25, row: 17, patrolRadiusTiles: 4),
      DungeonEnemySpawnSpec(spawnId: 'a3_c2_conq1', archetypeId: 'spanish_conquistador', col: 46, row: 29, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a3_c2_gren2', archetypeId: 'crypt_grenadier', col: 47, row: 14, patrolRadiusTiles: 3),
      DungeonEnemySpawnSpec(spawnId: 'a3_c2_acolyte1', archetypeId: 'tribunal_acolyte', col: 66, row: 10, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a3_c2_sword2', archetypeId: 'malolos_swordsman', col: 80, row: 28, patrolRadiusTiles: 3),
      DungeonEnemySpawnSpec(spawnId: 'a3_c2_acolyte2', archetypeId: 'tribunal_acolyte', col: 94, row: 10, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a3_c2_banner2', archetypeId: 'tercio_banner_guard', col: 164, row: 29, patrolRadiusTiles: 4),
      DungeonEnemySpawnSpec(spawnId: 'a3_c2_gren3', archetypeId: 'crypt_grenadier', col: 174, row: 22, patrolRadiusTiles: 3),
      DungeonEnemySpawnSpec(spawnId: 'a3_c2_horse1', archetypeId: 'spanish_horseman', col: 192, row: 29, patrolRadiusTiles: 6),
    ],
    c3Id: 'act3_c3_sanctuary',
    c3Title: 'Malolos Assembly Sanctuary',
    c3Subtitle: 'Act III • Campfire Bench Checkpoint',
    c3LoreId: 'lore_act3_barasoain_assembly',
    c3ChestId: 'chest_act3_assembly_vault',
    c4Id: 'act3_c4_switch_crypt',
    c4Title: 'Hall of the Three Branches',
    c4Subtitle: 'Act III • Ambush Trial & Charter Switch Gauntlet',
    c4Enemies: const <DungeonEnemySpawnSpec>[
      DungeonEnemySpawnSpec(spawnId: 'a3_c4_lancer1', archetypeId: 'guardia_lancer', col: 14, row: 27, patrolRadiusTiles: 4),
      DungeonEnemySpawnSpec(spawnId: 'a3_c4_gren1', archetypeId: 'crypt_grenadier', col: 34, row: 16, patrolRadiusTiles: 3),
      DungeonEnemySpawnSpec(spawnId: 'a3_c4_banner1', archetypeId: 'tercio_banner_guard', col: 56, row: 27, patrolRadiusTiles: 4),
      DungeonEnemySpawnSpec(spawnId: 'a3_c4_sword1', archetypeId: 'malolos_swordsman', col: 142, row: 27, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a3_c4_gren2', archetypeId: 'crypt_grenadier', col: 139, row: 21, patrolRadiusTiles: 3),
      DungeonEnemySpawnSpec(spawnId: 'a3_c4_banner2', archetypeId: 'tercio_banner_guard', col: 162, row: 27, patrolRadiusTiles: 4),
      DungeonEnemySpawnSpec(spawnId: 'a3_c4_musk1', archetypeId: 'intramuros_musketeer', col: 176, row: 21, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a3_c4_acolyte1', archetypeId: 'tribunal_acolyte', col: 158, row: 16, patrolRadiusTiles: 5),
    ],
    c4AmbushWaves: const <DungeonAmbushWaveSpec>[
      DungeonAmbushWaveSpec(spawns: <DungeonEnemySpawnSpec>[
        DungeonEnemySpawnSpec(spawnId: 'a3_amb_w1_1', archetypeId: 'malolos_swordsman', col: 74, row: 27, patrolRadiusTiles: 8),
        DungeonEnemySpawnSpec(spawnId: 'a3_amb_w1_2', archetypeId: 'tercio_banner_guard', col: 108, row: 27, patrolRadiusTiles: 6),
        DungeonEnemySpawnSpec(spawnId: 'a3_amb_w1_3', archetypeId: 'crypt_grenadier', col: 76, row: 21, patrolRadiusTiles: 3),
      ]),
      DungeonAmbushWaveSpec(spawns: <DungeonEnemySpawnSpec>[
        DungeonEnemySpawnSpec(spawnId: 'a3_amb_w2_1', archetypeId: 'spanish_horseman', col: 72, row: 27, patrolRadiusTiles: 9),
        DungeonEnemySpawnSpec(spawnId: 'a3_amb_w2_2', archetypeId: 'malolos_swordsman', col: 96, row: 27, patrolRadiusTiles: 8),
        DungeonEnemySpawnSpec(spawnId: 'a3_amb_w2_3', archetypeId: 'crypt_grenadier', col: 110, row: 21, patrolRadiusTiles: 3),
        DungeonEnemySpawnSpec(spawnId: 'a3_amb_w2_4', archetypeId: 'tribunal_acolyte', col: 92, row: 15, patrolRadiusTiles: 6),
      ]),
    ],
    c5Id: 'act3_c5_boss_calderon',
    c5Title: 'Sanctum of the First Republic',
    c5Subtitle: 'Act III Boss • Felipe Calderón',
    bossId: 'boss_calderon',
    bossSpawnRow: 15,
    c5HonorGuards: const <DungeonEnemySpawnSpec>[
      DungeonEnemySpawnSpec(spawnId: 'a3_c5_guard1', archetypeId: 'tercio_banner_guard', col: 26, row: 21, patrolRadiusTiles: 4),
      DungeonEnemySpawnSpec(spawnId: 'a3_c5_guard2', archetypeId: 'crypt_grenadier', col: 45, row: 15, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a3_c5_guard3', archetypeId: 'malolos_swordsman', col: 52, row: 21, patrolRadiusTiles: 5),
    ],
  );
}

// ─────────────────────────── ACT IV — 1935 COMMONWEALTH SKY-BRIDGES ───────────────────────────

List<DungeonChamberSpec> _buildAct4Chambers() {
  return _buildActSuite(
    actNumber: 4,
    c1Floor: '#',
    c2Floor: '#',
    c3Floor: '#',
    c4Floor: '#',
    c5Floor: '#',
    secretSanctuaryAlcove: true,
    gauntletHasChasm: true,
    c1Dark: false,
    c2Dark: false,
    c4Dark: false,
    c5Dark: false,
    prevBossRoomId: 'act3_c5_boss_calderon',
    prevBossLabel: '← Act III: First Republic Sanctum',
    nextActEntryRoomId: 'act5_c1_tunnel',
    nextActLabel: 'Act V: Corregidor Tunnels →',
    c1EntryStorySceneId: 'story_act4_entry',
    c1Id: 'act4_c1_viaduct',
    c1Title: 'Manila Deco Viaduct',
    c1Subtitle: 'Act IV • Art-Deco Sky-Bridge & Tomas\'s Relay',
    c1LoreId: 'lore_act4_commonwealth_charter',
    c1SecretChestId: 'chest_act4_viaduct_cache',
    c1PuzzleChestId: 'chest_act4_puzzle_vault',
    c1Enemies: const <DungeonEnemySpawnSpec>[
      DungeonEnemySpawnSpec(spawnId: 'a4_c1_auto1', archetypeId: 'deco_automaton', col: 22, row: 25, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a4_c1_sniper1', archetypeId: 'skybridge_sniper', col: 27, row: 19, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a4_c1_assn1', archetypeId: 'clockwork_assassin', col: 38, row: 25, patrolRadiusTiles: 6),
      DungeonEnemySpawnSpec(spawnId: 'a4_c1_sniper2', archetypeId: 'skybridge_sniper', col: 49, row: 16, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a4_c1_auto2', archetypeId: 'deco_automaton', col: 54, row: 25, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a4_c1_assn2', archetypeId: 'clockwork_assassin', col: 92, row: 20, patrolRadiusTiles: 4),
      DungeonEnemySpawnSpec(spawnId: 'a4_c1_bat1', archetypeId: 'belltower_bat', col: 128, row: 11, patrolRadiusTiles: 6),
      DungeonEnemySpawnSpec(spawnId: 'a4_c1_auto3', archetypeId: 'deco_automaton', col: 154, row: 25, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a4_c1_sniper3', archetypeId: 'skybridge_sniper', col: 163, row: 19, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a4_c1_assn3', archetypeId: 'clockwork_assassin', col: 168, row: 25, patrolRadiusTiles: 6),
    ],
    c2Id: 'act4_c2_clocktower',
    c2Title: 'Gearworks Ascent',
    c2Subtitle: 'Act IV • Clockwork Spire, Timed Bell & Signal Crew Rescue',
    c2LoreId: 'lore_act4_womens_suffrage',
    c2Enemies: const <DungeonEnemySpawnSpec>[
      DungeonEnemySpawnSpec(spawnId: 'a4_c2_sniper1', archetypeId: 'skybridge_sniper', col: 16, row: 23, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a4_c2_auto1', archetypeId: 'deco_automaton', col: 26, row: 29, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a4_c2_assn1', archetypeId: 'clockwork_assassin', col: 25, row: 17, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a4_c2_auto2', archetypeId: 'deco_automaton', col: 46, row: 29, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a4_c2_sniper2', archetypeId: 'skybridge_sniper', col: 47, row: 14, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a4_c2_bat1', archetypeId: 'belltower_bat', col: 66, row: 10, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a4_c2_assn2', archetypeId: 'clockwork_assassin', col: 80, row: 28, patrolRadiusTiles: 3),
      DungeonEnemySpawnSpec(spawnId: 'a4_c2_drone1', archetypeId: 'censor_drone', col: 94, row: 10, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a4_c2_auto3', archetypeId: 'deco_automaton', col: 164, row: 29, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a4_c2_sniper3', archetypeId: 'skybridge_sniper', col: 174, row: 22, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a4_c2_assn3', archetypeId: 'clockwork_assassin', col: 192, row: 29, patrolRadiusTiles: 6),
    ],
    c3Id: 'act4_c3_sanctuary',
    c3Title: 'Legislative Concourse Bench',
    c3Subtitle: 'Act IV • Campfire Bench Checkpoint',
    c3LoreId: 'lore_act4_commonwealth_charter',
    c3ChestId: 'chest_act4_concourse_vault',
    c4Id: 'act4_c4_sky_gauntlet',
    c4Title: 'High-Altitude Trial',
    c4Subtitle: 'Act IV • Ambush Trial, Grapple & Switch Chasm',
    c4Enemies: const <DungeonEnemySpawnSpec>[
      DungeonEnemySpawnSpec(spawnId: 'a4_c4_auto1', archetypeId: 'deco_automaton', col: 14, row: 27, patrolRadiusTiles: 4),
      DungeonEnemySpawnSpec(spawnId: 'a4_c4_sniper1', archetypeId: 'skybridge_sniper', col: 34, row: 16, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a4_c4_assn1', archetypeId: 'clockwork_assassin', col: 56, row: 27, patrolRadiusTiles: 6),
      DungeonEnemySpawnSpec(spawnId: 'a4_c4_auto2', archetypeId: 'deco_automaton', col: 142, row: 27, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a4_c4_sniper2', archetypeId: 'skybridge_sniper', col: 139, row: 21, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a4_c4_assn2', archetypeId: 'clockwork_assassin', col: 162, row: 27, patrolRadiusTiles: 6),
      DungeonEnemySpawnSpec(spawnId: 'a4_c4_sniper3', archetypeId: 'skybridge_sniper', col: 176, row: 21, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a4_c4_drone1', archetypeId: 'censor_drone', col: 158, row: 16, patrolRadiusTiles: 5),
    ],
    c4AmbushWaves: const <DungeonAmbushWaveSpec>[
      DungeonAmbushWaveSpec(spawns: <DungeonEnemySpawnSpec>[
        DungeonEnemySpawnSpec(spawnId: 'a4_amb_w1_1', archetypeId: 'deco_automaton', col: 74, row: 27, patrolRadiusTiles: 8),
        DungeonEnemySpawnSpec(spawnId: 'a4_amb_w1_2', archetypeId: 'clockwork_assassin', col: 108, row: 27, patrolRadiusTiles: 9),
        DungeonEnemySpawnSpec(spawnId: 'a4_amb_w1_3', archetypeId: 'skybridge_sniper', col: 76, row: 21, patrolRadiusTiles: 2),
      ]),
      DungeonAmbushWaveSpec(spawns: <DungeonEnemySpawnSpec>[
        DungeonEnemySpawnSpec(spawnId: 'a4_amb_w2_1', archetypeId: 'clockwork_assassin', col: 72, row: 27, patrolRadiusTiles: 9),
        DungeonEnemySpawnSpec(spawnId: 'a4_amb_w2_2', archetypeId: 'deco_automaton', col: 96, row: 27, patrolRadiusTiles: 8),
        DungeonEnemySpawnSpec(spawnId: 'a4_amb_w2_3', archetypeId: 'skybridge_sniper', col: 110, row: 21, patrolRadiusTiles: 2),
        DungeonEnemySpawnSpec(spawnId: 'a4_amb_w2_4', archetypeId: 'censor_drone', col: 92, row: 15, patrolRadiusTiles: 6),
      ]),
    ],
    c5Id: 'act4_c5_boss_warden',
    c5Title: 'Dome of Checks & Balances',
    c5Subtitle: 'Act IV Boss • Commonwealth Warden',
    bossId: 'boss_commonwealth_warden',
    c5HonorGuards: const <DungeonEnemySpawnSpec>[
      DungeonEnemySpawnSpec(spawnId: 'a4_c5_guard1', archetypeId: 'deco_automaton', col: 26, row: 21, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a4_c5_guard2', archetypeId: 'skybridge_sniper', col: 45, row: 15, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a4_c5_guard3', archetypeId: 'clockwork_assassin', col: 52, row: 21, patrolRadiusTiles: 6),
    ],
  );
}

// ─────────────────────────── ACT V — WWII CORREGIDOR & IMPERIAL GARRISON ───────────────────────────

List<DungeonChamberSpec> _buildAct5Chambers() {
  return _buildActSuite(
    actNumber: 5,
    c1Floor: '#',
    c2Floor: '#',
    c3Floor: '#',
    c4Floor: '#',
    c5Floor: '#',
    secretSanctuaryAlcove: false,
    gauntletHasChasm: false,
    c1Dark: true,
    c2Dark: true,
    c4Dark: true,
    c5Dark: true,
    prevBossRoomId: 'act4_c5_boss_warden',
    prevBossLabel: '← Act IV: Dome of Checks & Balances',
    nextActEntryRoomId: 'act6_c1_precinct',
    nextActLabel: 'Act VI: The Obsidian Vault →',
    c1EntryStorySceneId: 'story_act5_entry',
    c1Id: 'act5_c1_tunnel',
    c1Title: 'Malinta West Portal',
    c1Subtitle: 'Act V • Fight Imperial Japanese Katana Warriors',
    c1LoreId: 'lore_act5_malinta_resistance',
    c1SecretChestId: 'chest_act5_armory_secret',
    c1PuzzleChestId: 'chest_act5_puzzle_vault',
    c1Enemies: const <DungeonEnemySpawnSpec>[
      DungeonEnemySpawnSpec(spawnId: 'a5_c1_katana1', archetypeId: 'japanese_katana_warrior', col: 22, row: 25, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a5_c1_archer1', archetypeId: 'japanese_archer', col: 27, row: 19, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a5_c1_sumo1', archetypeId: 'japanese_sumo', col: 38, row: 25, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a5_c1_mortar1', archetypeId: 'bunker_mortar', col: 49, row: 16, patrolRadiusTiles: 0),
      DungeonEnemySpawnSpec(spawnId: 'a5_c1_commando1', archetypeId: 'imperial_commando', col: 54, row: 25, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a5_c1_katana2', archetypeId: 'japanese_katana_warrior', col: 92, row: 20, patrolRadiusTiles: 4),
      DungeonEnemySpawnSpec(spawnId: 'a5_c1_sumo2', archetypeId: 'japanese_sumo', col: 154, row: 25, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a5_c1_archer2', archetypeId: 'japanese_archer', col: 163, row: 19, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a5_c1_katana3', archetypeId: 'japanese_katana_warrior', col: 168, row: 25, patrolRadiusTiles: 5),
    ],
    c2Id: 'act5_c2_trenches',
    c2Title: 'Artillery Ravine',
    c2Subtitle: 'Act V • Katana Trench, Timed Bell & Medic Nieves\'s Liberation',
    c2LoreId: 'lore_act5_guerrilla_unity',
    c2Enemies: const <DungeonEnemySpawnSpec>[
      DungeonEnemySpawnSpec(spawnId: 'a5_c2_archer1', archetypeId: 'japanese_archer', col: 16, row: 23, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a5_c2_katana1', archetypeId: 'japanese_katana_warrior', col: 26, row: 29, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a5_c2_mortar1', archetypeId: 'bunker_mortar', col: 25, row: 17, patrolRadiusTiles: 0),
      DungeonEnemySpawnSpec(spawnId: 'a5_c2_sumo1', archetypeId: 'japanese_sumo', col: 46, row: 29, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a5_c2_archer2', archetypeId: 'japanese_archer', col: 47, row: 14, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a5_c2_commando1', archetypeId: 'imperial_commando', col: 80, row: 28, patrolRadiusTiles: 3),
      DungeonEnemySpawnSpec(spawnId: 'a5_c2_katana2', archetypeId: 'japanese_katana_warrior', col: 164, row: 29, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a5_c2_archer3', archetypeId: 'japanese_archer', col: 174, row: 22, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a5_c2_sumo_e1', archetypeId: 'japanese_sumo_elite', col: 192, row: 29, patrolRadiusTiles: 5),
    ],
    c3Id: 'act5_c3_sanctuary',
    c3Title: 'Guerrilla Radio Sanctuary',
    c3Subtitle: 'Act V • Campfire Bench Checkpoint',
    c3LoreId: 'lore_act5_malinta_resistance',
    c3ChestId: 'chest_act5_radio_cache',
    c4Id: 'act5_c4_mateo_bunker',
    c4Title: 'Battery Way Crossing',
    c4Subtitle: 'Act V • Imperial Ambush, Rival Mateo Rematch & Katana Guard',
    c4Enemies: const <DungeonEnemySpawnSpec>[
      DungeonEnemySpawnSpec(spawnId: 'a5_c4_katana1', archetypeId: 'japanese_katana_warrior', col: 14, row: 27, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a5_c4_archer1', archetypeId: 'japanese_archer', col: 22, row: 21, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a5_c4_mortar1', archetypeId: 'bunker_mortar', col: 41, row: 18, patrolRadiusTiles: 0),
      DungeonEnemySpawnSpec(spawnId: 'a5_c4_sumo1', archetypeId: 'japanese_sumo', col: 54, row: 27, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a5_c4_commando1', archetypeId: 'imperial_commando', col: 142, row: 27, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a5_c4_archer2', archetypeId: 'japanese_archer', col: 139, row: 21, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a5_c4_rival_mateo', archetypeId: 'rival_mateo', col: 162, row: 27, patrolRadiusTiles: 8),
      DungeonEnemySpawnSpec(spawnId: 'a5_c4_mortar2', archetypeId: 'bunker_mortar', col: 176, row: 21, patrolRadiusTiles: 0),
    ],
    c4AmbushWaves: const <DungeonAmbushWaveSpec>[
      DungeonAmbushWaveSpec(spawns: <DungeonEnemySpawnSpec>[
        DungeonEnemySpawnSpec(spawnId: 'a5_amb_w1_1', archetypeId: 'japanese_katana_warrior', col: 74, row: 27, patrolRadiusTiles: 8),
        DungeonEnemySpawnSpec(spawnId: 'a5_amb_w1_2', archetypeId: 'japanese_sumo', col: 108, row: 27, patrolRadiusTiles: 7),
        DungeonEnemySpawnSpec(spawnId: 'a5_amb_w1_3', archetypeId: 'japanese_archer', col: 76, row: 21, patrolRadiusTiles: 2),
      ]),
      DungeonAmbushWaveSpec(spawns: <DungeonEnemySpawnSpec>[
        DungeonEnemySpawnSpec(spawnId: 'a5_amb_w2_1', archetypeId: 'imperial_commando', col: 72, row: 27, patrolRadiusTiles: 8),
        DungeonEnemySpawnSpec(spawnId: 'a5_amb_w2_2', archetypeId: 'japanese_sumo_elite', col: 96, row: 27, patrolRadiusTiles: 7),
        DungeonEnemySpawnSpec(spawnId: 'a5_amb_w2_3', archetypeId: 'japanese_katana_warrior', col: 112, row: 27, patrolRadiusTiles: 8),
        DungeonEnemySpawnSpec(spawnId: 'a5_amb_w2_4', archetypeId: 'japanese_archer', col: 110, row: 21, patrolRadiusTiles: 2),
      ]),
    ],
    c5Id: 'act5_c5_boss_commander',
    c5Title: 'Command Bunker Citadel',
    c5Subtitle: 'Act V Boss • Commander Kuroda',
    bossId: 'boss_imperial_commander',
    c5HonorGuards: const <DungeonEnemySpawnSpec>[
      DungeonEnemySpawnSpec(spawnId: 'a5_c5_guard1', archetypeId: 'japanese_katana_warrior', col: 26, row: 21, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a5_c5_guard2', archetypeId: 'japanese_archer', col: 45, row: 15, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a5_c5_guard3', archetypeId: 'japanese_sumo_elite', col: 52, row: 21, patrolRadiusTiles: 5),
    ],
  );
}

// ─────────────────────────── ACT VI — MARTIAL LAW OBSIDIAN VAULT ───────────────────────────

List<DungeonChamberSpec> _buildAct6Chambers() {
  return _buildActSuite(
    actNumber: 6,
    c1Floor: '#',
    c2Floor: '#',
    c3Floor: '#',
    c4Floor: '#',
    c5Floor: '#',
    secretSanctuaryAlcove: true,
    gauntletHasChasm: true,
    c1Dark: true,
    c2Dark: true,
    c4Dark: true,
    c5Dark: true,
    prevBossRoomId: 'act5_c5_boss_commander',
    prevBossLabel: '← Act V: Command Bunker',
    nextActEntryRoomId: 'act7_c1_ascension',
    nextActLabel: 'Act VII: Golden Altar of 1987 →',
    c1EntryStorySceneId: 'story_act6_entry',
    c1Id: 'act6_c1_precinct',
    c1Title: 'Blackout Checkpoints',
    c1Subtitle: 'Act VI • Obsidian Precinct & Leni\'s Newsroom',
    c1LoreId: 'lore_act6_writ_habeas',
    c1SecretChestId: 'chest_act6_samizdat_vault',
    c1PuzzleChestId: 'chest_act6_puzzle_vault',
    c1Enemies: const <DungeonEnemySpawnSpec>[
      DungeonEnemySpawnSpec(spawnId: 'a6_c1_jug1', archetypeId: 'iron_juggernaut', col: 22, row: 25, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a6_c1_sniper1', archetypeId: 'skybridge_sniper', col: 27, row: 19, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a6_c1_drone1', archetypeId: 'censor_drone', col: 38, row: 12, patrolRadiusTiles: 6),
      DungeonEnemySpawnSpec(spawnId: 'a6_c1_assn1', archetypeId: 'clockwork_assassin', col: 52, row: 25, patrolRadiusTiles: 6),
      DungeonEnemySpawnSpec(spawnId: 'a6_c1_gren1', archetypeId: 'crypt_grenadier', col: 49, row: 16, patrolRadiusTiles: 3),
      DungeonEnemySpawnSpec(spawnId: 'a6_c1_jug2', archetypeId: 'iron_juggernaut', col: 92, row: 20, patrolRadiusTiles: 4),
      DungeonEnemySpawnSpec(spawnId: 'a6_c1_drone2', archetypeId: 'censor_drone', col: 128, row: 11, patrolRadiusTiles: 6),
      DungeonEnemySpawnSpec(spawnId: 'a6_c1_banner1', archetypeId: 'tercio_banner_guard', col: 154, row: 25, patrolRadiusTiles: 4),
      DungeonEnemySpawnSpec(spawnId: 'a6_c1_sniper2', archetypeId: 'skybridge_sniper', col: 163, row: 19, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a6_c1_jug3', archetypeId: 'iron_juggernaut', col: 168, row: 25, patrolRadiusTiles: 5),
    ],
    c2Id: 'act6_c2_panopticon',
    c2Title: 'Surveillance Shaft',
    c2Subtitle: 'Act VI • Panopticon Ascent, Timed Bell & Jun\'s Liberation',
    c2LoreId: 'lore_act6_edsa_vigil',
    c2Enemies: const <DungeonEnemySpawnSpec>[
      DungeonEnemySpawnSpec(spawnId: 'a6_c2_sniper1', archetypeId: 'skybridge_sniper', col: 16, row: 23, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a6_c2_jug1', archetypeId: 'iron_juggernaut', col: 26, row: 29, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a6_c2_assn1', archetypeId: 'clockwork_assassin', col: 25, row: 17, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a6_c2_jug2', archetypeId: 'iron_juggernaut', col: 46, row: 29, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a6_c2_sniper2', archetypeId: 'skybridge_sniper', col: 47, row: 14, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a6_c2_drone1', archetypeId: 'censor_drone', col: 66, row: 10, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a6_c2_assn2', archetypeId: 'clockwork_assassin', col: 80, row: 28, patrolRadiusTiles: 3),
      DungeonEnemySpawnSpec(spawnId: 'a6_c2_drone2', archetypeId: 'censor_drone', col: 94, row: 10, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a6_c2_jug3', archetypeId: 'iron_juggernaut', col: 164, row: 29, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a6_c2_gren1', archetypeId: 'crypt_grenadier', col: 174, row: 22, patrolRadiusTiles: 3),
      DungeonEnemySpawnSpec(spawnId: 'a6_c2_assn3', archetypeId: 'clockwork_assassin', col: 192, row: 29, patrolRadiusTiles: 6),
    ],
    c3Id: 'act6_c3_sanctuary',
    c3Title: 'EDSA Vigil Sanctuary',
    c3Subtitle: 'Act VI • Campfire Bench Checkpoint',
    c3LoreId: 'lore_act6_edsa_vigil',
    c3ChestId: 'chest_act6_edsa_vigil_chest',
    c4Id: 'act6_c4_vault_gauntlet',
    c4Title: 'Corridor of Silence',
    c4Subtitle: 'Act VI • Panopticon Ambush & Charter Switch Gauntlet',
    c4Enemies: const <DungeonEnemySpawnSpec>[
      DungeonEnemySpawnSpec(spawnId: 'a6_c4_jug1', archetypeId: 'iron_juggernaut', col: 14, row: 27, patrolRadiusTiles: 4),
      DungeonEnemySpawnSpec(spawnId: 'a6_c4_sniper1', archetypeId: 'skybridge_sniper', col: 34, row: 16, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a6_c4_assn1', archetypeId: 'clockwork_assassin', col: 56, row: 27, patrolRadiusTiles: 6),
      DungeonEnemySpawnSpec(spawnId: 'a6_c4_jug2', archetypeId: 'iron_juggernaut', col: 142, row: 27, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a6_c4_sniper2', archetypeId: 'skybridge_sniper', col: 139, row: 21, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a6_c4_banner1', archetypeId: 'tercio_banner_guard', col: 162, row: 27, patrolRadiusTiles: 4),
      DungeonEnemySpawnSpec(spawnId: 'a6_c4_gren1', archetypeId: 'crypt_grenadier', col: 176, row: 21, patrolRadiusTiles: 3),
      DungeonEnemySpawnSpec(spawnId: 'a6_c4_drone1', archetypeId: 'censor_drone', col: 158, row: 16, patrolRadiusTiles: 5),
    ],
    c4AmbushWaves: const <DungeonAmbushWaveSpec>[
      DungeonAmbushWaveSpec(spawns: <DungeonEnemySpawnSpec>[
        DungeonEnemySpawnSpec(spawnId: 'a6_amb_w1_1', archetypeId: 'iron_juggernaut', col: 74, row: 27, patrolRadiusTiles: 8),
        DungeonEnemySpawnSpec(spawnId: 'a6_amb_w1_2', archetypeId: 'clockwork_assassin', col: 108, row: 27, patrolRadiusTiles: 9),
        DungeonEnemySpawnSpec(spawnId: 'a6_amb_w1_3', archetypeId: 'censor_drone', col: 92, row: 15, patrolRadiusTiles: 6),
      ]),
      DungeonAmbushWaveSpec(spawns: <DungeonEnemySpawnSpec>[
        DungeonEnemySpawnSpec(spawnId: 'a6_amb_w2_1', archetypeId: 'iron_juggernaut', col: 72, row: 27, patrolRadiusTiles: 8),
        DungeonEnemySpawnSpec(spawnId: 'a6_amb_w2_2', archetypeId: 'tercio_banner_guard', col: 96, row: 27, patrolRadiusTiles: 6),
        DungeonEnemySpawnSpec(spawnId: 'a6_amb_w2_3', archetypeId: 'clockwork_assassin', col: 112, row: 27, patrolRadiusTiles: 9),
        DungeonEnemySpawnSpec(spawnId: 'a6_amb_w2_4', archetypeId: 'skybridge_sniper', col: 110, row: 21, patrolRadiusTiles: 2),
      ]),
    ],
    c5Id: 'act6_c5_boss_censor',
    c5Title: 'Chamber of the Iron Censor',
    c5Subtitle: 'Act VI 3-Phase Boss • The Iron Censor',
    bossId: 'boss_iron_censor',
    c5HonorGuards: const <DungeonEnemySpawnSpec>[
      DungeonEnemySpawnSpec(spawnId: 'a6_c5_guard1', archetypeId: 'iron_juggernaut', col: 26, row: 21, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a6_c5_guard2', archetypeId: 'skybridge_sniper', col: 45, row: 15, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a6_c5_guard3', archetypeId: 'clockwork_assassin', col: 52, row: 21, patrolRadiusTiles: 6),
    ],
  );
}

// ─────────────────────────── ACT VII — 1987 GOLDEN ALTAR FINALE ───────────────────────────

List<DungeonChamberSpec> _buildAct7Chambers() {
  return _buildActSuite(
    actNumber: 7,
    c1Floor: 'M',
    c2Floor: 'M',
    c3Floor: 'M',
    c4Floor: '#',
    c5Floor: 'M',
    secretSanctuaryAlcove: false,
    gauntletHasChasm: false,
    c1Dark: false,
    c2Dark: false,
    c4Dark: false,
    c5Dark: false,
    prevBossRoomId: 'act6_c5_boss_censor',
    prevBossLabel: '← Act VI: Iron Censor Chamber',
    c1EntryStorySceneId: 'story_act7_entry',
    c1Id: 'act7_c1_ascension',
    c1Title: 'Steps of People Power',
    c1Subtitle: 'Act VII • Golden Rotunda & Teacher Rosa\'s Vigil',
    c1LoreId: 'lore_act7_bill_of_rights',
    c1SecretChestId: 'chest_act7_steps_vault',
    c1PuzzleChestId: 'chest_act7_puzzle_vault',
    c1Enemies: const <DungeonEnemySpawnSpec>[
      DungeonEnemySpawnSpec(spawnId: 'a7_c1_sword1', archetypeId: 'malolos_swordsman', col: 22, row: 25, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a7_c1_archer1', archetypeId: 'japanese_archer', col: 27, row: 19, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a7_c1_katana1', archetypeId: 'japanese_katana_warrior', col: 38, row: 25, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a7_c1_cannon1', archetypeId: 'spanish_cannon', col: 49, row: 16, patrolRadiusTiles: 0),
      DungeonEnemySpawnSpec(spawnId: 'a7_c1_horse1', archetypeId: 'spanish_horseman', col: 54, row: 25, patrolRadiusTiles: 6),
      DungeonEnemySpawnSpec(spawnId: 'a7_c1_assn1', archetypeId: 'clockwork_assassin', col: 92, row: 20, patrolRadiusTiles: 4),
      DungeonEnemySpawnSpec(spawnId: 'a7_c1_drone1', archetypeId: 'censor_drone', col: 128, row: 11, patrolRadiusTiles: 6),
      DungeonEnemySpawnSpec(spawnId: 'a7_c1_sumo1', archetypeId: 'japanese_sumo_elite', col: 154, row: 25, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a7_c1_sniper1', archetypeId: 'skybridge_sniper', col: 163, row: 19, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a7_c1_jug1', archetypeId: 'iron_juggernaut', col: 168, row: 25, patrolRadiusTiles: 5),
    ],
    c2Id: 'act7_c2_scales',
    c2Title: 'Bridge of the Bill of Rights',
    c2Subtitle: 'Act VII • Grand Chasm, Timed Bell & Tala\'s Banner',
    c2LoreId: 'lore_act7_sovereign_people',
    c2Enemies: const <DungeonEnemySpawnSpec>[
      DungeonEnemySpawnSpec(spawnId: 'a7_c2_sniper1', archetypeId: 'skybridge_sniper', col: 16, row: 23, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a7_c2_horse1', archetypeId: 'spanish_horseman', col: 26, row: 29, patrolRadiusTiles: 6),
      DungeonEnemySpawnSpec(spawnId: 'a7_c2_gren1', archetypeId: 'crypt_grenadier', col: 25, row: 17, patrolRadiusTiles: 3),
      DungeonEnemySpawnSpec(spawnId: 'a7_c2_sumo1', archetypeId: 'japanese_sumo_elite', col: 46, row: 29, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a7_c2_archer1', archetypeId: 'japanese_archer', col: 47, row: 14, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a7_c2_drone1', archetypeId: 'censor_drone', col: 66, row: 10, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a7_c2_commando1', archetypeId: 'imperial_commando', col: 80, row: 28, patrolRadiusTiles: 3),
      DungeonEnemySpawnSpec(spawnId: 'a7_c2_acolyte1', archetypeId: 'tribunal_acolyte', col: 94, row: 10, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a7_c2_banner1', archetypeId: 'tercio_banner_guard', col: 164, row: 29, patrolRadiusTiles: 4),
      DungeonEnemySpawnSpec(spawnId: 'a7_c2_cannon1', archetypeId: 'spanish_cannon', col: 174, row: 22, patrolRadiusTiles: 0),
      DungeonEnemySpawnSpec(spawnId: 'a7_c2_assn1', archetypeId: 'clockwork_assassin', col: 192, row: 29, patrolRadiusTiles: 6),
    ],
    c3Id: 'act7_c3_sanctuary',
    c3Title: 'Sovereign Flame Sanctuary',
    c3Subtitle: 'Act VII • Final Campfire Bench',
    c3LoreId: 'lore_act7_sovereign_people',
    c3ChestId: 'chest_act7_sanctuary_final',
    c4Id: 'act7_c4_hall_of_charters',
    c4Title: 'Hall of the Six Seals',
    c4Subtitle: 'Act VII • Final Era Gauntlet & Sovereign Ambush',
    c4Enemies: const <DungeonEnemySpawnSpec>[
      DungeonEnemySpawnSpec(spawnId: 'a7_c4_auto1', archetypeId: 'deco_automaton', col: 14, row: 27, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a7_c4_archer1', archetypeId: 'japanese_archer', col: 22, row: 21, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a7_c4_cannon1', archetypeId: 'spanish_cannon', col: 41, row: 18, patrolRadiusTiles: 0),
      DungeonEnemySpawnSpec(spawnId: 'a7_c4_katana1', archetypeId: 'japanese_katana_warrior', col: 54, row: 27, patrolRadiusTiles: 6),
      DungeonEnemySpawnSpec(spawnId: 'a7_c4_jug1', archetypeId: 'iron_juggernaut', col: 142, row: 27, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a7_c4_gren1', archetypeId: 'crypt_grenadier', col: 139, row: 21, patrolRadiusTiles: 3),
      DungeonEnemySpawnSpec(spawnId: 'a7_c4_sumo1', archetypeId: 'japanese_sumo_elite', col: 162, row: 27, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a7_c4_sniper1', archetypeId: 'skybridge_sniper', col: 176, row: 21, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a7_c4_acolyte1', archetypeId: 'tribunal_acolyte', col: 158, row: 16, patrolRadiusTiles: 5),
    ],
    c4AmbushWaves: const <DungeonAmbushWaveSpec>[
      DungeonAmbushWaveSpec(spawns: <DungeonEnemySpawnSpec>[
        DungeonEnemySpawnSpec(spawnId: 'a7_amb_w1_1', archetypeId: 'spanish_horseman', col: 74, row: 27, patrolRadiusTiles: 9),
        DungeonEnemySpawnSpec(spawnId: 'a7_amb_w1_2', archetypeId: 'japanese_katana_warrior', col: 108, row: 27, patrolRadiusTiles: 8),
        DungeonEnemySpawnSpec(spawnId: 'a7_amb_w1_3', archetypeId: 'tercio_banner_guard', col: 92, row: 27, patrolRadiusTiles: 6),
      ]),
      DungeonAmbushWaveSpec(spawns: <DungeonEnemySpawnSpec>[
        DungeonEnemySpawnSpec(spawnId: 'a7_amb_w2_1', archetypeId: 'japanese_sumo_elite', col: 72, row: 27, patrolRadiusTiles: 7),
        DungeonEnemySpawnSpec(spawnId: 'a7_amb_w2_2', archetypeId: 'clockwork_assassin', col: 96, row: 27, patrolRadiusTiles: 9),
        DungeonEnemySpawnSpec(spawnId: 'a7_amb_w2_3', archetypeId: 'iron_juggernaut', col: 112, row: 27, patrolRadiusTiles: 8),
        DungeonEnemySpawnSpec(spawnId: 'a7_amb_w2_4', archetypeId: 'censor_drone', col: 92, row: 15, patrolRadiusTiles: 6),
      ]),
    ],
    c5Id: 'act7_c5_boss_sovereign',
    c5Title: 'The Sovereign Altar of 1987',
    c5Subtitle: 'Final 3-Phase Boss • The Sovereign Guardian',
    bossId: 'boss_sovereign_guardian',
    c5HonorGuards: const <DungeonEnemySpawnSpec>[
      DungeonEnemySpawnSpec(spawnId: 'a7_c5_guard1', archetypeId: 'tercio_banner_guard', col: 26, row: 21, patrolRadiusTiles: 5),
      DungeonEnemySpawnSpec(spawnId: 'a7_c5_guard2', archetypeId: 'japanese_archer', col: 45, row: 15, patrolRadiusTiles: 2),
      DungeonEnemySpawnSpec(spawnId: 'a7_c5_guard3', archetypeId: 'japanese_sumo_elite', col: 52, row: 21, patrolRadiusTiles: 5),
    ],
  );
}

// ═══════════════════════════════════════════════════════════════════════════
//  LOOKUP HELPERS & AUTOMATED STRUCTURAL WORLD VALIDATOR
// ═══════════════════════════════════════════════════════════════════════════

DungeonChamberSpec lookupDungeonChamber(String chamberId) {
  return kDungeonChambersById[chamberId] ?? kDungeonChambersById['act1_c1_shore']!;
}

DungeonActWorldSpec actSpecForNumber(int actNumber) {
  final idx = (actNumber - 1).clamp(0, kDungeonActWorlds.length - 1);
  return kDungeonActWorlds[idx];
}

List<DungeonChamberSpec> chambersForAct(int actNumber) {
  final act = actSpecForNumber(actNumber);
  return act.chamberIds
      .map((id) => kDungeonChambersById[id])
      .whereType<DungeonChamberSpec>()
      .toList(growable: false);
}

/// Validates structural integrity across all 35 chambers, exits, spawn points,
/// moving platforms, ambush waves, enemy archetypes, bosses, treasure chests,
/// lore tablets, and friendly NPCs!
List<String> validateAllDungeonMaps() {
  final errors = <String>[];

  if (kDungeonActWorlds.length != 7) {
    errors.add('Expected 7 Acts, found ${kDungeonActWorlds.length}');
  }

  for (final act in kDungeonActWorlds) {
    for (final cid in act.chamberIds) {
      if (!kDungeonChambersById.containsKey(cid)) {
        errors.add('Act ${act.actNumber} references missing chamber "$cid"');
      }
    }
    if (!kDungeonChambersById.containsKey(act.entryChamberId)) {
      errors.add('Act ${act.actNumber} missing entryChamberId "${act.entryChamberId}"');
    }
    if (!kDungeonChambersById.containsKey(act.bossChamberId)) {
      errors.add('Act ${act.actNumber} missing bossChamberId "${act.bossChamberId}"');
    }
    if (lookupDungeonArchetype(act.bossId) == null) {
      errors.add('Act ${act.actNumber} unknown bossId "${act.bossId}"');
    }
  }

  for (final spec in kDungeonChambersById.values) {
    if (spec.asciiGrid.isEmpty) {
      errors.add('${spec.id}: empty asciiGrid');
      continue;
    }
    final expectedCols = spec.cols;
    for (var r = 0; r < spec.rows; r++) {
      if (spec.asciiGrid[r].length != expectedCols) {
        errors.add(
          '${spec.id}: row $r length ${spec.asciiGrid[r].length} != $expectedCols',
        );
      }
    }

    final spawnTile = spec.tileAt(spec.defaultSpawnCol, spec.defaultSpawnRow);
    if (spawnTile.isFullSolid || spawnTile.isHazard) {
      errors.add(
        '${spec.id}: default spawn (${spec.defaultSpawnCol},${spec.defaultSpawnRow}) blocked by $spawnTile',
      );
    }

    for (final ex in spec.exits) {
      final target = kDungeonChambersById[ex.targetRoomId];
      if (target == null) {
        errors.add('${spec.id}: exit targets missing room "${ex.targetRoomId}"');
        continue;
      }
      final portalTile = spec.tileAt(ex.col, ex.row);
      if (portalTile != DungeonTileType.roomPortal) {
        errors.add(
          '${spec.id}: exit at (${ex.col},${ex.row}) is $portalTile instead of roomPortal',
        );
      }
      final landTile = target.tileAt(ex.targetSpawnCol, ex.targetSpawnRow);
      if (landTile.isFullSolid || landTile.isHazard) {
        errors.add(
          '${spec.id} -> ${target.id}: target spawn (${ex.targetSpawnCol},${ex.targetSpawnRow}) blocked by $landTile',
        );
      }
    }

    for (final sp in spec.enemySpawns) {
      if (lookupDungeonArchetype(sp.archetypeId) == null) {
        errors.add('${spec.id}: unknown enemy archetype "${sp.archetypeId}"');
      }
      final t = spec.tileAt(sp.col, sp.row);
      if (t.isFullSolid) {
        errors.add(
          '${spec.id}: enemy ${sp.spawnId} spawned inside solid tile at (${sp.col},${sp.row})',
        );
      }
    }

    for (var wi = 0; wi < spec.ambushWaves.length; wi++) {
      for (final sp in spec.ambushWaves[wi].spawns) {
        if (lookupDungeonArchetype(sp.archetypeId) == null) {
          errors.add(
            '${spec.id}: ambush wave $wi unknown enemy archetype "${sp.archetypeId}"',
          );
        }
        final t = spec.tileAt(sp.col, sp.row);
        if (t.isFullSolid) {
          errors.add(
            '${spec.id}: ambush enemy ${sp.spawnId} spawned inside solid tile at (${sp.col},${sp.row})',
          );
        }
      }
    }

    for (final mp in spec.movingPlatforms) {
      if (mp.startCol < 1 ||
          mp.endCol + mp.widthTiles >= spec.cols ||
          mp.startRow < 1 ||
          mp.endRow < 1 ||
          mp.startRow >= spec.rows - 1 ||
          mp.endRow >= spec.rows - 1) {
        errors.add('${spec.id}: moving platform "${mp.id}" out of chamber bounds');
      }
    }

    if (spec.bossId != null) {
      if (lookupDungeonArchetype(spec.bossId!) == null) {
        errors.add('${spec.id}: unknown bossId "${spec.bossId}"');
      }
      final bt = spec.tileAt(spec.bossSpawnCol, spec.bossSpawnRow);
      if (bt.isFullSolid) {
        errors.add('${spec.id}: boss spawned inside solid tile');
      }
    }

    for (final chestId in spec.chestRewardIds) {
      if (!kDungeonChestRewards.containsKey(chestId)) {
        errors.add('${spec.id}: missing chest reward "$chestId"');
      }
    }
    for (final entry in spec.chestRewardsByTile.entries) {
      if (!kDungeonChestRewards.containsKey(entry.value)) {
        errors.add('${spec.id}: missing tile chest reward "${entry.value}"');
      }
    }
    for (final loreId in spec.loreTabletIds) {
      if (!kDungeonLoreTablets.containsKey(loreId)) {
        errors.add('${spec.id}: missing lore tablet "$loreId"');
      }
    }
    for (final entry in spec.loreTabletsByTile.entries) {
      if (!kDungeonLoreTablets.containsKey(entry.value)) {
        errors.add('${spec.id}: missing tile lore tablet "${entry.value}"');
      }
    }

    for (final prop in spec.worldProps) {
      if (prop.col < 1 ||
          prop.col >= spec.cols - 1 ||
          prop.row < 1 ||
          prop.row >= spec.rows - 1) {
        errors.add('${spec.id}: worldProp ${prop.kind.name} out of bounds at (${prop.col},${prop.row})');
        continue;
      }
      final below = spec.tileAt(prop.col, prop.row + 1);
      if (!below.isFullSolid && !below.isOneWay) {
        errors.add('${spec.id}: worldProp ${prop.kind.name} floating at (${prop.col},${prop.row})');
      }
    }
  }

  // Validate all 14 Friendly Filipino NPCs sit on valid open tiles above solid ground!
  for (final npc in kDungeonNpcAllies) {
    final room = kDungeonChambersById[npc.chamberId];
    if (room == null) {
      errors.add('NPC ${npc.id} references unknown chamber "${npc.chamberId}"');
      continue;
    }
    final standTile = room.tileAt(npc.col, npc.row);
    final belowTile = room.tileAt(npc.col, npc.row + 1);
    if (standTile.isFullSolid || standTile.isHazard) {
      errors.add('NPC ${npc.id} blocked at (${npc.col},${npc.row}) in ${room.id}');
    }
    if (!belowTile.isFullSolid && belowTile != DungeonTileType.oneWayBridge) {
      errors.add('NPC ${npc.id} has no solid floor below (${npc.col},${npc.row}) in ${room.id}');
    }
  }

  return errors;
}
