# Music

Bone Chain's own soundtrack (version 136): one Bone Chain tune played as a spooky music box,
arranged differently for the title, each crypt and the boss. Written as code in
`tools/music/score.py` and rendered with FluidSynth and the FluidR3 GM soundfont (MIT licence,
by Frank Wen), so there is nothing to credit beyond that.

| File | What |
|---|---|
| bc_title.ogg | Title theme: music box and harp, slow and gentle |
| bc_crypt.ogg | Bone Crypt: celesta tune, plucked strings, harp, bassoon, tiptoe shaker |
| bc_ice.ogg | Frozen crypt: slower, celesta and vibraphone, halo pad, triangle |
| bc_ember.ogg | Ember crypt: faster and lower, marimba tune, plucked strings, low toms |
| bc_drowned.ogg | Drowned Vault: slowest, vibraphone, choir pad, glassy bells |
| bc_grotto.ogg | Glowcap Grotto: kalimba tune with ocarina, marimba, wood blocks |
| bc_tavern.ogg | The Bone Tavern (the menu room): the tune as an inn band plays it, fiddle and tin whistle over accordion, nylon guitar, upright bass, harp and a hand drum |
| bc_boss.ogg | Boss: the tune over war drums, timpani, choir, cellos and brass |
| bc_moon.ogg | Blood Moon event (crypt and title): music box and flute over a choir, cello counter line, heartbeat drum |
| bc_queen.ogg | The Blood Moon Queen: the boss arrangement led by a church organ |
| bc_frost.ogg | Frostfall event (hall and title): glockenspiel and celesta over slow strings, harp, a tuba counter line, sleigh bells |
| bc_krampus.ogg | Krampus: the boss arrangement led by French horns, tubular bells doubling the tune |
| bc_tomb.ogg | Sandfall Tomb (floor 5): shehnai and oboe tune, sitar broken chords, slow strings, clarinet counter line, kalimba, hand drums and tambourine |
| bc_mine.ogg | Amethyst Mine (floor 7): harmonica and banjo tune, nylon guitar broken chords, halo pad, tuba counter line, xylophone, pick clinks and low toms |
| bc_library.ogg | Whispering Library (floor 8): harpsichord and flute tune, harp broken chords, soft voices, cello counter line, vibraphone, a ticking clock |
| bc_foundry.ogg | Clockwork Foundry (floor 9): clavinet and muted trumpet tune, tinkling bell broken chords, sweep pad, trombone counter line, steel drum sparks, a hammer kick, clanks and an anvil-bright triangle |
| bc_abyss.ogg | Starfall Abyss (floor 10): crystal-glass tune with a far-off pan flute, celesta broken chords, new-age pad, French horn counter line, glockenspiel sparks, a deep far boom, star-chime triangle and a soft shaker of star dust |
| bc_lantern.ogg | Lantern Night event (rooftops and title): koto tune with a far shakuhachi, shamisen broken chords, slow strings, a fiddle counter line, glockenspiel, a street drum, small cymbals and wood blocks |
| bc_dragon.ogg | Ninelink, the bone dragon: the boss arrangement led by a fiddle, a shakuhachi doubling the tune, with a lion dance's rolling drum and cymbals |
| bc_*_fight.ogg | Each crypt's fight layer (low strings, cello rhythm, war drums), in sync with its track; the game fades it in while enemies are alive |

Every file is a seamless loop: the piece is rendered twice through and the second pass kept,
so the end's echo flows into the start.

## Build 990: a boss fight for each floor (Higgsfield)

Made on Higgsfield with ElevenLabs Music v2.5 (instrumental, 90 s each), for this game, in each
floor's own instruments. Higgsfield's terms give us the use of what we make there. Each was cut
where it was still at full strength and looped with a 3 s crossfade of its end into its start.

| File | Boss |
|---|---|
| bc_boss_K.ogg | The Skeleton King (Bone Crypt): organ, choir, war drums, brass |
| bc_boss_L.ogg | The Lich (frozen ossuary): celesta, icy strings, choir, timpani |
| bc_boss_C.ogg | The Colossus (Ember crypt): marimba, low toms, brass, war drums |
| bc_boss_S.ogg | The Sporemother (Glowcap Grotto): kalimba, ocarina, wood blocks, drums |
| bc_boss_P.ogg | The Pharaoh (Sandfall Tomb): shehnai, oboe, hand drums, strings |
| bc_boss_T.ogg | The Tidecaller (Drowned Vault): vibraphone, choir, glassy bells, timpani |
| bc_boss_M.ogg | The Crystal Tyrant (Amethyst Mine): harmonica, banjo, xylophone, tuba, pick clinks |
| bc_boss_B.ogg | The Archivist (Whispering Library): harpsichord, flute, harp, cello, ticking clock |
| bc_boss_F.ogg | The Forgemaster (Clockwork Foundry): clavinet, muted trumpet, trombone, anvils, steam |
| bc_boss_A.ogg | The Star Eater (Starfall Abyss): crystal glass, celesta, French horns, choir, deep booms |

bc_boss.ogg stays for any boss without its own.

## Jan 2027 (fix 4 of the Jan 1 review): the floors, the title and the tavern (Higgsfield)

Made on Higgsfield with ElevenLabs Music v2.5 (instrumental, 90 s each), for this game, in each
floor's own instruments. Higgsfield's terms give us the use of what we make there. Each floor
track was split with Demucs (htdemucs, MIT licence) into its drums and the rest: bc_<floor>.ogg is
the rest (the calm layer) and bc_<floor>_fight.ogg the drums (the fight layer). Each was looped
where its end sounds most like its start (tools/audio/higgsfield/floor_loop.py).

| File | Place | Instruments |
|---|---|---|
| bc_crypt | Bone Crypt | pipe organ, music box, plucked cello, hummed choir, drum kit |
| bc_ice | Frozen Ossuary | celesta, glass harmonica, icy strings, choir, brushed kit |
| bc_ember | Ember Catacomb | marimba, brass, low strings, toms, taiko |
| bc_drowned | Drowned Vault | vibraphone, glassy bells, choir, deep strings, rolling kit |
| bc_grotto | Glowcap Grotto | kalimba, ocarina, plucked strings, wood blocks, hand drums |
| bc_tomb | Sandfall Tomb | shehnai, oboe, strings, harp, darbuka, tambourine |
| bc_mine | Amethyst Mine | harmonica, banjo, guitar, tuba, xylophone, pick clinks |
| bc_library | Whispering Library | harpsichord, flute, harp, cello, ticking clock, drums |
| bc_foundry | Clockwork Foundry | clavinet, muted trumpet, trombone, bells, anvils, steam |
| bc_abyss | Starfall Abyss | crystal glass, celesta, pad, pan flute, French horn, heavy kit |
| bc_title | Title screen | orchestra, pipe organ, choir, brass, war drums, music box |
| bc_tavern | The Bone Tavern | fiddle, tin whistle, accordion, nylon guitar, upright bass, bodhran |

bc_moon, bc_frost, bc_lantern (the event halls) are still the earlier tracks below.
