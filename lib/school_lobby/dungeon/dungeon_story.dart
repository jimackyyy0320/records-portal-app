import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../spritecast_engine.dart';
import 'dungeon_enemy_sprites.dart';
import 'dungeon_maps.dart';
import 'dungeon_models.dart';

/// Cast member metadata for expressive story cutscenes, portraits, and Story Journal bios.
class DungeonStorySpeaker {
  final String id;
  final String name;
  final String title;
  final String eraLabel;
  final Color accentColor;
  final String? portraitSheetKey; // Key in DungeonPixelfxSheetCache (exported Characters/ PNG!)
  final String bio;

  const DungeonStorySpeaker({
    required this.id,
    required this.name,
    required this.title,
    required this.eraLabel,
    required this.accentColor,
    this.portraitSheetKey,
    required this.bio,
  });
}

/// One dialogue beat inside a story scene.
class DungeonStoryLine {
  final String speakerId;
  final String text;
  final bool alignRight;

  const DungeonStoryLine({
    required this.speakerId,
    required this.text,
    this.alignRight = false,
  });
}

/// Optional meaningful player reply choice during key narrative moments.
class DungeonStoryChoice {
  final String prompt;
  final List<({String label, String responseSpeakerId, String responseText})> options;

  const DungeonStoryChoice({
    required this.prompt,
    required this.options,
  });
}

/// Complete story beat / cutscene triggered on Prologue, Chamber Entry, Pre-Boss, or Post-Boss!
class DungeonStorySceneSpec {
  final String id;
  final int actNumber;
  final String chapterTag;
  final String title;
  final String summary;
  final List<DungeonStoryLine> lines;
  final DungeonStoryChoice? choice;

  const DungeonStorySceneSpec({
    required this.id,
    required this.actNumber,
    required this.chapterTag,
    required this.title,
    required this.summary,
    required this.lines,
    this.choice,
  });
}

// ═══════════════════════════════════════════════════════════════════════════
//  SPEAKER CAST (LINKED TO EXPORTED `Characters/` PORTRAIT SPRITES!)
// ═══════════════════════════════════════════════════════════════════════════

const Map<String, DungeonStorySpeaker> kDungeonStorySpeakers =
    <String, DungeonStorySpeaker>{
  'hero': DungeonStorySpeaker(
    id: 'hero',
    name: 'Alon (Sovereign Chronicler)',
    title: 'MIS-SHS Time-Walker',
    eraLabel: 'Present Day → Across 7 Eras',
    accentColor: Color(0xFF2CE8F5),
    bio:
        'A Senior High School learner who stepped through the glowing library bookshelf to mend the fractured Saligang Tala across seven eras of Philippine governance.',
  ),
  'lolo_amado': DungeonStorySpeaker(
    id: 'lolo_amado',
    name: 'Lolo Amado',
    title: 'Archivist of the Living Charter',
    eraLabel: 'Keeper of Memory',
    accentColor: Color(0xFFFEE761),
    bio:
        'Retired history teacher whose brass compass guides Alon across timelines whenever historical memory begins to unravel.',
  ),
  'umalo': DungeonStorySpeaker(
    id: 'umalo',
    name: 'Umalo',
    title: 'Lantern Tarsier Companion',
    eraLabel: 'Guide Spirit',
    accentColor: Color(0xFF63C74D),
    bio:
        'A luminous Bohol tarsier carrying the lantern of public notice—illuminating dark caverns and hidden constitutional inscriptions.',
  ),
  'mateo': DungeonStorySpeaker(
    id: 'mateo',
    name: 'Rival Mateo',
    title: 'Champion of Iron Order',
    eraLabel: 'Recurring Rival',
    accentColor: Color(0xFF0099DB),
    bio:
        'A brilliant classmate who shattered the Saligang Tala believing only centralized force—never messy citizen participation—can keep a nation stable.',
  ),
  'lapu_lapu': DungeonStorySpeaker(
    id: 'lapu_lapu',
    name: 'Datu Lapu-Lapu',
    title: 'Sovereign Chieftain of Mactan',
    eraLabel: 'Act I • Pre-1565',
    accentColor: Color(0xFFFEAE34),
    portraitSheetKey: 'char_lapu_lapu_idle',
    bio:
        'Fierce defender of Mactan and keeper of pre-colonial barangay autonomy. Tests whether Alon truly understands leadership by consent and courage.',
  ),
  'magellan': DungeonStorySpeaker(
    id: 'magellan',
    name: 'Admiral Magellan',
    title: 'Armada Commander of the Crown',
    eraLabel: 'Act II • 1521–1896',
    accentColor: Color(0xFFE43B44),
    portraitSheetKey: 'char_magellan_idle',
    bio:
        'Symbol of imperial conquest and colonial centralization who demands submission to a distant throne instead of self-rule.',
  ),
  'calderon': DungeonStorySpeaker(
    id: 'calderon',
    name: 'Felipe Calderón',
    title: 'Architect of the 1899 Malolos Charter',
    eraLabel: 'Act III • 1898–1899',
    accentColor: Color(0xFFB55088),
    bio:
        'Lead framer of Asia\'s first democratic constitution at Barasoain Church, testing Alon on legislative supremacy and civil liberties.',
  ),
  'warden': DungeonStorySpeaker(
    id: 'warden',
    name: 'Commonwealth Warden',
    title: 'Automaton of the 1935 Charter',
    eraLabel: 'Act IV • 1935–1941',
    accentColor: Color(0xFF2CE8F5),
    bio:
        'Mechanical sentinel of Manila\'s Art-Deco viaducts, safeguarding the delicate balance among Executive, Legislative, and Judicial branches.',
  ),
  'shogun_kuroda': DungeonStorySpeaker(
    id: 'shogun_kuroda',
    name: 'Commander Kuroda',
    title: 'Imperial Samurai Marshal of Corregidor',
    eraLabel: 'Act V • 1942–1945',
    accentColor: Color(0xFFE43B44),
    portraitSheetKey: 'char_samurai_boss_idle',
    bio:
        'Disciplined Imperial occupation commander holding Malinta\'s steel tunnels—testing whether Filipino sovereignty can endure even under occupation.',
  ),
  'iron_censor': DungeonStorySpeaker(
    id: 'iron_censor',
    name: 'The Iron Censor',
    title: 'Warden of the Obsidian Blackout',
    eraLabel: 'Act VI • 1972–1986',
    accentColor: Color(0xFFFF0044),
    bio:
        'Living embodiment of warrantless arrests, silenced presses, and unchecked decrees during the Martial Law era.',
  ),
  'sovereign_guardian': DungeonStorySpeaker(
    id: 'sovereign_guardian',
    name: 'The Sovereign People',
    title: 'Collective Spirit of 1987',
    eraLabel: 'Act VII • 1987–Present',
    accentColor: Color(0xFFFEE761),
    bio:
        'The united voice of every Filipino from Mactan\'s shores to EDSA—proving Article II, Section 1: sovereignty resides in the people.',
  ),
};

