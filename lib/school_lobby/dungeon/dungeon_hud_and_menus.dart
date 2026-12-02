import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../spritecast_engine.dart';
import 'dungeon_enemies.dart';
import 'dungeon_maps.dart';
import 'dungeon_models.dart';
import 'dungeon_story.dart';

/// Deterministic Fisher-Yates permutation of `0..count-1` keyed by [seedId].
/// Prevents players from exploiting fixed `correctIndex == 0` answer positions
/// in Bench Mastery Trials and Boss Counter-Breaks while staying 100% testable.
List<int> dungeonShuffledChoiceIndices(String seedId, int count) {
  final indices = List<int>.generate(count, (i) => i);
  if (count <= 1) return indices;
  var hash = 2166136261;
  for (var i = 0; i < seedId.length; i++) {
    hash ^= seedId.codeUnitAt(i);
    hash = (hash * 16777619) & 0x7FFFFFFF;
  }
  final rng = math.Random(hash);
  for (var i = count - 1; i > 0; i--) {
    final j = rng.nextInt(i + 1);
    final tmp = indices[i];
    indices[i] = indices[j];
    indices[j] = tmp;
  }
  // Guarantee slot 0 isn't always index 0 when count >= 2 for uniform feel
  if (indices.first == 0 && (hash & 1) == 1) {
    final swap = 1 + (hash % (count - 1));
    indices[0] = indices[swap];
    indices[swap] = 0;
  }
  return indices;
}

// ═══════════════════════════════════════════════════════════════════════════
//  PURE BENCH CRAFTING, FORGE, CHARM NOTCH & MASTERY TRIAL LOGIC
// ═══════════════════════════════════════════════════════════════════════════

/// Outcome of a Bench Forge, Charm Equip, Skill Swap, or Mastery Trial action.
class DungeonBenchResult {
  final DungeonProgressSave progress;
  final bool success;
  final String message;
  final int xpAwarded;

  const DungeonBenchResult({
    required this.progress,
    required this.success,
    required this.message,
    this.xpAwarded = 0,
  });
}

/// Subject-aligned *Saligang Tala* Mastery Trial taken at Bahay-Pulungan Benches.
class DungeonMasteryTrialQuestion {
  final String id;
  final int actNumber;
  final String subjectTag;
  final String prompt;
  final List<String> choices;
  final int correctIndex;
  final String explanation;

  const DungeonMasteryTrialQuestion({
    required this.id,
    required this.actNumber,
    required this.subjectTag,
    required this.prompt,
    required this.choices,
    required this.correctIndex,
    required this.explanation,
  });
}

/// 14 SHS-aligned Constitutional, History, Culture & Philosophy Bench Trials (2 per Act).
const List<DungeonMasteryTrialQuestion> kDungeonMasteryTrials =
    <DungeonMasteryTrialQuestion>[
  DungeonMasteryTrialQuestion(
    id: 'trial_act1_a',
    actNumber: 1,
    subjectTag: 'PKLP • Pre-Colonial',
    prompt: 'What was the traditional socio-political unit of pre-colonial Philippines?',
    choices: <String>[
      'The Barangay led by a Datu and council of elders',
      'A centralized imperial province ruled from Europe',
      'A feudal shogunate divided by samurai clans',
    ],
    correctIndex: 0,
    explanation:
        'Pre-colonial communities organized into autonomous barangays governed through customary law.',
  ),
  DungeonMasteryTrialQuestion(
    id: 'trial_act1_b',
    actNumber: 1,
    subjectTag: 'UCSP • Civic Custom',
    prompt: 'What did the Sanduguan ritual symbolize between two barangays?',
    choices: <String>[
      'A solemn blood-compact pact of alliance and mutual trust',
      'An unconditional surrender of land ownership',
      'A taxation tribute paid to foreign ships',
    ],
    correctIndex: 0,
    explanation:
        'Sanduguan sealed peaceful diplomacy, brotherhood, and mutual defense.',
  ),
  DungeonMasteryTrialQuestion(
    id: 'trial_act2_a',
    actNumber: 2,
    subjectTag: 'PKLP • Propaganda',
    prompt: 'Which publication served as the voice of the Filipino Propaganda Movement?',
    choices: <String>[
      'La Solidaridad',
      'Gaceta de Madrid',
      'El Comercio Real',
    ],
    correctIndex: 0,
    explanation:
        'La Solidaridad campaigned for civil liberties, press freedom, and equal rights.',
  ),
  DungeonMasteryTrialQuestion(
    id: 'trial_act2_b',
    actNumber: 2,
    subjectTag: 'PHILO • Kartilya',
    prompt: 'According to Emilio Jacinto\'s Kartilya, what defines true human nobility?',
    choices: <String>[
      'Moral character, honor, and equal dignity of all persons',
      'Wealth and aristocratic lineage alone',
      'Unquestioning obedience to unjust commands',
    ],
    correctIndex: 0,
    explanation:
        'The Kartilya anchored Philippine civic ethics on universal human dignity and equality.',
  ),
  DungeonMasteryTrialQuestion(
    id: 'trial_act3_a',
    actNumber: 3,
    subjectTag: 'PPG • 1899 Charter',
    prompt: 'Where was the 1899 Malolos Constitution drafted and proclaimed?',
    choices: <String>[
      'Barasoain Church in Malolos, Bulacan',
      'Fort Santiago in Intramuros',
      'Malinta Tunnel in Corregidor',
    ],
    correctIndex: 0,
    explanation:
        'The Malolos Congress met at Barasoain Church to frame Asia\'s first democratic republic.',
  ),
  DungeonMasteryTrialQuestion(
    id: 'trial_act3_b',
    actNumber: 3,
    subjectTag: 'PPG • Separation of Powers',
    prompt: 'Why did the Malolos Charter separate Legislative, Executive, and Judicial branches?',
    choices: <String>[
      'To prevent concentration of absolute power in one office',
      'To abolish all courts and elections',
      'To hand lawmaking exclusively to military governors',
    ],
    correctIndex: 0,
    explanation:
        'Separation of powers protects citizens from arbitrary rule by balancing state authority.',
  ),
  DungeonMasteryTrialQuestion(
    id: 'trial_act4_a',
    actNumber: 4,
    subjectTag: 'PPG • 1935 Charter',
    prompt: 'What 10-year transitional government was established under the 1935 Constitution?',
    choices: <String>[
      'The Commonwealth of the Philippines',
      'The First Malolos Republic',
      'The Parliamentary Assembly of 1973',
    ],
    correctIndex: 0,
    explanation:
        'The Commonwealth prepared the archipelago for full constitutional independence.',
  ),
  DungeonMasteryTrialQuestion(
    id: 'trial_act4_b',
    actNumber: 4,
    subjectTag: 'UCSP • Suffrage',
    prompt: 'How did Filipino women win the constitutional right to vote in 1937?',
    choices: <String>[
      'Over 447,000 women voted "Yes" in a nationwide plebiscite',
      'By a foreign treaty with no Filipino vote',
      'Only appointed senators were allowed to vote',
    ],
    correctIndex: 0,
    explanation:
        'The 1937 plebiscite was a landmark victory for democratic inclusion and equal suffrage.',
  ),
  DungeonMasteryTrialQuestion(
    id: 'trial_act5_a',
    actNumber: 5,
    subjectTag: 'PPG • Legitimacy',
    prompt: 'Why is free popular ratification vital to a legitimate constitution?',
    choices: <String>[
      'Because constitutional authority must come from the free consent of the people',
      'Because laws should be written secretly during occupation',
      'Because citizens have no voice in fundamental law',
    ],
    correctIndex: 0,
    explanation:
        'Without free ratification, a charter imposed under occupation lacks popular sovereignty.',
  ),
  DungeonMasteryTrialQuestion(
    id: 'trial_act5_b',
    actNumber: 5,
    subjectTag: 'PPG • Art. II Sec. 3',
    prompt: 'What does "civilian supremacy over the military" mean in constitutional governance?',
    choices: <String>[
      'Elected civilian institutions hold supreme authority over armed forces at all times',
      'Military tribunals replace all civilian courts permanently',
      'Soldiers write statutes instead of Congress',
    ],
    correctIndex: 0,
    explanation:
        'Article II, Section 3 affirms civilian authority is, at all times, supreme over the military.',
  ),
  DungeonMasteryTrialQuestion(
    id: 'trial_act6_a',
    actNumber: 6,
    subjectTag: 'PPG • Bill of Rights',
    prompt: 'What is the primary purpose of the Writ of Habeas Corpus?',
    choices: <String>[
      'To require authorities to bring a detained person before a court to verify lawful arrest',
      'To permit indefinite detention without trial',
      'To censor independent newspapers',
    ],
    correctIndex: 0,
    explanation:
        'Habeas Corpus is a cornerstone constitutional safeguard against arbitrary detention.',
  ),
  DungeonMasteryTrialQuestion(
    id: 'trial_act6_b',
    actNumber: 6,
    subjectTag: 'UCSP • 1986 EDSA',
    prompt: 'How did the 1986 EDSA People Power Revolution reshape Philippine governance?',
    choices: <String>[
      'Millions peacefully united to restore democratic institutions and civil liberties',
      'It permanently suspended the Bill of Rights',
      'It dissolved all local barangays',
    ],
    correctIndex: 0,
    explanation:
        'Peaceful civic solidarity restored constitutional democracy and led to the 1987 Charter.',
  ),
  DungeonMasteryTrialQuestion(
    id: 'trial_act7_a',
    actNumber: 7,
    subjectTag: 'PPG • 1987 Art. II',
    prompt: 'Under Article II, Section 1 of the 1987 Constitution, where does sovereignty reside?',
    choices: <String>[
      'In the people, and all government authority emanates from them',
      'In a single lifelong executive decree',
      'Only in unelected councils',
    ],
    correctIndex: 0,
    explanation:
        'Popular sovereignty is the bedrock of the democratic and republican Philippine State.',
  ),
  DungeonMasteryTrialQuestion(
    id: 'trial_act7_b',
    actNumber: 7,
    subjectTag: 'PPG • Art. III Due Process',
    prompt: 'What does Article III, Section 1 guarantee to every person in the Philippines?',
    choices: <String>[
      'No deprivation of life, liberty, or property without due process, nor denial of equal protection',
      'Immunity from all community laws for wealthy citizens',
      'Government authority to search homes without warrants',
    ],
    correctIndex: 0,
    explanation:
        'Due process and equal protection shield every citizen under the 1987 Bill of Rights.',
  ),
];

/// Pure, deterministic Bench Crafting, Forge, Charm Loadout, and Trial logic.
class DungeonBenchLogic {
  DungeonBenchLogic._();

  static const int kResolveElixirShardCost = 25;
  static const int kMaxElixirs = 5;

  /// Returns the next forgeable [DungeonBladeTier], or `null` if already Masterwork.
  static DungeonBladeTier? nextBladeTier(DungeonBladeTier current) {
    final nextIdx = current.index + 1;
    if (nextIdx >= DungeonBladeTier.values.length) return null;
    return DungeonBladeTier.values[nextIdx];
  }

