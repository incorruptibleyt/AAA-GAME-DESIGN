Build 992 boss moves. Source clips: Higgsfield generate_3d use_case rigging on a boss GLB with
enable_animation + animation_action_id (88 Chest_Pound_Taunt, 127 Charged_Ground_Slam, 102 Sword_Judgment,
125 Charged_Spell_Cast, 129 mage cast, 178 Hit_Reaction, 190 Knock_Down; 128 Heavy_Hammer_Swing dropped:
its deep bow looked like a fall on chibi bodies).
  python retarget.py SRC.glb art/kaykit/characters/Skeleton_Warrior.glb OUT.glb NAME [--mesh]
(bpy 5.3; --mesh also writes the body, for previews: prev.py OUT.glb DIR renders 8 frames with Cycles CPU).
Game side: CharacterVisual.BOSS_MOVES, set_moves(kind) from Enemy.create.