// ═══════════════════════════════════════════════════════════════════════════
//  COMPLETE 7-ACT STORY CAMPAIGN SCRIPTS (PROLOGUE, ACT INTROS, BOSS ARCS!)
// ═══════════════════════════════════════════════════════════════════════════

const Map<String, DungeonStorySceneSpec> kDungeonStoryScenes =
    <String, DungeonStorySceneSpec>{
  // PROLOGUE (First entry into Chronicles of the Sovereign!)
  'story_prologue': DungeonStorySceneSpec(
    id: 'story_prologue',
    actNumber: 1,
    chapterTag: 'PROLOGUE • THE FRACTURED CHARTER',
    title: 'Through the Glowing Bookshelf',
    summary:
        'Mateo shatters the Saligang Tala across seven historical eras. Lolo Amado entrusts Alon and Umalo with restoring the seven Charter Seals.',
    lines: <DungeonStoryLine>[
      DungeonStoryLine(
        speakerId: 'lolo_amado',
        text:
            'Alon! Thank goodness you made it through the library portal. Look at the horizon—time itself is splintering across our archipelago!',
      ),
      DungeonStoryLine(
        speakerId: 'mateo',
        alignRight: true,
        text:
            'Don\'t look so shocked, Alon. Constitutions, elections, debates—they only slow a nation down! I fractured the Saligang Tala to prove one truth: only absolute force brings order.',
      ),
      DungeonStoryLine(
        speakerId: 'umalo',
        text:
            'Chirp! He stole the Seven Charter Seals and scattered them from pre-colonial Mactan all the way to 1987! If history forgets how freedom was won, tyranny wins by default!',
      ),
      DungeonStoryLine(
        speakerId: 'lolo_amado',
        text:
            'Travel slowly, observe every stone inscription, solve the ancient trials, and stand beside ordinary Filipinos in every era. Take your Balangay Needle—restore the Saligang Tala!',
      ),
    ],
    choice: DungeonStoryChoice(
      prompt: 'How do you answer Mateo\'s challenge?',
      options: [
        (
          label: '"Real strength comes from a united people, not fear."',
          responseSpeakerId: 'mateo',
          responseText:
              'Bold words! Let\'s see if your ideals survive Mactan\'s warriors and the Conquistadors ahead. Catch me if you can!',
        ),
        (
          label: '"I will listen to every era\'s story and prove you wrong."',
          responseSpeakerId: 'lolo_amado',
          responseText:
              'Spoken like a true Chronicler. Remember: look for secret walls, timed brass bells, and captive allies along each path!',
        ),
      ],
    ),
  ),

  // ACT I PRE-BOSS & POST-BOSS (DATU LAPU-LAPU!)
  'story_pre_boss_datu_makisig': DungeonStorySceneSpec(
    id: 'story_pre_boss_datu_makisig',
    actNumber: 1,
    chapterTag: 'ACT I CLIMAX • SHORES OF MACTAN',
    title: 'Trial of Datu Lapu-Lapu',
    summary:
        'Datu Lapu-Lapu confronts Alon at the Sanduguan Altar, demanding proof that a traveler from the future respects barangay sovereignty.',
    lines: <DungeonStoryLine>[
      DungeonStoryLine(
        speakerId: 'lapu_lapu',
        alignRight: true,
        text:
            'Halt, traveler! Foreign sails darken our eastern horizon, and now a stranger bearing glowing threads enters our sacred Sanduguan Altar!',
      ),
      DungeonStoryLine(
        speakerId: 'hero',
        text:
            'Datu Lapu-Lapu! I come not to conquer, but to protect the Seal of the Sanduguan—the memory that Filipinos governed themselves with honor long before any foreign crown arrived.',
      ),
      DungeonStoryLine(
        speakerId: 'lapu_lapu',
        alignRight: true,
        text:
            'Words are wind until tested by kampilan and kalasag! Show me the resolve of a free barangay—raise your blade!',
      ),
    ],
  ),
  'story_post_boss_datu_makisig': DungeonStorySceneSpec(
    id: 'story_post_boss_datu_makisig',
    actNumber: 1,
    chapterTag: 'ACT I SEAL RESTORED • PRE-1565',
    title: 'Oath of Mactan',
    summary:
        'Datu Lapu-Lapu entrusts the Seal of the Sanduguan to Alon and points toward the rising stone walls of Colonial Intramuros.',
    lines: <DungeonStoryLine>[
      DungeonStoryLine(
        speakerId: 'lapu_lapu',
        alignRight: true,
        text:
            'Well fought, young Chronicler! You strike with discipline and defend the weak—the true mark of a Maginoo.',
      ),
      DungeonStoryLine(
        speakerId: 'lapu_lapu',
        alignRight: true,
        text:
            'Take the Seal of the Sanduguan. Beyond this tide-gate, stone fortresses and steel armadas await. Never bow to rule without consent!',
      ),
      DungeonStoryLine(
        speakerId: 'lolo_amado',
        text:
            'Act I complete! Centuries shift ahead—prepare for Intramuros, Spanish Conquistadors, and the underground press of La Solidaridad.',
      ),
    ],
  ),

  // ACT II ENTRY, RIVAL MATEO, PRE-BOSS & POST-BOSS (ADMIRAL MAGELLAN!)
  'story_act2_entry': DungeonStorySceneSpec(
    id: 'story_act2_entry',
    actNumber: 2,
    chapterTag: 'ACT II • 1521–1896 COLONIAL CITADEL',
    title: 'Shadows Beneath the Belltower',
    summary:
        'Alon enters the walled bastion of Intramuros where Spanish tercios, cavalry, and siege cannons guard the silenced presses.',
    lines: <DungeonStoryLine>[
      DungeonStoryLine(
        speakerId: 'umalo',
        text:
            'Look at those massive adobe walls and capiz windows! Scattered barangays were forced into centralized pueblos "bajo el son de la campana"—under the sound of the church bell.',
      ),
      DungeonStoryLine(
        speakerId: 'lolo_amado',
        text:
            'Beware the Spanish Swordsmen, Gunmen, mounted Cavalry Lancers, and Siege Cannons! Speak with Propagandista Marcelo ahead—he needs help rescuing their typesetter.',
      ),
    ],
  ),
  'story_pre_boss_valdes': DungeonStorySceneSpec(
    id: 'story_pre_boss_valdes',
    actNumber: 2,
    chapterTag: 'ACT II CLIMAX • CITADEL THRONE',
    title: 'Steel of the Armada',
    summary:
        'Admiral Magellan blocks the Seal of La Solidaridad, declaring colonial decree superior to local liberty.',
    lines: <DungeonStoryLine>[
      DungeonStoryLine(
        speakerId: 'magellan',
        alignRight: true,
        text:
            'So this is the insurgent who broke through my swordsmen, cavalry, and artillery! By decree of the Crown, these islands exist to serve the Empire.',
      ),
      DungeonStoryLine(
        speakerId: 'hero',
        text:
            'No empire owns the dignity of a people! From Mactan\'s shore to the pages of La Solidaridad, Filipinos have demanded equality and representation under law!',
      ),
      DungeonStoryLine(
        speakerId: 'magellan',
        alignRight: true,
        text:
            'Then taste Toledo steel and cannon fire! Let us see if ink can stop an armada!',
      ),
    ],
  ),
  'story_post_boss_valdes': DungeonStorySceneSpec(
    id: 'story_post_boss_valdes',
    actNumber: 2,
    chapterTag: 'ACT II SEAL RESTORED • LA SOLIDARIDAD',
    title: 'Dawn of the Awakening',
    summary:
        'The Seal of La Solidaridad shines anew, unlocking the path to 1898–1899 Barasoain Church and Asia\'s first republic.',
    lines: <DungeonStoryLine>[
      DungeonStoryLine(
        speakerId: 'magellan',
        alignRight: true,
        text:
            'Impossible... neither armor nor decree could break your resolve. Perhaps this archipelago truly refuses every chain.',
      ),
      DungeonStoryLine(
        speakerId: 'lolo_amado',
        text:
            'Two Seals restored! And you\'ve unlocked Scales Tempest! Step forward into 1899 Malolos, where Filipinos wrote their own democratic Constitution for the very first time.',
      ),
    ],
  ),

  // ACT III ENTRY & BOSS (FELIPE CALDERÓN — MALOLOS 1899)
  'story_act3_entry': DungeonStorySceneSpec(
    id: 'story_act3_entry',
    actNumber: 3,
    chapterTag: 'ACT III • 1898–1899 FIRST REPUBLIC',
    title: 'Candles of Barasoain',
    summary:
        'Alon arrives in the candlelit nave and sunken catacombs of Barasoain Church as delegates draft the 1899 Malolos Constitution.',
    lines: <DungeonStoryLine>[
      DungeonStoryLine(
        speakerId: 'lolo_amado',
        text:
            'Welcome to Malolos, 1899! Here, Apolinario Mabini and Felipe Calderón debated how to build Asia\'s very first democratic republic.',
      ),
      DungeonStoryLine(
        speakerId: 'umalo',
        text:
            'The crypt beneath the nave is full of ancient weight-plate vaults and timed chime doors. Move carefully and look for pushable relic blocks!',
      ),
    ],
  ),
  'story_pre_boss_calderon': DungeonStorySceneSpec(
    id: 'story_pre_boss_calderon',
    actNumber: 3,
    chapterTag: 'ACT III CLIMAX • MALOLOS ASSEMBLY',
    title: 'Debate of the First Republic',
    summary:
        'Felipe Calderón tests Alon\'s grasp of separation of powers and citizen liberties before bestowing the Malolos Seal.',
    lines: <DungeonStoryLine>[
      DungeonStoryLine(
        speakerId: 'calderon',
        alignRight: true,
        text:
            'A republic cannot survive on courage alone—it requires a written Constitution that limits power and protects every citizen\'s rights!',
      ),
      DungeonStoryLine(
        speakerId: 'calderon',
        alignRight: true,
        text:
            'Deflect my decrees with precision and prove you understand why we separated the Legislative, Executive, and Judicial branches!',
      ),
    ],
  ),
  'story_post_boss_calderon': DungeonStorySceneSpec(
    id: 'story_post_boss_calderon',
    actNumber: 3,
    chapterTag: 'ACT III SEAL RESTORED • 1899 CHARTER',
    title: 'The Republic Lives',
    summary:
        'Felipe Calderón awards the Seal of the Malolos Republic and Habeas Aegis parry art.',
    lines: <DungeonStoryLine>[
      DungeonStoryLine(
        speakerId: 'calderon',
        alignRight: true,
        text:
            'Magnificent! Take the Seal of the Malolos Republic and the shield of Habeas Aegis. Ahead rise the Art-Deco bridges of the 1935 Commonwealth!',
      ),
    ],
  ),

  // ACT IV ENTRY & BOSS (1935 COMMONWEALTH)
  'story_act4_entry': DungeonStorySceneSpec(
    id: 'story_act4_entry',
    actNumber: 4,
    chapterTag: 'ACT IV • 1935–1941 COMMONWEALTH',
    title: 'Sky-Bridges of Transition',
    summary:
        'High above Art-Deco Manila, moving clockwork lifts and rogue sentinels threaten the Women\'s Suffrage plebiscite.',
    lines: <DungeonStoryLine>[
      DungeonStoryLine(
        speakerId: 'lolo_amado',
        text:
            'Manila, 1935! Under the Commonwealth Constitution, Filipinos built self-governing institutions—and in 1937, over 447,000 Filipinas won the right to vote!',
      ),
      DungeonStoryLine(
        speakerId: 'umalo',
        text:
            'Watch the moving sky-lifts and sniper sightlines across the viaduct! Use Habeas Aegis to parry heavy blows.',
      ),
    ],
  ),
  'story_pre_boss_commonwealth_warden': DungeonStorySceneSpec(
    id: 'story_pre_boss_commonwealth_warden',
    actNumber: 4,
    chapterTag: 'ACT IV CLIMAX • SKY-CITADEL',
    title: 'Trial of Checks & Balances',
    summary:
        'The armored Commonwealth Warden tests whether Alon can maintain balance under relentless pressure.',
    lines: <DungeonStoryLine>[
      DungeonStoryLine(
        speakerId: 'warden',
        alignRight: true,
        text:
            'CALIBRATING CONSTITUTIONAL INTEGRITY. NO SINGLE BRANCH MAY STAND UNCHECKED. PROVE YOUR BALANCE IN COMBAT!',
      ),
    ],
  ),
  'story_post_boss_commonwealth_warden': DungeonStorySceneSpec(
    id: 'story_post_boss_commonwealth_warden',
    actNumber: 4,
    chapterTag: 'ACT IV SEAL RESTORED • 1935 COMMONWEALTH',
    title: 'Balance of the Three Branches',
    summary:
        'With the Commonwealth Warden standing down, the Seal of Checks & Balances illuminates the bridge toward Corregidor.',
    lines: <DungeonStoryLine>[
      DungeonStoryLine(
        speakerId: 'warden',
        alignRight: true,
        text:
            'BALANCE VERIFIED. EXECUTIVE, LEGISLATIVE, AND JUDICIAL POWER REMAIN EQUILIBRATED. THE 1935 SEAL IS YOURS, CHRONICLER.',
      ),
      DungeonStoryLine(
        speakerId: 'lolo_amado',
        text:
            'Four Seals restored! Ahead lie the dark war tunnels of 1942 Corregidor—keep your resolve steady when occupation tries to silence the Charter.',
      ),
    ],
  ),

  // ACT V ENTRY & BOSS (1942–1945 CORREGIDOR — SHOGUN COMMANDER KURODA!)
  'story_act5_entry': DungeonStorySceneSpec(
    id: 'story_act5_entry',
    actNumber: 5,
    chapterTag: 'ACT V • 1942–1945 WARTIME CORREGIDOR',
    title: 'Tunnels of Unbroken Sovereignty',
    summary:
        'Inside Malinta\'s fortified tunnels, Imperial Samurai, Yumi Archers, and Sumo Enforcers hold captive resistance medics.',
    lines: <DungeonStoryLine>[
      DungeonStoryLine(
        speakerId: 'lolo_amado',
        text:
            'Corregidor, World War II... The darkest tunnel in our journey. An occupation government drafted the 1943 Charter under duress, without the free consent of the people.',
      ),
      DungeonStoryLine(
        speakerId: 'umalo',
        text:
            'Watch out! Kimono Samurai blink behind you, Imperial Archers rain arrows from high ledges, and massive Sumo Enforcers shatter the floor!',
      ),
    ],
  ),
  'story_pre_boss_imperial_commander': DungeonStorySceneSpec(
    id: 'story_pre_boss_imperial_commander',
    actNumber: 5,
    chapterTag: 'ACT V CLIMAX • MALINTA CITADEL',
    title: 'Duel of the Crimson Shogun',
    summary:
        'Commander Kuroda draws his twin blades at the heart of Corregidor, challenging Alon\'s claim of unbroken Filipino sovereignty.',
    lines: <DungeonStoryLine>[
      DungeonStoryLine(
        speakerId: 'shogun_kuroda',
        alignRight: true,
        text:
            'Your guerrilla scouts and your blades are persistent. Yet look around these steel tunnels—conquest is reality, and constitutions are mere paper!',
      ),
      DungeonStoryLine(
        speakerId: 'hero',
        text:
            'A charter forced under occupation has no soul! Even in the deepest bunker, civilian courage and popular sovereignty can never be conquered!',
      ),
      DungeonStoryLine(
        speakerId: 'shogun_kuroda',
        alignRight: true,
        text:
            'Honourable conviction. Then face all four forms of my blade—show me the spirit of a free nation!',
      ),
    ],
  ),
  'story_post_boss_imperial_commander': DungeonStorySceneSpec(
    id: 'story_post_boss_imperial_commander',
    actNumber: 5,
    chapterTag: 'ACT V SEAL RESTORED • UNBROKEN SOVEREIGNTY',
    title: 'Liberation\'s Dawn',
    summary:
        'Commander Kuroda salutes Alon\'s resolve as the Seal of Unbroken Sovereignty illuminates the path to Act VI.',
    lines: <DungeonStoryLine>[
      DungeonStoryLine(
        speakerId: 'shogun_kuroda',
        alignRight: true,
        text:
            'A blade backed by the will of a free people cannot be broken. Take the Seal of Unbroken Sovereignty—and guard it well in the shadows ahead.',
      ),
      DungeonStoryLine(
        speakerId: 'lolo_amado',
        text:
            'Five Seals restored! Now steel your heart—Act VI enters the blackout of Martial Law, where the threat comes not from abroad, but from unchecked power within.',
      ),
    ],
  ),

  // ACT VI ENTRY & BOSS (1972–1986 MARTIAL LAW)
  'story_act6_entry': DungeonStorySceneSpec(
    id: 'story_act6_entry',
    actNumber: 6,
    chapterTag: 'ACT VI • 1972–1986 OBSIDIAN VAULT',
    title: 'Voices Behind the Blackout',
    summary:
        'Curfew sirens echo through brutalist halls where Mateo\'s ideal of absolute order has taken monstrous form.',
    lines: <DungeonStoryLine>[
      DungeonStoryLine(
        speakerId: 'mateo',
        alignRight: true,
        text:
            'Look at this precinct, Alon. Zero dissent. Zero messy debates. Isn\'t absolute control efficient?',
      ),
      DungeonStoryLine(
        speakerId: 'hero',
        text:
            'Silence bought with fear and warrantless arrests isn\'t peace, Mateo! Look at the students and journalists trapped here—they risk everything just to tell the truth.',
      ),
      DungeonStoryLine(
        speakerId: 'lolo_amado',
        text:
            'Free Photojournalist Jun, smash the Censor\'s vault, and reclaim the Writ of Habeas Corpus!',
      ),
    ],
  ),
  'story_pre_boss_iron_censor': DungeonStorySceneSpec(
    id: 'story_pre_boss_iron_censor',
    actNumber: 6,
    chapterTag: 'ACT VI CLIMAX • THE PANOPTICON',
    title: 'Shattering the Blackout',
    summary:
        'The Iron Censor stands before the 1986 EDSA dawn, wielding three phases of decrees and surveillance.',
    lines: <DungeonStoryLine>[
      DungeonStoryLine(
        speakerId: 'iron_censor',
        alignRight: true,
        text:
            'ASSEMBLY PROHIBITED. PRESS SUSPENDED. HABEAS CORPUS REVOKED. SUBMIT TO SILENCE!',
      ),
      DungeonStoryLine(
        speakerId: 'hero',
        text:
            'Millions are already marching in peace outside these walls! Your blackout ends tonight!',
      ),
    ],
  ),
  'story_post_boss_iron_censor': DungeonStorySceneSpec(
    id: 'story_post_boss_iron_censor',
    actNumber: 6,
    chapterTag: 'ACT VI SEAL RESTORED • EDSA DAWN',
    title: 'Sunburst of People Power',
    summary:
        'The Iron Censor falls, unlocking Sovereign Sunburst and opening the Golden Steps of 1987.',
    lines: <DungeonStoryLine>[
      DungeonStoryLine(
        speakerId: 'mateo',
        alignRight: true,
        text:
            '...I saw ordinary citizens stand unarmed in front of iron walls—and win. Maybe I was wrong about where real strength lives. Go finish the Charter, Alon.',
      ),
      DungeonStoryLine(
        speakerId: 'lolo_amado',
        text:
            'Six Seals united—and Sovereign Sunburst is yours! Ascend to the Golden Altar of 1987 for the final trial!',
      ),
    ],
  ),

  // ACT VII ENTRY & FINALE BOSS (1987 CONSTITUTION)
  'story_act7_entry': DungeonStorySceneSpec(
    id: 'story_act7_entry',
    actNumber: 7,
    chapterTag: 'ACT VII • 1987 PEOPLE POWER CHARTER',
    title: 'The Steps of Sovereignty',
    summary:
        'Golden banners flutter over the 1987 Rotunda as every era\'s lessons converge before the Sovereign Guardian.',
    lines: <DungeonStoryLine>[
      DungeonStoryLine(
        speakerId: 'lolo_amado',
        text:
            'We are here—1987! Every lesson from the pre-colonial Barangay, Intramuros, Malolos, the Commonwealth, Corregidor, and EDSA lives in the 1987 Constitution.',
      ),
      DungeonStoryLine(
        speakerId: 'umalo',
        text:
            'Chirp! Rally Delegate Tala on the Bridge of Rights, conquer the Hall of the Six Seals, and claim the Crown of the Sovereign!',
      ),
    ],
  ),
  'story_pre_boss_sovereign_guardian': DungeonStorySceneSpec(
    id: 'story_pre_boss_sovereign_guardian',
    actNumber: 7,
    chapterTag: 'FINAL TRIAL • ARTICLE II, SECTION 1',
    title: 'The Sovereign Filipino People',
    summary:
        'The collective spirit of Philippine democracy tests Alon in an epic 3-phase finale to make the Saligang Tala whole.',
    lines: <DungeonStoryLine>[
      DungeonStoryLine(
        speakerId: 'sovereign_guardian',
        alignRight: true,
        text:
            'Welcome, Chronicler. You have walked alongside our barangays, propagandists, framers, guerrillas, and peaceful marchers.',
      ),
      DungeonStoryLine(
        speakerId: 'sovereign_guardian',
        alignRight: true,
        text:
            'Democracy is never self-running—it demands vigilant citizens in every generation. Unite all six Seals and prove you can carry the 1987 Charter forward!',
      ),
    ],
  ),
  'story_post_boss_sovereign_guardian': DungeonStorySceneSpec(
    id: 'story_post_boss_sovereign_guardian',
    actNumber: 7,
    chapterTag: 'EPILOGUE • THE LIVING 1987 CHARTER',
    title: 'We, the Sovereign Filipino People',
    summary:
        'All seven Seals unite inside the Saligang Tala as the Golden Altar restores Philippine constitutional memory across every era.',
    lines: <DungeonStoryLine>[
      DungeonStoryLine(
        speakerId: 'sovereign_guardian',
        alignRight: true,
        text:
            'The Seven Seals shine as one! Remember always: sovereignty resides in the people, and every right you defended lives on in how you serve your community.',
      ),
      DungeonStoryLine(
        speakerId: 'lolo_amado',
        text:
            'The Saligang Tala is whole again—from the coastal barangay to the 1987 Constitution. Well done, Sovereign Chronicler!',
      ),
      DungeonStoryLine(
        speakerId: 'umalo',
        text:
            'Chirp! Our lantern burns brighter than ever! The campus library awaits whenever you wish to revisit any era!',
      ),
    ],
  ),
};