  /// Shard cost to forge the next permanent Charm Notch (`4 -> 5 -> 6 -> 7 -> 8`).
  static int nextNotchShardCost(DungeonProgressSave progress) {
    return 65 + (progress.maxCharmNotches - 4).clamp(0, 4) * 35;
  }

  /// Purchases (with Shards) or equips one of the 6 Filipino Historical Weapons!
  static DungeonBenchResult buyOrEquipWeapon(
    DungeonProgressSave progress,
    String weaponId,
  ) {
    final spec = weaponSpecById(weaponId);
    if (progress.unlockedWeaponIds.contains(spec.id)) {
      if (progress.equippedWeaponId == spec.id) {
        return DungeonBenchResult(
          progress: progress,
          success: true,
          message: '${spec.name} is already equipped!',
        );
      }
      return DungeonBenchResult(
        progress: progress.copyWith(equippedWeaponId: spec.id),
        success: true,
        message: 'Equipped ${spec.name} (${spec.shortLabel})!',
      );
    }
    if (progress.archipelagoShards < spec.shardCost) {
      return DungeonBenchResult(
        progress: progress,
        success: false,
        message: 'Need ${spec.shardCost} Shards to buy ${spec.name}.',
      );
    }
    final updated = progress.copyWith(
      archipelagoShards: progress.archipelagoShards - spec.shardCost,
      unlockedWeaponIds: <String>{...progress.unlockedWeaponIds, spec.id},
      equippedWeaponId: spec.id,
    );
    return DungeonBenchResult(
      progress: updated,
      success: true,
      message: 'Purchased & Equipped ${spec.name}!',
      xpAwarded: 35,
    );
  }

  /// Forges the next Blade Tier at a Bahay-Pulungan Bench Workbench!
  static DungeonBenchResult upgradeBladeTier(DungeonProgressSave progress) {
    final next = nextBladeTier(progress.bladeTier);
    if (next == null) {
      return DungeonBenchResult(
        progress: progress,
        success: false,
        message: 'Your blade is already forged to Sovereign Masterwork!',
      );
    }
    final cost = next.upgradeShardCost;
    if (progress.archipelagoShards < cost) {
      return DungeonBenchResult(
        progress: progress,
        success: false,
        message: 'Need $cost Shards to forge ${next.displayName}.',
      );
    }
    final updated = progress.copyWith(
      archipelagoShards: progress.archipelagoShards - cost,
      bladeTier: next,
    );
    return DungeonBenchResult(
      progress: updated,
      success: true,
      message: 'Forged ${next.displayName} (${next.baseDamage} Base DMG)!',
      xpAwarded: 40,
    );
  }

  static DungeonCharmSpec? _findCharmSpec(String charmId) {
    for (final spec in kDungeonCharmCatalog) {
      if (spec.id == charmId) return spec;
    }
    return null;
  }

  /// Crafts & unlocks a Charm from [kDungeonCharmCatalog] using Archipelago Shards.
  static DungeonBenchResult craftCharm(
    DungeonProgressSave progress,
    String charmId,
  ) {
    final spec = _findCharmSpec(charmId);
    if (spec == null) {
      return DungeonBenchResult(
        progress: progress,
        success: false,
        message: 'Unknown charm.',
      );
    }
    if (progress.unlockedCharmIds.contains(charmId)) {
      return DungeonBenchResult(
        progress: progress,
        success: false,
        message: '${spec.name} is already unlocked!',
      );
    }
    if (progress.archipelagoShards < spec.craftShardCost) {
      return DungeonBenchResult(
        progress: progress,
        success: false,
        message: 'Need ${spec.craftShardCost} Shards to craft ${spec.name}.',
      );
    }
    final updated = progress.copyWith(
      archipelagoShards: progress.archipelagoShards - spec.craftShardCost,
      unlockedCharmIds: <String>{...progress.unlockedCharmIds, charmId},
    );
    return DungeonBenchResult(
      progress: updated,
      success: true,
      message: 'Crafted ${spec.name} (${spec.notchCost} Notches)!',
      xpAwarded: 25,
    );
  }

  /// Equips or unequips an unlocked Charm respecting the student's Notch budget.
  static DungeonBenchResult toggleEquipCharm(
    DungeonProgressSave progress,
    String charmId,
  ) {
    final spec = _findCharmSpec(charmId);
    if (spec == null) {
      return DungeonBenchResult(
        progress: progress,
        success: false,
        message: 'Unknown charm.',
      );
    }
    if (!progress.unlockedCharmIds.contains(charmId)) {
      return DungeonBenchResult(
        progress: progress,
        success: false,
        message: 'Craft or discover ${spec.name} first!',
      );
    }
    if (progress.equippedCharmIds.contains(charmId)) {
      final nextList = progress.equippedCharmIds
          .where((id) => id != charmId)
          .toList(growable: false);
      return DungeonBenchResult(
        progress: progress.copyWith(equippedCharmIds: nextList),
        success: true,
        message: 'Unequipped ${spec.name}.',
      );
    }
    if (progress.usedCharmNotches + spec.notchCost > progress.maxCharmNotches) {
      return DungeonBenchResult(
        progress: progress,
        success: false,
        message:
            'Needs ${spec.notchCost} Notches (${progress.maxCharmNotches - progress.usedCharmNotches} free).',
      );
    }
    final nextList = <String>[...progress.equippedCharmIds, charmId];
    return DungeonBenchResult(
      progress: progress.copyWith(equippedCharmIds: nextList),
      success: true,
      message: 'Equipped ${spec.name}!',
    );
  }

  /// Brews +1 Resolve Elixir at the Campfire Bench (up to [kMaxElixirs]).
  static DungeonBenchResult craftResolveElixir(DungeonProgressSave progress) {
    if (progress.elixirCount >= kMaxElixirs) {
      return DungeonBenchResult(
        progress: progress,
        success: false,
        message: 'Elixir satchel full ($kMaxElixirs/$kMaxElixirs).',
      );
    }
    if (progress.archipelagoShards < kResolveElixirShardCost) {
      return DungeonBenchResult(
        progress: progress,
        success: false,
        message: 'Need $kResolveElixirShardCost Shards to brew an Elixir.',
      );
    }
    return DungeonBenchResult(
      progress: progress.copyWith(
        archipelagoShards: progress.archipelagoShards - kResolveElixirShardCost,
        elixirCount: progress.elixirCount + 1,
      ),
      success: true,
      message: 'Brewed +1 Resolve Elixir!',
    );
  }

  /// Forges +1 permanent Charm Notch slot (`maxCharmNotches` up to 8).
  static DungeonBenchResult expandCharmNotch(DungeonProgressSave progress) {
    if (progress.maxCharmNotches >= 8) {
      return DungeonBenchResult(
        progress: progress,
        success: false,
        message: 'Maximum Charm Notches (8/8) already forged!',
      );
    }
    final cost = nextNotchShardCost(progress);
    if (progress.archipelagoShards < cost) {
      return DungeonBenchResult(
        progress: progress,
        success: false,
        message: 'Need $cost Shards to forge an extra Charm Notch.',
      );
    }
    return DungeonBenchResult(
      progress: progress.copyWith(
        archipelagoShards: progress.archipelagoShards - cost,
        maxCharmNotches: progress.maxCharmNotches + 1,
      ),
      success: true,
      message: 'Forged Charm Notch ${progress.maxCharmNotches + 1}/8!',
      xpAwarded: 35,
    );
  }

  /// Selects an unlocked Constitutional Silk Skill for quick-cast in combat.
  static DungeonBenchResult selectActiveSkill(
    DungeonProgressSave progress,
    DungeonSilkSkillId skillId,
  ) {
    if (!progress.unlockedSkills.contains(skillId)) {
      final spec = silkSkillSpecFor(skillId);
      return DungeonBenchResult(
        progress: progress,
        success: false,
        message: 'Clear Act ${spec.unlockAct} to unlock ${spec.name}!',
      );
    }
    final spec = silkSkillSpecFor(skillId);
    return DungeonBenchResult(
      progress: progress.copyWith(activeSkill: skillId),
      success: true,
      message: 'Active Silk Skill: ${spec.name}',
    );
  }

