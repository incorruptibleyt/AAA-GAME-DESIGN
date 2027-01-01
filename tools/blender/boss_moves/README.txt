Build 992 boss moves. Source clips: Higgsfield generate_3d use_case rigging on a boss GLB with
enable_animation + animation_action_id (88 Chest_Pound_Taunt, 127 Charged_Ground_Slam, 102 Sword_Judgment,
125 Charged_Spell_Cast, 129 mage cast, 178 Hit_Reaction, 190 Knock_Down; 128 Heavy_Hammer_Swing dropped:
its deep bow looked like a fall on chibi bodies).
  python retarget.py SRC.glb art/kaykit/characters/Skeleton_Warrior.glb OUT.glb NAME [--mesh]
(bpy 5.3; --mesh also writes the body, for previews: prev.py OUT.glb DIR renders 8 frames with Cycles CPU).
Game side: CharacterVisual.BOSS_MOVES, set_moves(kind) from Enemy.create.

Jan 1 2027 (review of build 1002, fix 3): own moves for four more bosses, same source body and tool
(BM_END=<frame> cuts a long clip short):
  Star Eater  star_cast 132 mage_soell_cast_3, star_summon 126 Charged_Spell_Cast_1, star_flinch 172 Electrocution_Reaction (to frame 30), star_fall 181 Electrocuted_Fall
  Archivist   lore_cast 136 mage_soell_cast_7, lore_summon 137 mage_soell_cast_8, lore_flinch 179 Hit_Reaction_1, lore_fall 185 Shot_and_Slow_Fall_Backward
  Pharaoh     sand_cast 133 mage_soell_cast_4, sand_summon 135 mage_soell_cast_6, sand_flinch 175 Face_Punch_Reaction_1 (to 40), sand_fall 189 dying_backwards
  Sporemother spore_cast 131 mage_soell_cast_2, spore_summon 134 mage_soell_cast_5 (to 75), spore_flinch 177 Gunshot_Reaction (to 30), spore_fall 188 Fall_Dead_from_Abdominal_Injury