DungeonStorySceneSpec? storySceneById(String? id) =>
    id == null ? null : kDungeonStoryScenes[id];

// ═══════════════════════════════════════════════════════════════════════════
//  CINEMATIC CUTSCENE & PORTRAIT DIALOGUE OVERLAY WIDGET
// ═══════════════════════════════════════════════════════════════════════════

class DungeonStoryOverlayModal extends StatefulWidget {
  final DungeonStorySceneSpec scene;
  final VoidCallback onComplete;
  final String? heroNickname;

  const DungeonStoryOverlayModal({
    super.key,
    required this.scene,
    required this.onComplete,
    this.heroNickname,
  });

  @override
  State<DungeonStoryOverlayModal> createState() =>
      _DungeonStoryOverlayModalState();
}

class _DungeonStoryOverlayModalState extends State<DungeonStoryOverlayModal> {
  int _lineIndex = 0;
  bool _inChoice = false;
  ({String speakerId, String text})? _choiceResponse;

  @override
  void didUpdateWidget(covariant DungeonStoryOverlayModal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scene.id != widget.scene.id) {
      _lineIndex = 0;
      _inChoice = false;
      _choiceResponse = null;
    }
  }

  void _advance() {
    if (_choiceResponse != null) {
      widget.onComplete();
      return;
    }
    if (_inChoice) return;
    if (_lineIndex + 1 < widget.scene.lines.length) {
      setState(() => _lineIndex++);
    } else if (widget.scene.choice != null) {
      setState(() => _inChoice = true);
    } else {
      widget.onComplete();
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeLine = _choiceResponse != null
        ? DungeonStoryLine(
            speakerId: _choiceResponse!.speakerId,
            text: _choiceResponse!.text,
            alignRight: true,
          )
        : widget.scene.lines[_lineIndex.clamp(0, widget.scene.lines.length - 1)];
    final speaker = kDungeonStorySpeakers[activeLine.speakerId] ??
        kDungeonStorySpeakers['lolo_amado']!;

    return Material(
      color: SpriteCastPalette.ink.withValues(alpha: 0.84),
      child: SafeArea(
        child: Stack(
          children: [
            // Top cinematic chapter header
            Positioned(
              top: 12,
              left: 16,
              right: 16,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.scene.chapterTag,
                          style: TextStyle(
                            color: speaker.accentColor,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                          ),
                        ),
                        Text(
                          widget.scene.title,
                          style: const TextStyle(
                            color: Color(0xFFFEE761),
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: widget.onComplete,
                    child: const Text(
                      'SKIP ⏭',
                      style: TextStyle(
                        color: Color(0xFF8B9BB4),
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Bottom visual-novel / RPG dialogue card with Character Portrait (height-guarded for short landscape phones!)
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                constraints: BoxConstraints(
                  maxWidth: 640,
                  maxHeight: MediaQuery.sizeOf(context).height * 0.68,
                ),
                margin: const EdgeInsets.fromLTRB(14, 58, 14, 14),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xF0171B2E),
                  border: Border.all(color: speaker.accentColor, width: 2.0),
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0xAA000000),
                      blurRadius: 16,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: SingleChildScrollView(
                  child: _inChoice && _choiceResponse == null
                      ? _buildChoiceBody(widget.scene.choice!)
                      : _buildDialogueBody(speaker, activeLine),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDialogueBody(
    DungeonStorySpeaker speaker,
    DungeonStoryLine line,
  ) {
    final portraitWidget = _StoryPortraitBox(speaker: speaker);
    final isLast = _choiceResponse != null ||
        (_lineIndex + 1 >= widget.scene.lines.length &&
            widget.scene.choice == null);

    final displayName = (speaker.id == 'hero' &&
            widget.heroNickname != null &&
            widget.heroNickname!.trim().isNotEmpty)
        ? '${widget.heroNickname!.trim()} (Chronicler)'
        : speaker.name;

    final textColumn = Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  displayName.toUpperCase(),
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: speaker.accentColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  speaker.title,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    color: Color(0xFF8B9BB4),
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            line.text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.5,
              height: 1.42,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _choiceResponse != null
                    ? 'CHRONICLE LOGGED'
                    : 'LINE ${_lineIndex + 1}/${widget.scene.lines.length}',
                style: const TextStyle(
                  color: Color(0xFF5A6988),
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: speaker.accentColor,
                  foregroundColor: SpriteCastPalette.ink,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                ),
                onPressed: _advance,
                child: Text(
                  isLast ? 'BEGIN ▸' : 'NEXT ▸',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: line.alignRight
          ? <Widget>[textColumn, const SizedBox(width: 12), portraitWidget]
          : <Widget>[portraitWidget, const SizedBox(width: 12), textColumn],
    );
  }

  Widget _buildChoiceBody(DungeonStoryChoice choice) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          choice.prompt.toUpperCase(),
          style: const TextStyle(
            color: Color(0xFFFEE761),
            fontSize: 11.5,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 8),
        ...choice.options.map((opt) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFF2CE8F5), width: 1.4),
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
                onPressed: () {
                  setState(() {
                    _choiceResponse = (
                      speakerId: opt.responseSpeakerId,
                      text: opt.responseText,
                    );
                  });
                },
                child: Text(
                  opt.label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _StoryPortraitBox extends StatelessWidget {
  final DungeonStorySpeaker speaker;
  const _StoryPortraitBox({required this.speaker});

  @override
  Widget build(BuildContext context) {
    final img = speaker.portraitSheetKey != null
        ? DungeonPixelfxSheetCache.instance.getImage(speaker.portraitSheetKey!)
        : null;

    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        color: SpriteCastPalette.ink,
        border: Border.all(color: speaker.accentColor, width: 1.8),
        borderRadius: BorderRadius.circular(8),
      ),
      clipBehavior: Clip.antiAlias,
      child: img != null
          ? CustomPaint(
              painter: _RawImagePortraitPainter(img),
            )
          : Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    speaker.id == 'hero'
                        ? Icons.shield_rounded
                        : (speaker.id == 'umalo'
                            ? Icons.wb_incandescent_rounded
                            : Icons.auto_stories_rounded),
                    color: speaker.accentColor,
                    size: 28,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    speaker.name.split(' ').first.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: speaker.accentColor,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _RawImagePortraitPainter extends CustomPainter {
  final ui.Image image;
  const _RawImagePortraitPainter(this.image);

  @override
  void paint(Canvas canvas, Size size) {
    final src = Rect.fromLTWH(
      0,
      0,
      image.width.toDouble(),
      image.height.toDouble(),
    );
    final dst = Offset.zero & size;
    canvas.drawImageRect(
      image,
      src,
      dst,
      Paint()..filterQuality = FilterQuality.none,
    );
  }

  @override
  bool shouldRepaint(covariant _RawImagePortraitPainter oldDelegate) =>
      oldDelegate.image != image;
}

// ═══════════════════════════════════════════════════════════════════════════
//  CHRONICLE STORY JOURNAL VIEW (TIMELINE, CAST BIOS & STORY BEATS)
// ═══════════════════════════════════════════════════════════════════════════

class DungeonStoryJournalView extends StatelessWidget {
  final DungeonProgressSave progress;
  final int currentActNumber;

  const DungeonStoryJournalView({
    super.key,
    required this.progress,
    required this.currentActNumber,
  });

  @override
  Widget build(BuildContext context) {
    final seenCount = progress.completedStoryBeatIds.length;
    final totalScenes = kDungeonStoryScenes.length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: SpriteCastPalette.ink,
            border: Border.all(color: const Color(0xFFFEAE34), width: 1.4),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              const Icon(Icons.menu_book_rounded, color: Color(0xFFFEE761), size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'CHRONICLE OF THE SEVEN SEALS',
                      style: TextStyle(
                        color: Color(0xFFFEE761),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      'Currently in Act $currentActNumber • $seenCount/$totalScenes Story Chapters Experienced • ${progress.discoveredLoreIds.length} Lore Tablets Read',
                      style: const TextStyle(
                        color: Color(0xFFC0CBDC),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'CAMPAIGN TIMELINE (ACTS I–VII)',
          style: TextStyle(
            color: Color(0xFF2CE8F5),
            fontSize: 10.5,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 6),
        ...kDungeonActWorlds.map((act) {
          final cleared = progress.defeatedBossIds.contains(act.bossId);
          final unlocked = act.actNumber == 1 ||
              progress.discoveredChamberIds.contains(act.entryChamberId);
          return Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: SpriteCastPalette.ink.withValues(alpha: 0.78),
              border: Border.all(
                color: cleared
                    ? const Color(0xFF63C74D)
                    : (unlocked ? const Color(0xFF2CE8F5) : const Color(0xFF3A4466)),
              ),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              children: [
                Icon(
                  cleared
                      ? Icons.verified_rounded
                      : (unlocked ? Icons.explore_rounded : Icons.lock_rounded),
                  size: 16,
                  color: cleared
                      ? const Color(0xFF63C74D)
                      : (unlocked ? const Color(0xFFFEE761) : const Color(0xFF5A6988)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ACT ${act.actNumber} (${act.eraYear}): ${act.title}',
                        style: TextStyle(
                          color: unlocked ? Colors.white : const Color(0xFF5A6988),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        cleared
                            ? '✓ ${act.charterSealName} Restored'
                            : (unlocked ? act.subtitle : 'Reach previous Act Boss to unlock'),
                        style: TextStyle(
                          color: cleared
                              ? const Color(0xFF63C74D)
                              : const Color(0xFF8B9BB4),
                          fontSize: 9.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
        const SizedBox(height: 10),
        const Text(
          'KEY CHARACTERS & HISTORICAL FIGURES',
          style: TextStyle(
            color: Color(0xFF2CE8F5),
            fontSize: 10.5,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 6),
        ...kDungeonStorySpeakers.values.map((sp) {
          // Spoiler-gate late-game bosses until the player reaches their Act or defeats them!
          const bossSpeakerActMap = <String, ({int act, String bossId})>{
            'lapu_lapu': (act: 1, bossId: 'boss_datu_makisig'),
            'magellan': (act: 2, bossId: 'boss_valdes'),
            'calderon': (act: 3, bossId: 'boss_calderon'),
            'warden': (act: 4, bossId: 'boss_commonwealth_warden'),
            'shogun_kuroda': (act: 5, bossId: 'boss_imperial_commander'),
            'iron_censor': (act: 6, bossId: 'boss_iron_censor'),
            'sovereign_guardian': (act: 7, bossId: 'boss_sovereign_guardian'),
          };
          final gate = bossSpeakerActMap[sp.id];
          final isRevealed = gate == null ||
              gate.act <= currentActNumber ||
              progress.defeatedBossIds.contains(gate.bossId) ||
              progress.discoveredChamberIds.contains(
                actSpecForNumber(gate.act).entryChamberId,
              );

          if (!isRevealed) {
            return Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: SpriteCastPalette.ink.withValues(alpha: 0.55),
                border: Border.all(color: const Color(0xFF3A4466)),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.help_outline_rounded,
                    color: Color(0xFF5A6988),
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '??? — Act ${gate.act} Historical Challenger',
                          style: const TextStyle(
                            color: Color(0xFF8B9BB4),
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Text(
                          'Advance further through the Seven Eras to reveal this historical figure.',
                          style: TextStyle(
                            color: Color(0xFF5A6988),
                            fontSize: 9.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }

          return Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: SpriteCastPalette.ink.withValues(alpha: 0.72),
              border: Border.all(color: sp.accentColor.withValues(alpha: 0.5)),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _StoryPortraitBox(speaker: sp),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${sp.name} — ${sp.eraLabel}',
                        style: TextStyle(
                          color: sp.accentColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        sp.title,
                        style: const TextStyle(
                          color: Color(0xFFFEE761),
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        sp.bio,
                        style: const TextStyle(
                          color: Color(0xFFC0CBDC),
                          fontSize: 10,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    ),
    );
  }
}