  /// Applies rewards for completing a *Saligang Tala* Bench Mastery Trial!
  /// Anti-exploit: Each trial question ID grants Shards/XP/stat upgrades ONCE.
  /// Repeat answers run in Review Mode (0 Shards, 0 XP).
  static DungeonBenchResult applyMasteryTrialAnswer({
    required DungeonProgressSave progress,
    required DungeonMasteryTrialQuestion question,
    required int selectedIndex,
  }) {
    if (selectedIndex != question.correctIndex) {
      return DungeonBenchResult(
        progress: progress,
        success: false,
        message: 'Review: ${question.explanation}',
      );
    }

    if (progress.completedMasteryTrialIds.contains(question.id)) {
      return DungeonBenchResult(
        progress: progress,
        success: true,
        message: 'Already Mastered (Review Mode) — ${question.explanation}',
        xpAwarded: 0,
      );
    }

    // Grant first-time Shards + XP + alternate permanent Max Resolve Mask & Max Silk Spool upgrades!
    var nextResolve = progress.bonusMaxResolveMasks;
    var nextSilk = progress.bonusMaxSilk;
    var upgradeNote = '';
    if (nextResolve < 4 && nextResolve * 15 <= nextSilk) {
      nextResolve += 1;
      upgradeNote = ' • +1 Max Resolve Mask!';
    } else if (nextSilk < 60) {
      nextSilk = math.min(60, nextSilk + 15);
      upgradeNote = ' • +15 Max Civic Silk!';
    }

    final nextCompleted = <String>{
      ...progress.completedMasteryTrialIds,
      question.id,
    };

    return DungeonBenchResult(
      progress: progress.copyWith(
        archipelagoShards: progress.archipelagoShards + 35,
        bonusMaxResolveMasks: nextResolve,
        bonusMaxSilk: nextSilk,
        completedMasteryTrialIds: nextCompleted,
      ),
      success: true,
      message: 'Mastery Verified! +35 Shards & +50 XP$upgradeNote',
      xpAwarded: 50,
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  DIEGETIC SILKSONG × TERRARIA IN-GAME HUD & COUNTER-BREAK BANNER
// ═══════════════════════════════════════════════════════════════════════════

/// Crisp diegetic top HUD showing Smooth Sovereign Vital & Damage-Trail Gauge,
/// Civic Silk Spool, Shards, Elixirs, Live Story Mission Tracker, Active Boss Bar,
/// and quick Map / Controls Studio / Pause actions.
class DungeonDiegeticHud extends StatelessWidget {
  final DungeonPlayerPhysicsState player;
  final DungeonProgressSave progress;
  final DungeonChamberSpec chamber;
  final DungeonEnemyInstance? activeBoss;
  final String? missionStatusText;
  final double timedGateRemainingSec;
  final String? ambushBannerText;
  final VoidCallback onOpenMap;
  final VoidCallback? onOpenSettings;
  final VoidCallback onTogglePause;
  final VoidCallback? onUseElixir;

  const DungeonDiegeticHud({
    super.key,
    required this.player,
    required this.progress,
    required this.chamber,
    required this.onOpenMap,
    required this.onTogglePause,
    this.onOpenSettings,
    this.missionStatusText,
    this.timedGateRemainingSec = 0.0,
    this.ambushBannerText,
    this.activeBoss,
    this.onUseElixir,
  });

  @override
  Widget build(BuildContext context) {
    final activeSkillSpec = silkSkillSpecFor(progress.activeSkill);
    final weaponSpec = progress.equippedWeapon;
    final isLowHp = player.resolveHp <= 1;

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Top-Left: Sovereign 8-Ray Sun Medallion + Chamfered Obsidian-Brass Vital/Silk Crest
                Flexible(
                  child: _HudPanelBox(
                    accentColor: isLowHp
                        ? const Color(0xFFFF4D6D)
                        : const Color(0xFFD89C3E),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Gilded 8-Ray Philippine Sun Medallion + Hero Level badge
                        _SovereignSunCrestBadge(
                          heroLevel: progress.heroLevel,
                          isLowHp: isLowHp,
                          xpProgress: progress.xpToNextHeroLevel <= 0
                              ? 1.0
                              : (progress.heroXp / progress.xpToNextHeroLevel)
                                  .clamp(0.0, 1.0),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              DungeonSmoothVitalBar(
                                resolveHp: player.resolveHp,
                                maxResolveHp: player.maxResolveHp,
                                civicSilk: player.civicSilk,
                                maxCivicSilk: player.maxCivicSilk,
                              ),
                              const SizedBox(height: 5),
                              // Animated Shards + Weapon Badge + Active Skill + Elixir Flask
                              Wrap(
                                spacing: 5,
                                runSpacing: 3,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  DungeonAnimatedShardCounter(
                                    shards: progress.archipelagoShards,
                                  ),
                                  _HudMiniTag(
                                    label: weaponSpec.shortLabel,
                                    color: weaponSpec.accentColor,
                                    icon: Icons.bolt_rounded,
                                  ),
                                  _HudMiniTag(
                                    label: activeSkillSpec.name.toUpperCase(),
                                    color: activeSkillSpec.fxColor,
                                  ),
                                  if (progress.elixirCount > 0 &&
                                      onUseElixir != null)
                                    GestureDetector(
                                      onTap: onUseElixir,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            colors: <Color>[
                                              Color(0xCC1E5934),
                                              Color(0xCC2E8B57),
                                            ],
                                          ),
                                          border: Border.all(
                                            color: const Color(0xFF8CFF78),
                                            width: 1.1,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          boxShadow: const <BoxShadow>[
                                            BoxShadow(
                                              color: Color(0x5563C74D),
                                              blurRadius: 6,
                                            ),
                                          ],
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.local_drink_rounded,
                                              size: 10,
                                              color: Color(0xFFB8FFB0),
                                            ),
                                            const SizedBox(width: 3),
                                            Text(
                                              'ELIXIR x${progress.elixirCount}',
                                              style: const TextStyle(
                                                color: Color(0xFFD8FFD2),
                                                fontSize: 9,
                                                fontWeight: FontWeight.w900,
                                                letterSpacing: 0.3,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(width: 8),

                // Top-Right: Gilded Chamber Plaque + Mission Strip + Sculpted Medallion Controls
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _HudPanelBox(
                        accentColor: const Color(0xFFD89C3E),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                          vertical: 1,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0x33FEAE34),
                                          borderRadius:
                                              BorderRadius.circular(3),
                                          border: Border.all(
                                            color: const Color(0x88FEAE34),
                                            width: 0.8,
                                          ),
                                        ),
                                        child: Text(
                                          'ACT ${chamber.actNumber}',
                                          style: const TextStyle(
                                            color: Color(0xFFFEE761),
                                            fontSize: 8,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 5),
                                      Flexible(
                                        child: Text(
                                          chamber.title,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Color(0xFFF7E7C6),
                                            fontSize: 11,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 0.2,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    chamber.subtitle,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Color(0xFF9FB1CE),
                                      fontSize: 9,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            _HudIconButton(
                              icon: Icons.map_rounded,
                              tooltip: 'Cartographer Map (M)',
                              color: SpriteCastPalette.endesga32[10],
                              onTap: onOpenMap,
                            ),
                            if (onOpenSettings != null) ...[
                              const SizedBox(width: 5),
                              _HudIconButton(
                                icon: Icons.tune_rounded,
                                tooltip: 'Controls & Audio Studio',
                                color: SpriteCastPalette.endesga32[18],
                                onTap: onOpenSettings!,
                              ),
                            ],
                            const SizedBox(width: 5),
                            _HudIconButton(
                              icon: Icons.pause_rounded,
                              tooltip: 'Pause',
                              color: SpriteCastPalette.endesga32[20],
                              onTap: onTogglePause,
                            ),
                          ],
                        ),
                      ),
                      if (missionStatusText != null &&
                          missionStatusText!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3.5,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: <Color>[
                                Color(0xE6101526),
                                Color(0xD81A223A),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: missionStatusText!.startsWith('✓')
                                  ? const Color(0xFF63C74D)
                                  : const Color(0xAAD89C3E),
                              width: 1.1,
                            ),
                            boxShadow: const <BoxShadow>[
                              BoxShadow(
                                color: Color(0x66000000),
                                blurRadius: 6,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 3,
                                height: 11,
                                margin: const EdgeInsets.only(right: 6),
                                decoration: BoxDecoration(
                                  color: missionStatusText!.startsWith('✓')
                                      ? const Color(0xFF63C74D)
                                      : const Color(0xFFFEE761),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                              Flexible(
                                child: Text(
                                  missionStatusText!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: missionStatusText!.startsWith('✓')
                                        ? const Color(0xFF8CFF78)
                                        : const Color(0xFFFEE761),
                                    fontSize: 9.2,
                                    fontWeight: FontWeight.w800,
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
              ],
            ),

            // Timed Brass Bell Gate Countdown & Lock-In Ambush Wave Banner
            if (timedGateRemainingSec > 0.0 ||
                (ambushBannerText != null && ambushBannerText!.isNotEmpty)) ...[
              const SizedBox(height: 5),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                alignment: WrapAlignment.center,
                children: [
                  if (timedGateRemainingSec > 0.0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: <Color>[Color(0xEE2B1B08), Color(0xEE1A1006)],
                        ),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: timedGateRemainingSec < 3.0
                              ? const Color(0xFFE43B44)
                              : const Color(0xFFFEE761),
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        'TIMED GATE OPEN • ${timedGateRemainingSec.toStringAsFixed(1)}s',
                        style: TextStyle(
                          color: timedGateRemainingSec < 3.0
                              ? const Color(0xFFFF6B6B)
                              : const Color(0xFFFEE761),
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  if (ambushBannerText != null && ambushBannerText!.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: <Color>[Color(0xEE3D0B14), Color(0xEE1F070C)],
                        ),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: const Color(0xFFE43B44),
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        ambushBannerText!,
                        style: const TextStyle(
                          color: Color(0xFFFFD166),
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ),
                ],
              ),
            ],

            // Active Boss Smooth Winged Multi-Phase HP + Damage-Trail & Posture Bar
            if (activeBoss != null) ...[
              const SizedBox(height: 6),
              DungeonSmoothBossBar(boss: activeBoss!),
            ],
          ],
        ),
      ),
    );
  }
}

/// Gilded 8-Ray Philippine Sun Medallion displaying Hero Level (`LV X`) and XP ring.
class _SovereignSunCrestBadge extends StatelessWidget {
  final int heroLevel;
  final bool isLowHp;
  final double xpProgress;

  const _SovereignSunCrestBadge({
    required this.heroLevel,
    required this.isLowHp,
    required this.xpProgress,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 36,
      height: 36,
      child: CustomPaint(
        painter: _SovereignSunCrestPainter(
          isLowHp: isLowHp,
          xpProgress: xpProgress,
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'LV',
                style: TextStyle(
                  color: Color(0xFFD89C3E),
                  fontSize: 6.5,
                  fontWeight: FontWeight.w900,
                  height: 0.9,
                ),
              ),
              Text(
                '$heroLevel',
                style: TextStyle(
                  color: isLowHp
                      ? const Color(0xFFFF6B81)
                      : const Color(0xFFFEE761),
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  height: 1.0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SovereignSunCrestPainter extends CustomPainter {
  final bool isLowHp;
  final double xpProgress;

  const _SovereignSunCrestPainter({
    required this.isLowHp,
    required this.xpProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final r = size.width * 0.44;
    final rayColor =
        isLowHp ? const Color(0xFFE43B44) : const Color(0xFFFEAE34);

    // 8 ceremonial sun rays around the medallion
    final rayPaint = Paint()..color = rayColor.withValues(alpha: 0.85);
    for (var i = 0; i < 8; i++) {
      final a = (i * math.pi) / 4.0;
      final tip = Offset(
        center.dx + math.cos(a) * (r + 3.2),
        center.dy + math.sin(a) * (r + 3.2),
      );
      final left = Offset(
        center.dx + math.cos(a - 0.18) * (r - 1.0),
        center.dy + math.sin(a - 0.18) * (r - 1.0),
      );
      final right = Offset(
        center.dx + math.cos(a + 0.18) * (r - 1.0),
        center.dy + math.sin(a + 0.18) * (r - 1.0),
      );
      final ray = Path()
        ..moveTo(tip.dx, tip.dy)
        ..lineTo(left.dx, left.dy)
        ..lineTo(right.dx, right.dy)
        ..close();
      canvas.drawPath(ray, rayPaint);
    }

    // Obsidian inner disc
    canvas.drawCircle(center, r - 1.0, Paint()..color = const Color(0xFF101324));
    canvas.drawCircle(
      center,
      r - 1.0,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = rayColor,
    );

    // Cyan-gold Hero XP arc wrapping the medallion perimeter!
    if (xpProgress > 0.01) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: r - 3.0),
        -math.pi * 0.5,
        math.pi * 2.0 * xpProgress.clamp(0.0, 1.0),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFF2CE8F5),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SovereignSunCrestPainter oldDelegate) =>
      oldDelegate.isLowHp != isLowHp || oldDelegate.xpProgress != xpProgress;
}

/// Smooth `OutCubic` animated Archipelago Shard counter (`craft-game-floors` UI Floor).
class DungeonAnimatedShardCounter extends StatefulWidget {
  final int shards;

  const DungeonAnimatedShardCounter({super.key, required this.shards});

  @override
  State<DungeonAnimatedShardCounter> createState() =>
      _DungeonAnimatedShardCounterState();
}

class _DungeonAnimatedShardCounterState
    extends State<DungeonAnimatedShardCounter>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  int _from = 0;
  int _to = 0;

  @override
  void initState() {
    super.initState();
    _from = widget.shards;
    _to = widget.shards;
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    )..value = 1.0;
  }

  @override
  void didUpdateWidget(covariant DungeonAnimatedShardCounter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.shards != _to) {
      final t = Curves.easeOutCubic.transform(_ctrl.value);
      _from = (_from + (_to - _from) * t).round();
      _to = widget.shards;
      _ctrl.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final t = Curves.easeOutCubic.transform(_ctrl.value);
        final val = (_from + (_to - _from) * t).round();
        final pop = _ctrl.isAnimating ? (1.0 + math.sin(t * math.pi) * 0.10) : 1.0;
        return Transform.scale(
          scale: pop,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
            decoration: BoxDecoration(
              color: const Color(0x33FEAE34),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: const Color(0xAAFEAE34), width: 1.0),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.diamond_rounded,
                  size: 10,
                  color: Color(0xFFFEE761),
                ),
                const SizedBox(width: 3),
                Text(
                  'SHARDS $val',
                  style: const TextStyle(
                    color: Color(0xFFFEE761),
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _HudMiniTag extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;

  const _HudMiniTag({
    required this.label,
    required this.color,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        border: Border.all(color: color.withValues(alpha: 0.85), width: 1.0),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 9.5, color: color),
            const SizedBox(width: 2.5),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 8.8,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

/// Silky-smooth beveled Sovereign Vital & Civic Silk Gauge (`craft-game-floors` UI Floor).
///
/// Features:
/// - Smooth `OutCubic` HP & Silk bar interpolation (no abrupt square snapping!)
/// - Delayed glowing amber-white **Ghost Damage-Trail Bar** that catches up smoothly after hits
/// - Emerald-gold **Heal Surge Flash** when restoring Resolve via Silk Bind or Elixirs
/// - Segmented Charter Crest dividers (`maxResolveHp`) + crisp numeric `HP` & `SILK` readouts
class DungeonSmoothVitalBar extends StatefulWidget {
  final int resolveHp;
  final int maxResolveHp;
  final double civicSilk;
  final double maxCivicSilk;

  const DungeonSmoothVitalBar({
    super.key,
    required this.resolveHp,
    required this.maxResolveHp,
    required this.civicSilk,
    required this.maxCivicSilk,
  });

  @override
  State<DungeonSmoothVitalBar> createState() => DungeonSmoothVitalBarState();
}

class DungeonSmoothVitalBarState extends State<DungeonSmoothVitalBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  double _startHpRatio = 1.0;
  double _targetHpRatio = 1.0;
  double _startTrailRatio = 1.0;
  double _targetTrailRatio = 1.0;
  double _startSilkRatio = 0.5;
  double _targetSilkRatio = 0.5;
  double _healFlashPeak = 0.0;

  double get currentDisplayHpRatio {
    final t = Curves.easeOutCubic.transform((_controller.value / 0.42).clamp(0.0, 1.0));
    return _startHpRatio + (_targetHpRatio - _startHpRatio) * t;
  }

  double get currentGhostTrailRatio {
    // Hold ghost trail for the first 24% (~145ms), then smoothly drain over remaining 76% (~455ms)!
    final delayed = ((_controller.value - 0.24) / 0.76).clamp(0.0, 1.0);
    final t = Curves.easeOutQuart.transform(delayed);
    return _startTrailRatio + (_targetTrailRatio - _startTrailRatio) * t;
  }

  double get currentSilkRatio {
    final t = Curves.easeOutCubic.transform((_controller.value / 0.40).clamp(0.0, 1.0));
    return _startSilkRatio + (_targetSilkRatio - _startSilkRatio) * t;
  }

  double get currentHealFlash {
    return (_healFlashPeak * (1.0 - _controller.value)).clamp(0.0, 1.0);
  }

  double _computeHpRatio() => widget.maxResolveHp <= 0
      ? 0.0
      : (widget.resolveHp / widget.maxResolveHp).clamp(0.0, 1.0);

  double _computeSilkRatio() => widget.maxCivicSilk <= 0
      ? 0.0
      : (widget.civicSilk / widget.maxCivicSilk).clamp(0.0, 1.0);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..value = 1.0;
    final hpR = _computeHpRatio();
    final silkR = _computeSilkRatio();
    _startHpRatio = hpR;
    _targetHpRatio = hpR;
    _startTrailRatio = hpR;
    _targetTrailRatio = hpR;
    _startSilkRatio = silkR;
    _targetSilkRatio = silkR;
  }

  @override
  void didUpdateWidget(covariant DungeonSmoothVitalBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextHpR = _computeHpRatio();
    final nextSilkR = _computeSilkRatio();
    final hpChanged = (nextHpR - _targetHpRatio).abs() > 0.002 ||
        oldWidget.maxResolveHp != widget.maxResolveHp;
    final silkChanged = (nextSilkR - _targetSilkRatio).abs() > 0.005;

    if (!hpChanged && !silkChanged) return;

    final liveHp = currentDisplayHpRatio;
    final liveTrail = currentGhostTrailRatio;
    final liveSilk = currentSilkRatio;

    _startHpRatio = liveHp;
    _targetHpRatio = nextHpR;
    _startSilkRatio = liveSilk;
    _targetSilkRatio = nextSilkR;

    if (nextHpR < liveHp) {
      // Damage taken: hold Ghost Damage-Trail at the higher mark and smoothly drain!
      _startTrailRatio = math.max(liveTrail, liveHp);
      _targetTrailRatio = nextHpR;
      _healFlashPeak = 0.0;
    } else if (nextHpR > liveHp) {
      // Healed: snap trail up with primary bar & pulse emerald-gold heal sheen!
      _startTrailRatio = nextHpR;
      _targetTrailRatio = nextHpR;
      _healFlashPeak = 0.85;
    } else {
      _startTrailRatio = liveTrail;
      _targetTrailRatio = nextHpR;
    }

    _controller.forward(from: 0.0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final isLowHp = widget.resolveHp > 0 && widget.resolveHp <= 2;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Row 1: Sovereign Crest Diamond + Beveled Smooth HP & Ghost Trail Bar + Numeric HP
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CustomPaint(
                  size: const Size(148, 15),
                  painter: _SmoothVitalGaugePainter(
                    hpRatio: currentDisplayHpRatio,
                    ghostTrailRatio: currentGhostTrailRatio,
                    healFlashAlpha: currentHealFlash,
                    segments: widget.maxResolveHp.clamp(1, 12),
                    isLowHp: isLowHp,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '${widget.resolveHp}/${widget.maxResolveHp}',
                  style: TextStyle(
                    color: isLowHp
                        ? const Color(0xFFFF6B7A)
                        : const Color(0xFFEAD4AA),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            // Row 2: Smooth Liquid Cyan Civic Silk Bar + Silk Counter
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CustomPaint(
                  size: const Size(124, 9),
                  painter: _SmoothSilkGaugePainter(
                    silkRatio: currentSilkRatio,
                    readyToCast: widget.civicSilk >= 24.0,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '${widget.civicSilk.round()}',
                  style: const TextStyle(
                    color: Color(0xFF2CE8F5),
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _SmoothVitalGaugePainter extends CustomPainter {
  final double hpRatio;
  final double ghostTrailRatio;
  final double healFlashAlpha;
  final int segments;
  final bool isLowHp;

  const _SmoothVitalGaugePainter({
    required this.hpRatio,
    required this.ghostTrailRatio,
    required this.healFlashAlpha,
    required this.segments,
    required this.isLowHp,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final p = SpriteCastPalette.endesga32;
    const emblemW = 12.0;
    final barLeft = emblemW + 2.0;
    final barW = math.max(20.0, size.width - barLeft - 2.0);
    final barRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(barLeft, 1.5, barW, size.height - 3.0),
      const Radius.circular(3.5),
    );

    // 1. Golden Sovereign Sun-Diamond Crest on left cap
    final cy = size.height * 0.5;
    final crest = Path()
      ..moveTo(6.0, cy - 6.0)
      ..lineTo(12.0, cy)
      ..lineTo(6.0, cy + 6.0)
      ..lineTo(0.0, cy)
      ..close();
    canvas.drawPath(crest, Paint()..color = isLowHp ? p[8] : p[10]);
    canvas.drawCircle(
      Offset(6.0, cy),
      2.3,
      Paint()..color = isLowHp ? p[19] : p[11],
    );

    // 2. Recessed Obsidian Well
    canvas.drawRRect(barRect, Paint()..color = const Color(0xFF0E101D));

    canvas.save();
    canvas.clipRRect(barRect.deflate(1.0));
    final innerLeft = barLeft + 1.0;
    final innerTop = 2.5;
    final innerW = barW - 2.0;
    final innerH = size.height - 5.0;

    // 3. Delayed Ghost Damage-Trail Bar (Warm Amber -> Hot Ivory!)
    if (ghostTrailRatio > hpRatio + 0.003) {
      final trailRect = Rect.fromLTWH(
        innerLeft,
        innerTop,
        innerW * ghostTrailRatio.clamp(0.0, 1.0),
        innerH,
      );
      canvas.drawRect(
        trailRect,
        Paint()
          ..shader = const LinearGradient(
            colors: <Color>[Color(0xFFFEAE34), Color(0xFFFFF3C4)],
          ).createShader(trailRect),
      );
    }

    // 4. Smooth Primary Vital Gradient Fill + Glossy Specular Top Strip
    if (hpRatio > 0.001) {
      final fillW = innerW * hpRatio.clamp(0.0, 1.0);
      final fillRect = Rect.fromLTWH(innerLeft, innerTop, fillW, innerH);
      canvas.drawRect(
        fillRect,
        Paint()
          ..shader = LinearGradient(
            colors: isLowHp
                ? const <Color>[Color(0xFF9E1B32), Color(0xFFFF3B5C)]
                : const <Color>[Color(0xFFB42038), Color(0xFFE83B48), Color(0xFFFF7A59)],
          ).createShader(fillRect),
      );
      // Top glossy bevel highlight
      canvas.drawRect(
        Rect.fromLTWH(innerLeft, innerTop, fillW, innerH * 0.34),
        Paint()..color = Colors.white.withValues(alpha: 0.24),
      );
    }

    // 5. Emerald-Gold Heal Surge Overlay
    if (healFlashAlpha > 0.01) {
      canvas.drawRect(
        Rect.fromLTWH(innerLeft, innerTop, innerW * hpRatio.clamp(0.0, 1.0), innerH),
        Paint()
          ..color = const Color(0xFF63C74D)
              .withValues(alpha: (healFlashAlpha * 0.65).clamp(0.0, 0.65)),
      );
    }

    // 6. Subtle Resolve Mask Segment Notches (`segments`)
    if (segments > 1) {
      final notchPaint = Paint()
        ..color = const Color(0x880B0D18)
        ..strokeWidth = 1.0;
      for (var i = 1; i < segments; i++) {
        final nx = innerLeft + (innerW * i / segments);
        canvas.drawLine(
          Offset(nx, innerTop),
          Offset(nx, innerTop + innerH),
          notchPaint,
        );
      }
    }
    canvas.restore();

    // 7. Beveled Metallic Gold/Crimson Outer Border
    canvas.drawRRect(
      barRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = isLowHp ? const Color(0xFFFF4D6D) : const Color(0xFFD89C3E),
    );
  }

  @override
  bool shouldRepaint(covariant _SmoothVitalGaugePainter oldDelegate) {
    return oldDelegate.hpRatio != hpRatio ||
        oldDelegate.ghostTrailRatio != ghostTrailRatio ||
        oldDelegate.healFlashAlpha != healFlashAlpha ||
        oldDelegate.segments != segments ||
        oldDelegate.isLowHp != isLowHp;
  }
}

class _SmoothSilkGaugePainter extends CustomPainter {
  final double silkRatio;
  final bool readyToCast;

  const _SmoothSilkGaugePainter({
    required this.silkRatio,
    required this.readyToCast,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const barLeft = 14.0;
    final barW = math.max(16.0, size.width - barLeft - 2.0);
    final cy = size.height * 0.5;

    // Small cyan silk spool icon on left
    canvas.drawCircle(
      Offset(6.0, cy),
      3.5,
      Paint()
        ..color = readyToCast
            ? const Color(0xFF2CE8F5)
            : const Color(0xFF3A5478),
    );
    canvas.drawCircle(
      Offset(6.0, cy),
      1.4,
      Paint()..color = Colors.white,
    );

    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(barLeft, 1.0, barW, size.height - 2.0),
      const Radius.circular(3.0),
    );
    canvas.drawRRect(rrect, Paint()..color = const Color(0xFF0C1020));

    if (silkRatio > 0.002) {
      canvas.save();
      canvas.clipRRect(rrect.deflate(0.8));
      final fillW = (barW - 1.6) * silkRatio.clamp(0.0, 1.0);
      final fillRect = Rect.fromLTWH(barLeft + 0.8, 1.8, fillW, size.height - 3.6);
      canvas.drawRect(
        fillRect,
        Paint()
          ..shader = LinearGradient(
            colors: readyToCast
                ? const <Color>[Color(0xFF0088CC), Color(0xFF2CE8F5), Color(0xFFB8FBFF)]
                : const <Color>[Color(0xFF1E446B), Color(0xFF3B7BA8)],
          ).createShader(fillRect),
      );
      canvas.restore();
    }

    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = readyToCast
            ? const Color(0xFF2CE8F5)
            : const Color(0xFF3A527A),
    );
  }

  @override
  bool shouldRepaint(covariant _SmoothSilkGaugePainter oldDelegate) {
    return oldDelegate.silkRatio != silkRatio ||
        oldDelegate.readyToCast != readyToCast;
  }
}

/// Smooth Multi-Phase Boss Health, Ghost Damage-Trail & Golden Posture Bar!
class DungeonSmoothBossBar extends StatefulWidget {
  final DungeonEnemyInstance boss;

  const DungeonSmoothBossBar({super.key, required this.boss});

  @override
  State<DungeonSmoothBossBar> createState() => _DungeonSmoothBossBarState();
}

class _DungeonSmoothBossBarState extends State<DungeonSmoothBossBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  double _startHp = 1.0;
  double _targetHp = 1.0;
  double _startTrail = 1.0;
  double _targetTrail = 1.0;
  String _trackedBossId = '';

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 560),
    )..value = 1.0;
    _syncInitial();
  }

  void _syncInitial() {
    _trackedBossId = widget.boss.id;
    _startHp = widget.boss.hpRatio;
    _targetHp = widget.boss.hpRatio;
    _startTrail = widget.boss.hpRatio;
    _targetTrail = widget.boss.hpRatio;
  }

  @override
  void didUpdateWidget(covariant DungeonSmoothBossBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.boss.id != _trackedBossId) {
      _syncInitial();
      return;
    }
    final nextHp = widget.boss.hpRatio;
    if ((nextHp - _targetHp).abs() > 0.002) {
      final tHp = Curves.easeOutCubic.transform((_controller.value / 0.42).clamp(0.0, 1.0));
      final curHp = _startHp + (_targetHp - _startHp) * tHp;
      final tTrail = Curves.easeOutQuart.transform(((_controller.value - 0.22) / 0.78).clamp(0.0, 1.0));
      final curTrail = _startTrail + (_targetTrail - _startTrail) * tTrail;
      _startHp = curHp;
      _targetHp = nextHp;
      _startTrail = math.max(curTrail, curHp);
      _targetTrail = nextHp;
      _controller.forward(from: 0.0);
    } else if (_controller.isCompleted) {
      _startHp = nextHp;
      _targetHp = nextHp;
      _startTrail = nextHp;
      _targetTrail = nextHp;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final boss = widget.boss;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final tHp = Curves.easeOutCubic
            .transform((_controller.value / 0.42).clamp(0.0, 1.0));
        final dispHp = (_controller.isAnimating)
            ? (_startHp + (_targetHp - _startHp) * tHp)
            : boss.hpRatio;
        final tTrail = Curves.easeOutQuart
            .transform(((_controller.value - 0.22) / 0.78).clamp(0.0, 1.0));
        final dispTrail = (_controller.isAnimating)
            ? (_startTrail + (_targetTrail - _startTrail) * tTrail)
            : boss.hpRatio;
        final posture = boss.isStaggered ? 1.0 : boss.staggerRatio.clamp(0.0, 1.0);

        final totalPhases = boss.archetype.hasThreePhases ? 3 : 2;
        return Container(
          constraints: const BoxConstraints(maxWidth: 400),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[Color(0xF01C1224), Color(0xF20D0A14)],
            ),
            border: Border.all(
              color: boss.isStaggered
                  ? const Color(0xFFFEE761)
                  : const Color(0xFFD89C3E),
              width: boss.isStaggered ? 2.0 : 1.6,
            ),
            borderRadius: BorderRadius.circular(8),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: (boss.isStaggered
                        ? const Color(0xFFFEE761)
                        : const Color(0xFFE43B44))
                    .withValues(alpha: 0.32),
                blurRadius: 12,
                spreadRadius: 0.5,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.shield_rounded,
                    size: 13,
                    color: Color(0xFFFEAE34),
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      '${boss.archetype.displayName.toUpperCase()} — PHASE ${boss.phase}',
                      style: const TextStyle(
                        color: Color(0xFFFEE761),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.7,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  // Phase diamond pips (`◆ ◆ ◆`)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List<Widget>.generate(totalPhases, (i) {
                      final active = (i + 1) <= boss.phase;
                      return Container(
                        width: 6,
                        height: 6,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        transform: Matrix4.rotationZ(math.pi * 0.25),
                        decoration: BoxDecoration(
                          color: active
                              ? const Color(0xFFE43B44)
                              : const Color(0xFF2B2438),
                          border: Border.all(
                            color: const Color(0xFFFEE761),
                            width: 0.9,
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${boss.hp}/${boss.maxHp}',
                    style: const TextStyle(
                      color: Color(0xFFEAD4AA),
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              CustomPaint(
                size: const Size(double.infinity, 10),
                painter: _SmoothBossGaugePainter(
                  hpRatio: dispHp,
                  ghostTrailRatio: dispTrail,
                  phase: boss.phase,
                  hasThreePhases: boss.archetype.hasThreePhases,
                ),
              ),
              const SizedBox(height: 3),
              CustomPaint(
                size: const Size(double.infinity, 4.5),
                painter: _SmoothPostureGaugePainter(
                  postureRatio: posture,
                  isStaggered: boss.isStaggered,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SmoothBossGaugePainter extends CustomPainter {
  final double hpRatio;
  final double ghostTrailRatio;
  final int phase;
  final bool hasThreePhases;

  const _SmoothBossGaugePainter({
    required this.hpRatio,
    required this.ghostTrailRatio,
    required this.phase,
    required this.hasThreePhases,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(3.0),
    );
    canvas.drawRRect(rrect, Paint()..color = const Color(0xFF140D18));

    canvas.save();
    canvas.clipRRect(rrect.deflate(0.8));
    final w = size.width - 1.6;
    final h = size.height - 1.6;

    if (ghostTrailRatio > hpRatio + 0.002) {
      canvas.drawRect(
        Rect.fromLTWH(0.8, 0.8, w * ghostTrailRatio.clamp(0.0, 1.0), h),
        Paint()..color = const Color(0xFFFFE599),
      );
    }
    if (hpRatio > 0.001) {
      final fillRect = Rect.fromLTWH(0.8, 0.8, w * hpRatio.clamp(0.0, 1.0), h);
      canvas.drawRect(
        fillRect,
        Paint()
          ..shader = LinearGradient(
            colors: phase >= 3
                ? const <Color>[Color(0xFF8F113B), Color(0xFFFF0044), Color(0xFFFEAE34)]
                : const <Color>[Color(0xFF8C1D2C), Color(0xFFE43B44), Color(0xFFFF7A59)],
          ).createShader(fillRect),
      );
      canvas.drawRect(
        Rect.fromLTWH(0.8, 0.8, fillRect.width, h * 0.32),
        Paint()..color = Colors.white.withValues(alpha: 0.22),
      );
    }

    // Phase threshold notch markers (62% & 32%)
    final markerPaint = Paint()
      ..color = const Color(0xAA000000)
      ..strokeWidth = 1.2;
    canvas.drawLine(Offset(0.8 + w * 0.62, 0.8), Offset(0.8 + w * 0.62, 0.8 + h), markerPaint);
    if (hasThreePhases) {
      canvas.drawLine(Offset(0.8 + w * 0.32, 0.8), Offset(0.8 + w * 0.32, 0.8 + h), markerPaint);
    }
    canvas.restore();

    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = const Color(0xFFD49B38),
    );
  }

  @override
  bool shouldRepaint(covariant _SmoothBossGaugePainter oldDelegate) {
    return oldDelegate.hpRatio != hpRatio ||
        oldDelegate.ghostTrailRatio != ghostTrailRatio ||
        oldDelegate.phase != phase;
  }
}

class _SmoothPostureGaugePainter extends CustomPainter {
  final double postureRatio;
  final bool isStaggered;

  const _SmoothPostureGaugePainter({
    required this.postureRatio,
    required this.isStaggered,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(2.0),
    );
    canvas.drawRRect(rrect, Paint()..color = const Color(0xFF1A1E33));
    if (postureRatio > 0.002) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, size.width * postureRatio.clamp(0.0, 1.0), size.height),
          const Radius.circular(2.0),
        ),
        Paint()
          ..color = isStaggered
              ? const Color(0xFFFEE761)
              : const Color(0xFFFEAE34),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SmoothPostureGaugePainter oldDelegate) {
    return oldDelegate.postureRatio != postureRatio ||
        oldDelegate.isStaggered != isStaggered;
  }
}

/// Dramatic 1-Tap Constitutional Counter-Break Overlay displayed during a Boss Stagger!
class DungeonCounterBreakOverlay extends StatelessWidget {
  final DungeonCounterBreakPrompt prompt;
  final ValueChanged<int> onChooseOption;

  const DungeonCounterBreakOverlay({
    super.key,
    required this.prompt,
    required this.onChooseOption,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 440),
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SpriteCastPalette.ink.withValues(alpha: 0.94),
        border: Border.all(
          color: SpriteCastPalette.endesga32[11],
          width: 2.2,
        ),
        borderRadius: BorderRadius.circular(8),
        boxShadow: const [
          BoxShadow(
            color: Color(0x88FEAE34),
            blurRadius: 14,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            prompt.promptTitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFFFEE761),
              fontSize: 12,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.7,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            prompt.question,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFFFFFFFF),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: () {
              final order = dungeonShuffledChoiceIndices(
                prompt.bossId,
                prompt.options.length,
              );
              return List<Widget>.generate(order.length, (displayIdx) {
                final origIdx = order[displayIdx];
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(left: displayIdx == 0 ? 0 : 6),
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: SpriteCastPalette.endesga32[16],
                        foregroundColor: SpriteCastPalette.endesga32[19],
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                          side: const BorderSide(
                            color: Color(0xFF2CE8F5),
                            width: 1.4,
                          ),
                        ),
                      ),
                      onPressed: () => onChooseOption(origIdx),
                      child: Text(
                        prompt.options[origIdx],
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                );
              });
            }(),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  BAHAY-PULUNGAN SANCTUARY BENCH MODAL (CHARMS, FORGE, TRIALS & WORLD MAP)
// ═══════════════════════════════════════════════════════════════════════════

/// Full-featured 4-tab Bahay-Pulungan Campfire Bench Sanctuary overlay.
class DungeonBenchSanctuaryModal extends StatefulWidget {
  final DungeonProgressSave initialProgress;
  final String currentChamberId;
  final int currentActNumber;
  final ValueChanged<DungeonProgressSave> onProgressChanged;
  final ValueChanged<int>? onAwardPortalXp;
  final ValueChanged<String>? onFastTravelToBench;
  final VoidCallback onClose;
  final int initialTabIndex;

  const DungeonBenchSanctuaryModal({
    super.key,
    required this.initialProgress,
    required this.currentChamberId,
    required this.currentActNumber,
    required this.onProgressChanged,
    required this.onClose,
    this.onAwardPortalXp,
    this.onFastTravelToBench,
    this.initialTabIndex = 0,
  });

  @override
  State<DungeonBenchSanctuaryModal> createState() =>
      _DungeonBenchSanctuaryModalState();
}

class _DungeonBenchSanctuaryModalState extends State<DungeonBenchSanctuaryModal> {
  late DungeonProgressSave _progress;
  late int _tabIndex;
  String _statusBanner = 'Resting at Bahay-Pulungan Sanctuary • Full Resolve Restored!';
  int _trialIndex = 0;

  @override
  void initState() {
    super.initState();
    _progress = widget.initialProgress;
    _tabIndex = widget.initialTabIndex.clamp(0, 4);
    // Start trials on the current Act's first question
    final matchIdx = kDungeonMasteryTrials.indexWhere(
      (q) => q.actNumber == widget.currentActNumber,
    );
    if (matchIdx >= 0) _trialIndex = matchIdx;
  }

  void _applyResult(DungeonBenchResult res) {
    setState(() {
      _progress = res.progress;
      _statusBanner = res.message;
    });
    widget.onProgressChanged(res.progress);
    if (res.xpAwarded > 0) {
      widget.onAwardPortalXp?.call(res.xpAwarded);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: SpriteCastPalette.ink.withValues(alpha: 0.90),
      child: SafeArea(
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 720, maxHeight: 540),
            margin: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF1F2238),
              border: Border.all(
                color: SpriteCastPalette.endesga32[10],
                width: 2.2,
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              children: [
                // Header Bar
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: const BoxDecoration(
                    color: SpriteCastPalette.ink,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.local_fire_department_rounded,
                        color: Color(0xFFFEAE34),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'BAHAY-PULUNGAN SANCTUARY BENCH',
                          style: TextStyle(
                            color: Color(0xFFFEE761),
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF262B44),
                          border: Border.all(color: const Color(0xFFFEAE34)),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'SHARDS: ${_progress.archipelagoShards}',
                          style: const TextStyle(
                            color: Color(0xFFFEE761),
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        onPressed: widget.onClose,
                        icon: const Icon(
                          Icons.close_rounded,
                          color: Color(0xFFEAD4AA),
                        ),
                        tooltip: 'Resume Adventure',
                      ),
                    ],
                  ),
                ),

                // 4-Tab Bar
                Row(
                  children: [
                    _BenchTabButton(
                      label: 'CHARMS & SKILLS',
                      icon: Icons.auto_awesome_rounded,
                      selected: _tabIndex == 0,
                      onTap: () => setState(() => _tabIndex = 0),
                    ),
                    _BenchTabButton(
                      label: 'FORGE',
                      icon: Icons.hardware_rounded,
                      selected: _tabIndex == 1,
                      onTap: () => setState(() => _tabIndex = 1),
                    ),
                    _BenchTabButton(
                      label: 'SALIGANG TALA',
                      icon: Icons.menu_book_rounded,
                      selected: _tabIndex == 2,
                      onTap: () => setState(() => _tabIndex = 2),
                    ),
                    _BenchTabButton(
                      label: 'WORLD MAP',
                      icon: Icons.map_rounded,
                      selected: _tabIndex == 3,
                      onTap: () => setState(() => _tabIndex = 3),
                    ),
                    _BenchTabButton(
                      label: 'STORY',
                      icon: Icons.auto_stories_rounded,
                      selected: _tabIndex == 4,
                      onTap: () => setState(() => _tabIndex = 4),
                    ),
                  ],
                ),

                // Live Feedback Banner
                Container(
                  width: double.infinity,
                  color: const Color(0xFF262B44),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: Text(
                    _statusBanner,
                    style: const TextStyle(
                      color: Color(0xFF2CE8F5),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),

                // Active Tab Body
                Expanded(
                  child: IndexedStack(
                    index: _tabIndex,
                    children: [
                      _buildCharmsAndSkillsTab(),
                      _buildForgeTab(),
                      _buildMasteryTrialsTab(),
                      DungeonCartographerMapView(
                        progress: _progress,
                        currentChamberId: widget.currentChamberId,
                        onFastTravelToBench: widget.onFastTravelToBench,
                      ),
                      DungeonStoryJournalView(
                        progress: _progress,
                        currentActNumber: widget.currentActNumber,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCharmsAndSkillsTab() {
    final xpTarget = _progress.xpToNextHeroLevel;
    final xpRatio =
        xpTarget <= 0 ? 1.0 : (_progress.heroXp / xpTarget).clamp(0.0, 1.0);

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        // Compact Hero Level & XP Header Bar (keeps Charms immediately visible at top!)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: <Color>[Color(0xFF14192E), Color(0xFF1E2642)],
            ),
            border: Border.all(color: const Color(0xFF2CE8F5), width: 1.2),
            borderRadius: BorderRadius.circular(7),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.workspace_premium_rounded,
                    color: Color(0xFFFEE761),
                    size: 14,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'HERO LEVEL ${_progress.heroLevel}',
                    style: const TextStyle(
                      color: Color(0xFFFEE761),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'XP ${_progress.heroXp}/$xpTarget',
                    style: const TextStyle(
                      color: Color(0xFF2CE8F5),
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: xpRatio,
                  minHeight: 4,
                  backgroundColor: const Color(0xFF0C1020),
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(Color(0xFF2CE8F5)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Charm Notch Meter
        Row(
          children: [
            Text(
              'CHARM NOTCHES (${_progress.usedCharmNotches}/${_progress.maxCharmNotches})',
              style: const TextStyle(
                color: Color(0xFFEAD4AA),
                fontSize: 11,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(width: 10),
            Wrap(
              spacing: 4,
              children: List<Widget>.generate(_progress.maxCharmNotches, (i) {
                final used = i < _progress.usedCharmNotches;
                return Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: used
                        ? SpriteCastPalette.endesga32[10]
                        : SpriteCastPalette.ink,
                    border: Border.all(
                      color: SpriteCastPalette.endesga32[11],
                      width: 1.4,
                    ),
                  ),
                );
              }),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // 10 Charms Grid
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: kDungeonCharmCatalog.map((charm) {
            final unlocked = _progress.unlockedCharmIds.contains(charm.id);
            final equipped = _progress.equippedCharmIds.contains(charm.id);
            return SizedBox(
              width: 215,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: equipped
                      ? charm.badgeColor.withValues(alpha: 0.20)
                      : SpriteCastPalette.ink.withValues(alpha: 0.72),
                  border: Border.all(
                    color: equipped
                        ? charm.badgeColor
                        : (unlocked
                            ? SpriteCastPalette.endesga32[22]
                            : SpriteCastPalette.endesga32[23]),
                    width: equipped ? 1.8 : 1.0,
                  ),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: charm.badgeColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            charm.name,
                            style: const TextStyle(
                              color: Color(0xFFFFFFFF),
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          '${charm.notchCost}N',
                          style: const TextStyle(
                            color: Color(0xFFFEE761),
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      charm.description,
                      style: const TextStyle(
                        color: Color(0xFFC0CBDC),
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: equipped
                              ? SpriteCastPalette.endesga32[7]
                              : (unlocked
                                  ? SpriteCastPalette.endesga32[13]
                                  : SpriteCastPalette.endesga32[16]),
                          foregroundColor: SpriteCastPalette.endesga32[19],
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          minimumSize: const Size(0, 28),
                        ),
                        onPressed: () {
                          if (unlocked) {
                            _applyResult(
                              DungeonBenchLogic.toggleEquipCharm(
                                _progress,
                                charm.id,
                              ),
                            );
                          } else {
                            _applyResult(
                              DungeonBenchLogic.craftCharm(_progress, charm.id),
                            );
                          }
                        },
                        child: Text(
                          equipped
                              ? 'UNEQUIP'
                              : (unlocked
                                  ? 'EQUIP'
                                  : 'CRAFT (${charm.craftShardCost} SHARDS)'),
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),

        const SizedBox(height: 14),
        const Text(
          'PROGRESSIVE CHARACTER SKILLS (UNLOCKED BY HERO LEVEL)',
          style: TextStyle(
            color: Color(0xFFFEE761),
            fontSize: 11,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: kDungeonCharacterSkills.map((sk) {
            final unlocked = _progress.hasCharacterSkill(sk.id);
            return SizedBox(
              width: 162,
              child: Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: unlocked
                      ? sk.badgeColor.withValues(alpha: 0.16)
                      : const Color(0xFF0E1220),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: unlocked ? sk.badgeColor : const Color(0xFF3A4466),
                    width: unlocked ? 1.4 : 1.0,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: unlocked
                                ? sk.badgeColor
                                : const Color(0xFF262B44),
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: Text(
                            unlocked ? 'UNLOCKED' : 'LV ${sk.unlockLevel}',
                            style: TextStyle(
                              color: unlocked
                                  ? const Color(0xFF101322)
                                  : const Color(0xFF8B9BB4),
                              fontSize: 8,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            sk.name,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: unlocked
                                  ? Colors.white
                                  : const Color(0xFF8B9BB4),
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      sk.description,
                      style: const TextStyle(
                        color: Color(0xFFC0CBDC),
                        fontSize: 9,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      sk.controlsHint,
                      style: TextStyle(
                        color: sk.badgeColor,
                        fontSize: 8.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),

        const SizedBox(height: 14),
        const Text(
          'ACTIVE CONSTITUTIONAL SILK SKILL',
          style: TextStyle(
            color: Color(0xFFEAD4AA),
            fontSize: 11,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: kDungeonSilkSkills.map((skill) {
            final unlocked = _progress.unlockedSkills.contains(skill.id);
            final selected = _progress.activeSkill == skill.id;
            return ChoiceChip(
              selected: selected,
              selectedColor: skill.fxColor.withValues(alpha: 0.32),
              backgroundColor: SpriteCastPalette.ink,
              side: BorderSide(
                color: selected
                    ? skill.fxColor
                    : (unlocked
                        ? SpriteCastPalette.endesga32[22]
                        : SpriteCastPalette.endesga32[24]),
              ),
              label: Text(
                unlocked
                    ? '${skill.name} (${skill.silkCost} Silk)'
                    : '${skill.name} (Act ${skill.unlockAct})',
                style: TextStyle(
                  color: unlocked ? Colors.white : const Color(0xFF5A6988),
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
              onSelected: (_) => _applyResult(
                DungeonBenchLogic.selectActiveSkill(_progress, skill.id),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildForgeTab() {
    final nextBlade = DungeonBenchLogic.nextBladeTier(_progress.bladeTier);
    final notchCost = DungeonBenchLogic.nextNotchShardCost(_progress);

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        // 1. Blade Tier Forge Card (immediately visible at top of Forge tab!)
        _ForgeCard(
          title: 'TERRARIA BLADE FORGE',
          subtitle:
              'Current: ${_progress.bladeTier.displayName} (${_progress.bladeTier.baseDamage} DMG • +${_progress.bladeTier.reachBonusPx.round()}px Reach)',
          accentColor: _progress.bladeTier.slashArcColor,
          actionLabel: nextBlade == null
              ? 'MASTERWORK MAXED'
              : 'FORGE ${nextBlade.displayName.toUpperCase()} (${nextBlade.upgradeShardCost} SHARDS)',
          enabled: nextBlade != null &&
              _progress.archipelagoShards >= nextBlade.upgradeShardCost,
          onPressed: () =>
              _applyResult(DungeonBenchLogic.upgradeBladeTier(_progress)),
        ),
        const SizedBox(height: 12),

        // 2. Filipino Historical Weapon Armory (Buy with Shards & Swap Anytime!)
        const Text(
          'FILIPINO HISTORICAL WEAPON ARMORY',
          style: TextStyle(
            color: Color(0xFFFEE761),
            fontSize: 11,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.7,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: kDungeonWeaponCatalog.map((w) {
            final unlocked = _progress.unlockedWeaponIds.contains(w.id);
            final equipped = _progress.equippedWeaponId == w.id;
            final canBuy = !unlocked && _progress.archipelagoShards >= w.shardCost;
            return SizedBox(
              width: 210,
              child: Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: equipped
                      ? w.accentColor.withValues(alpha: 0.18)
                      : SpriteCastPalette.ink.withValues(alpha: 0.85),
                  border: Border.all(
                    color: equipped
                        ? w.accentColor
                        : (unlocked
                            ? const Color(0xFF5A6988)
                            : const Color(0xFF333C57)),
                    width: equipped ? 1.8 : 1.1,
                  ),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            color: w.accentColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            w.name,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      w.shortLabel,
                      style: TextStyle(
                        color: w.accentColor,
                        fontSize: 9.2,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      w.description,
                      style: const TextStyle(
                        color: Color(0xFFC0CBDC),
                        fontSize: 9.5,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'DMG ${(w.damageMultiplier * 100).round()}% • RCH ${(w.reachMultiplier * 100).round()}% • SILK ${(w.silkGainMultiplier * 100).round()}%',
                      style: const TextStyle(
                        color: Color(0xFFFEE761),
                        fontSize: 8.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: equipped
                              ? const Color(0xFF2E3B55)
                              : (unlocked
                                  ? w.accentColor
                                  : (canBuy
                                      ? const Color(0xFFFEAE34)
                                      : const Color(0xFF262B44))),
                          foregroundColor: equipped
                              ? const Color(0xFFFEE761)
                              : ((unlocked || canBuy)
                                  ? SpriteCastPalette.ink
                                  : const Color(0xFF8B9BB4)),
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          minimumSize: const Size(0, 28),
                        ),
                        onPressed: equipped || (!unlocked && !canBuy)
                            ? null
                            : () => _applyResult(
                                  DungeonBenchLogic.buyOrEquipWeapon(
                                    _progress,
                                    w.id,
                                  ),
                                ),
                        child: Text(
                          equipped
                              ? 'EQUIPPED'
                              : (unlocked
                                  ? 'EQUIP WEAPON'
                                  : 'BUY (${w.shardCost} SHARDS)'),
                          style: const TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),

        // 3. Charm Notch Expansion Card
        _ForgeCard(
          title: 'FORGE CHARM NOTCH SLOT',
          subtitle:
              'Current Slots: ${_progress.maxCharmNotches}/8 • Equip stronger Silksong charm combos.',
          accentColor: SpriteCastPalette.endesga32[10],
          actionLabel: _progress.maxCharmNotches >= 8
              ? 'MAX NOTCHES (8/8)'
              : 'FORGE NOTCH ($notchCost SHARDS)',
          enabled: _progress.maxCharmNotches < 8 &&
              _progress.archipelagoShards >= notchCost,
          onPressed: () =>
              _applyResult(DungeonBenchLogic.expandCharmNotch(_progress)),
        ),
        const SizedBox(height: 10),

        // 3. Resolve Elixir Brewing Card
        _ForgeCard(
          title: 'BREW RESOLVE ELIXIR',
          subtitle:
              'Satchel: ${_progress.elixirCount}/${DungeonBenchLogic.kMaxElixirs} • Instant mid-boss +3 Resolve heal without channeling.',
          accentColor: SpriteCastPalette.endesga32[12],
          actionLabel: _progress.elixirCount >= DungeonBenchLogic.kMaxElixirs
              ? 'SATCHEL FULL'
              : 'BREW ELIXIR (${DungeonBenchLogic.kResolveElixirShardCost} SHARDS)',
          enabled: _progress.elixirCount < DungeonBenchLogic.kMaxElixirs &&
              _progress.archipelagoShards >=
                  DungeonBenchLogic.kResolveElixirShardCost,
          onPressed: () =>
              _applyResult(DungeonBenchLogic.craftResolveElixir(_progress)),
        ),
      ],
    );
  }

  Widget _buildMasteryTrialsTab() {
    final q = kDungeonMasteryTrials[_trialIndex % kDungeonMasteryTrials.length];
    final alreadyMastered = _progress.completedMasteryTrialIds.contains(q.id);
    final shuffledOrder = dungeonShuffledChoiceIndices(q.id, q.choices.length);

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: SpriteCastPalette.ink,
            border: Border.all(
              color: alreadyMastered
                  ? const Color(0xFF63C74D)
                  : SpriteCastPalette.endesga32[18],
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF124E89),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      q.subjectTag,
                      style: const TextStyle(
                        color: Color(0xFF2CE8F5),
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: alreadyMastered
                          ? const Color(0xFF1F4E2E)
                          : const Color(0xFF3E2731),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      alreadyMastered
                          ? '✓ MASTERED (REVIEW ONLY)'
                          : 'MASTERED ${_progress.completedMasteryTrialIds.length}/${kDungeonMasteryTrials.length}',
                      style: TextStyle(
                        color: alreadyMastered
                            ? const Color(0xFF63C74D)
                            : const Color(0xFFFEE761),
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => setState(() {
                      _trialIndex =
                          (_trialIndex + 1) % kDungeonMasteryTrials.length;
                    }),
                    child: const Text(
                      'NEXT TRIAL →',
                      style: TextStyle(
                        color: Color(0xFFFEE761),
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                q.prompt,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              ...List<Widget>.generate(shuffledOrder.length, (displayIdx) {
                final origIdx = shuffledOrder[displayIdx];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Color(0xFF5A6988)),
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                      ),
                      onPressed: () {
                        final res = DungeonBenchLogic.applyMasteryTrialAnswer(
                          progress: _progress,
                          question: q,
                          selectedIndex: origIdx,
                        );
                        _applyResult(res);
                        if (res.success) {
                          setState(() {
                            _trialIndex = (_trialIndex + 1) %
                                kDungeonMasteryTrials.length;
                          });
                        }
                      },
                      child: Text(
                        '${String.fromCharCode(65 + displayIdx)}. ${q.choices[origIdx]}',
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'SALIGANG TALA ARCHIVE (${_progress.discoveredLoreIds.length}/${kDungeonLoreTablets.length} TABLETS FOUND)',
          style: const TextStyle(
            color: Color(0xFFEAD4AA),
            fontSize: 11,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 6),
        ...kDungeonLoreTablets.values.map((lore) {
          final tabletDiscovered = _progress.discoveredLoreIds.contains(lore.id);
          return Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: SpriteCastPalette.ink.withValues(alpha: 0.72),
              border: Border.all(
                color: tabletDiscovered
                    ? SpriteCastPalette.endesga32[10]
                    : SpriteCastPalette.endesga32[23],
              ),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tabletDiscovered
                      ? '${lore.title} (${lore.eraTag})'
                      : '??? • Inspect Tablet in Act ${lore.actNumber} to Unlock',
                  style: TextStyle(
                    color: tabletDiscovered
                        ? const Color(0xFFFEE761)
                        : const Color(0xFF5A6988),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (tabletDiscovered) ...[
                  const SizedBox(height: 3),
                  Text(
                    lore.body,
                    style: const TextStyle(
                      color: Color(0xFFC0CBDC),
                      fontSize: 10,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    lore.constitutionLink,
                    style: const TextStyle(
                      color: Color(0xFF2CE8F5),
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          );
        }),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  CARTOGRAPHER FOG-OF-WAR METROIDVANIA WORLD MAP (ALL 35 CHAMBERS)
// ═══════════════════════════════════════════════════════════════════════════

/// Interactive Cartographer Map plotting all 7 Acts (35 rooms) with Fog-of-War,
/// Bench icons, Boss icons, current location beacon, and Sanctuary Fast-Travel!
class DungeonCartographerMapView extends StatelessWidget {
  final DungeonProgressSave progress;
  final String currentChamberId;
  final ValueChanged<String>? onFastTravelToBench;

  const DungeonCartographerMapView({
    super.key,
    required this.progress,
    required this.currentChamberId,
    this.onFastTravelToBench,
  });

  @override
  Widget build(BuildContext context) {
    final discoveredCount = progress.discoveredChamberIds.length;
    final discoveredBenches = kDungeonChambersById.values
        .where(
          (c) =>
              c.isBenchSanctuary &&
              progress.discoveredChamberIds.contains(c.id),
        )
        .toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
          child: Wrap(
            spacing: 12,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Text(
                'EXPLORED: $discoveredCount / ${kDungeonChambersById.length} CHAMBERS',
                style: const TextStyle(
                  color: Color(0xFFFEE761),
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Text(
                'CYAN = YOU  •  AMBER = BENCH  •  RED = BOSS',
                style: TextStyle(
                  color: Color(0xFF8B9BB4),
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: CustomPaint(
              size: const Size(double.infinity, 240),
              painter: DungeonCartographerMapPainter(
                progress: progress,
                currentChamberId: currentChamberId,
              ),
            ),
          ),
        ),
        if (onFastTravelToBench != null && discoveredBenches.isNotEmpty)
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              children: discoveredBenches.map((bench) {
                final isHere = bench.id == currentChamberId;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ActionChip(
                    backgroundColor: isHere
                        ? SpriteCastPalette.endesga32[10]
                        : SpriteCastPalette.ink,
                    side: BorderSide(
                      color: SpriteCastPalette.endesga32[10],
                    ),
                    label: Text(
                      isHere
                          ? 'ACT ${bench.actNumber} BENCH (HERE)'
                          : 'WARP: ACT ${bench.actNumber} BENCH',
                      style: TextStyle(
                        color: isHere ? SpriteCastPalette.ink : Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    onPressed: isHere
                        ? null
                        : () => onFastTravelToBench!(bench.id),
                  ),
                );
              }).toList(),
            ),
          ),
      ],
    );
  }
}

/// CustomPainter rendering the 5×7 Metroidvania World Graph with Fog-of-War.
class DungeonCartographerMapPainter extends CustomPainter {
  final DungeonProgressSave progress;
  final String currentChamberId;

  const DungeonCartographerMapPainter({
    required this.progress,
    required this.currentChamberId,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(6)),
      Paint()..color = SpriteCastPalette.ink,
    );

    const cols = 5;
    const rows = 7;
    final cellW = (size.width - 28.0) / cols;
    final cellH = (size.height - 20.0) / rows;
    final boxW = math.min(cellW * 0.72, 92.0);
    final boxH = math.min(cellH * 0.64, 24.0);

    Rect rectFor(DungeonChamberSpec c) {
      final cx = 14.0 + (c.minimapCol + 0.5) * cellW;
      final cy = 10.0 + (c.minimapRow + 0.5) * cellH;
      return Rect.fromCenter(center: Offset(cx, cy), width: boxW, height: boxH);
    }

    // 1. Draw connecting corridors between discovered rooms
    final linkPaint = Paint()
      ..color = SpriteCastPalette.endesga32[22]
      ..strokeWidth = 2.0;
    for (final room in kDungeonChambersById.values) {
      if (!progress.discoveredChamberIds.contains(room.id)) continue;
      final a = rectFor(room).center;
      for (final ex in room.exits) {
        final target = kDungeonChambersById[ex.targetRoomId];
        if (target == null) continue;
        final b = rectFor(target).center;
        canvas.drawLine(a, b, linkPaint);
      }
    }

    // 2. Draw all 35 room nodes (discovered vs foggy adjacent silhouette)
    for (final room in kDungeonChambersById.values) {
      final r = rectFor(room);
      final discovered = progress.discoveredChamberIds.contains(room.id);
      final isCurrent = room.id == currentChamberId;
      final theme = dungeonThemeForAct(room.actNumber);

      if (!discovered) {
        // Fog-of-War shrouded outline
        canvas.drawRect(
          r,
          Paint()..color = const Color(0xFF1F2238).withValues(alpha: 0.45),
        );
        canvas.drawRect(
          r,
          Paint()
            ..color = SpriteCastPalette.endesga32[23].withValues(alpha: 0.4)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0,
        );
        continue;
      }

      // Discovered room fill colored by Era theme
      canvas.drawRect(
        r,
        Paint()..color = theme.stoneMid.withValues(alpha: 0.85),
      );
      canvas.drawRect(
        r,
        Paint()
          ..color = isCurrent
              ? SpriteCastPalette.endesga32[18]
              : theme.accentHighlight
          ..style = PaintingStyle.stroke
          ..strokeWidth = isCurrent ? 2.2 : 1.1,
      );

      // Room Type Pip (Bench amber, Boss crimson/gold, Current cyan beacon)
      if (room.isBenchSanctuary) {
        canvas.drawCircle(
          Offset(r.left + 8, r.center.dy),
          3.2,
          Paint()..color = SpriteCastPalette.endesga32[10],
        );
      }
      if (room.isBossArena) {
        final defeated = room.bossId != null &&
            progress.defeatedBossIds.contains(room.bossId);
        canvas.drawCircle(
          Offset(r.right - 8, r.center.dy),
          3.6,
          Paint()
            ..color = defeated
                ? SpriteCastPalette.endesga32[11]
                : SpriteCastPalette.endesga32[8],
        );
      }
      if (isCurrent) {
        canvas.drawCircle(
          r.center,
          4.0,
          Paint()..color = SpriteCastPalette.endesga32[18],
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant DungeonCartographerMapPainter oldDelegate) {
    return oldDelegate.currentChamberId != currentChamberId ||
        oldDelegate.progress != progress;
  }
}

/// Unscaled-time Milestone Celebration Overlay (`craft-game-floors` Celebration Floor).
/// Fires on Hero Level-Ups, Character Skill Unlocks, Charter Seals & Mission Clears
/// with a 120ms accent flash, `OutBack` pop-in gilded banner, and 32 palette confetti sparks
/// — strictly `IgnorePointer` so player combat controls stay 100% live!
class DungeonMilestoneBannerOverlay extends StatefulWidget {
  final String title;
  final String subtitle;
  final Color accentColor;
  final IconData icon;
  final VoidCallback? onFinished;

  const DungeonMilestoneBannerOverlay({
    super.key,
    required this.title,
    required this.subtitle,
    this.accentColor = const Color(0xFFFEE761),
    this.icon = Icons.auto_awesome_rounded,
    this.onFinished,
  });

  @override
  State<DungeonMilestoneBannerOverlay> createState() =>
      _DungeonMilestoneBannerOverlayState();
}

class _DungeonMilestoneBannerOverlayState
    extends State<DungeonMilestoneBannerOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          widget.onFinished?.call();
        }
      })
      ..forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          final v = _ctrl.value;
          // 120ms subtle tinted edge flash (v: 0.0 -> 0.055)
          final flashAlpha = v < 0.08 ? (1.0 - v / 0.08) * 0.22 : 0.0;
          // OutBack pop-in (0.0 -> 0.16), hold (0.16 -> 0.80), smooth fade-out (0.80 -> 1.0)
          final popScale = v < 0.16
              ? Curves.easeOutBack.transform((v / 0.16).clamp(0.0, 1.0))
              : 1.0;
          final fadeOut = v > 0.80
              ? (1.0 - (v - 0.80) / 0.20).clamp(0.0, 1.0)
              : 1.0;

          return Stack(
            fit: StackFit.expand,
            children: [
              if (flashAlpha > 0.005)
                ColoredBox(
                  color: widget.accentColor.withValues(alpha: flashAlpha),
                ),
              CustomPaint(
                painter: _MilestoneConfettiPainter(
                  progress: v,
                  accentColor: widget.accentColor,
                ),
              ),
              Align(
                alignment: const Alignment(0.0, -0.58),
                child: Opacity(
                  opacity: fadeOut,
                  child: Transform.scale(
                    scale: popScale.clamp(0.01, 1.25),
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 390),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: <Color>[
                            Color(0xF51D223B),
                            Color(0xF5101324),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: widget.accentColor,
                          width: 2.0,
                        ),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: widget.accentColor.withValues(alpha: 0.42),
                            blurRadius: 18,
                            spreadRadius: 1.0,
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: widget.accentColor.withValues(alpha: 0.22),
                              border: Border.all(color: widget.accentColor),
                            ),
                            child: Icon(
                              widget.icon,
                              color: widget.accentColor,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 11),
                          Flexible(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.title.toUpperCase(),
                                  style: TextStyle(
                                    color: widget.accentColor,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  widget.subtitle,
                                  style: const TextStyle(
                                    color: Color(0xFFEAD4AA),
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MilestoneConfettiPainter extends CustomPainter {
  final double progress;
  final Color accentColor;

  const _MilestoneConfettiPainter({
    required this.progress,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.0 || progress >= 0.85) return;
    final t = (progress / 0.85).clamp(0.0, 1.0);
    final alpha = (1.0 - t).clamp(0.0, 1.0);
    final origin = Offset(size.width * 0.5, size.height * 0.22);
    final palette = <Color>[
      accentColor,
      const Color(0xFFFEE761),
      const Color(0xFF2CE8F5),
      const Color(0xFFFF7A59),
      const Color(0xFFFFFFFF),
    ];
    final paint = Paint()..style = PaintingStyle.fill;

    for (var i = 0; i < 32; i++) {
      final angle = -math.pi + (i / 31.0) * math.pi * 2.0;
      final speed = 55.0 + (i % 5) * 26.0;
      final dx = math.cos(angle) * speed * t;
      final dy = math.sin(angle) * speed * 0.65 * t + 75.0 * t * t;
      paint.color = palette[i % palette.length].withValues(alpha: alpha);
      canvas.save();
      canvas.translate(origin.dx + dx, origin.dy + dy);
      canvas.rotate(t * 6.0 + i);
      canvas.drawRect(const Rect.fromLTWH(-3, -1.8, 6, 3.6), paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _MilestoneConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

// ═══════════════════════════════════════════════════════════════════════════
//  PRIVATE STYLED WIDGET PRIMITIVES (SOVEREIGN OBSIDIAN-AND-BRASS HUD!)
// ═══════════════════════════════════════════════════════════════════════════

class _HudPanelBox extends StatelessWidget {
  final Widget child;
  final Color accentColor;
  const _HudPanelBox({
    required this.child,
    this.accentColor = const Color(0xFFD89C3E),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6.5),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xE8161B30), Color(0xEE0C0F1E)],
        ),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.78),
          width: 1.35,
        ),
        borderRadius: BorderRadius.circular(8),
        boxShadow: <BoxShadow>[
          const BoxShadow(
            color: Color(0x88000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
          BoxShadow(
            color: accentColor.withValues(alpha: 0.14),
            blurRadius: 10,
          ),
        ],
      ),
      child: child,
    );
  }
}

class _HudIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback onTap;

  const _HudIconButton({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[Color(0xFF272E4A), Color(0xFF131729)],
            ),
            border: Border.all(
              color: color.withValues(alpha: 0.85),
              width: 1.3,
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: color.withValues(alpha: 0.25),
                blurRadius: 6,
              ),
            ],
          ),
          child: Icon(icon, size: 15, color: color),
        ),
      ),
    );
  }
}

class _BenchTabButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _BenchTabButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF262B44) : const Color(0xFF181425),
            border: Border(
              bottom: BorderSide(
                color: selected
                    ? SpriteCastPalette.endesga32[11]
                    : Colors.transparent,
                width: 2.4,
              ),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 13,
                color: selected
                    ? SpriteCastPalette.endesga32[11]
                    : SpriteCastPalette.endesga32[21],
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected
                        ? SpriteCastPalette.endesga32[11]
                        : SpriteCastPalette.endesga32[21],
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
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

class _ForgeCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color accentColor;
  final String actionLabel;
  final bool enabled;
  final VoidCallback onPressed;

  const _ForgeCard({
    required this.title,
    required this.subtitle,
    required this.accentColor,
    required this.actionLabel,
    required this.enabled,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SpriteCastPalette.ink,
        border: Border.all(color: accentColor.withValues(alpha: 0.75), width: 1.5),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: accentColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFFC0CBDC),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: enabled
                  ? accentColor
                  : SpriteCastPalette.endesga32[23],
              foregroundColor: enabled
                  ? SpriteCastPalette.ink
                  : SpriteCastPalette.endesga32[21],
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
            onPressed: enabled ? onPressed : null,
            child: Text(
              actionLabel,
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }
}
