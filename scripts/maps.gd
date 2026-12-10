class_name Maps
extends RefCounted
## 由 tools/gen_maps.py 生成，请勿手改（改 gen_maps.py 后重新运行）。

const ALL := {
 "village": {
  "id": "village",
  "name": "桃园村",
  "start": [
   13,
   9
  ],
  "rows": [
   "TTTTTTTTTTTTT==TTTTTTTTTTTTTTTTTTTTTTTTT",
   "T..*.........==........................T",
   "T...*....*...==..................*.....T",
   "T.........t*.==.t.......*...........*..T",
   "T.*....*.....==..............t......t..T",
   "T...........t==.........t......*...t...T",
   "T*...*.......==...........t........*.*.T",
   "T....==......==.....==.................T",
   "T....==....t.==.....==.................T",
   "T.t..==..t...==.....==......*........*.T",
   "T....==......==.**..==.......*.........T",
   "T..t.================================..T",
   "T....=================.........=.......T",
   "T.......*....==..*.......*.....=.......T",
   "T..p.*...p...============*...*.=.......T",
   "T..*FFFFF....==...*............=*....t.T",
   "T...FFFFF======..........t..*..=.....t.T",
   "T...FFFFF....==..t.............=.......T",
   "T..p*....p...==.............*..=.......T",
   "T.*.......*..==*.......t......t=.......T",
   "T....=.......==.....t..........=.....t*T",
   "T....=.......==................=.......T",
   "T....=.......==*........*......=.......T",
   "T....=......*==................=.......T",
   "T*...==========...........*............T",
   "T..........*.==...................*....T",
   "T............==.......t..........t.....T",
   "T.....*..t...==..*..........*...*..*...T",
   "T...........*...........t..............T",
   "TTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTT"
  ],
  "houses": [
   {
    "img": "house_l_teal",
    "tx": 3,
    "ty": 2,
    "w": 6,
    "action": "elder_house"
   },
   {
    "img": "house_s_brown",
    "tx": 19,
    "ty": 2,
    "w": 4,
    "action": "shop"
   },
   {
    "img": "house_s_teal",
    "tx": 22,
    "ty": 9,
    "w": 4,
    "action": "villager_house"
   }
  ],
  "npcs": [
   {
    "id": "elder",
    "kind": "elder",
    "sheet": "character_17_24",
    "idx": 3,
    "x": 8,
    "y": 8,
    "dir": 1
   },
   {
    "id": "zhangfei",
    "kind": "zhangfei",
    "sheet": "character_1_8",
    "idx": 7,
    "x": 17,
    "y": 9,
    "dir": 1
   },
   {
    "id": "guanyu",
    "kind": "guanyu",
    "sheet": "character_9_16",
    "idx": 7,
    "x": 9,
    "y": 13,
    "dir": 2
   },
   {
    "id": "shopkeeper",
    "kind": "shopkeeper",
    "sheet": "character_25_32",
    "idx": 0,
    "x": 18,
    "y": 8,
    "dir": 2
   },
   {
    "id": "healer",
    "kind": "healer",
    "sheet": "character_9_16",
    "idx": 3,
    "x": 19,
    "y": 17,
    "dir": 0
   },
   {
    "id": "guard",
    "kind": "guard",
    "sheet": "character_9_16",
    "idx": 0,
    "x": 15,
    "y": 2,
    "dir": 1
   },
   {
    "id": "vil1",
    "kind": "villager_1",
    "sheet": "character_25_32",
    "idx": 4,
    "x": 10,
    "y": 9,
    "dir": 0
   },
   {
    "id": "vil2",
    "kind": "villager_2",
    "sheet": "character_25_32",
    "idx": 5,
    "x": 16,
    "y": 12,
    "dir": 1
   },
   {
    "id": "vil3",
    "kind": "villager_3",
    "sheet": "character_17_24",
    "idx": 1,
    "x": 23,
    "y": 16,
    "dir": 1
   },
   {
    "id": "vil4",
    "kind": "villager_4",
    "sheet": "character_17_24",
    "idx": 5,
    "x": 12,
    "y": 6,
    "dir": 2
   },
   {
    "id": "grain_officer",
    "kind": "grain_officer",
    "sheet": "character_25_32",
    "idx": 2,
    "x": 29,
    "y": 14,
    "dir": 0
   }
  ],
  "chests": [
   {
    "id": "v_c1",
    "x": 32,
    "y": 22,
    "item": "ration",
    "n": 1,
    "gold": 20
   },
   {
    "id": "v_c2",
    "x": 8,
    "y": 26,
    "item": "wine",
    "n": 1,
    "gold": 0
   }
  ],
  "props": [
   {
    "img": "altar",
    "x": 6,
    "y": 16,
    "frames": 1,
    "fw": 48,
    "fh": 48
   },
   {
    "img": "sunnyside_crate",
    "x": 34,
    "y": 15,
    "frames": 1,
    "fw": 32,
    "fh": 32
   },
   {
    "img": "sunnyside_pot_jar",
    "x": 34,
    "y": 19,
    "frames": 1,
    "fw": 32,
    "fh": 32
   }
  ],
  "events": [
   {
    "type": "warp",
    "x": 13,
    "y": 0,
    "to": "field",
    "tx": 17,
    "ty": 24,
    "dir": 3,
    "need": "oath",
    "deny": "gate_deny"
   },
   {
    "type": "warp",
    "x": 14,
    "y": 0,
    "to": "field",
    "tx": 17,
    "ty": 24,
    "dir": 3,
    "need": "oath",
    "deny": "gate_deny"
   },
   {
    "type": "altar",
    "x": 6,
    "y": 16
   },
   {
    "type": "story",
    "id": "v_refugee",
    "x": 8,
    "y": 23
   },
   {
    "type": "story",
    "id": "v_grain",
    "x": 35,
    "y": 21
   }
  ],
  "enc": [],
  "enc_rate": 0.0
 },
 "field": {
  "id": "field",
  "name": "黄巾野",
  "start": [
   17,
   22
  ],
  "rows": [
   "TTTTTTTTTTTTTTTTT-TTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTT",
   "TTTTTTTTTTTTTTTTT-TTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTT",
   "TT...*..........T-T..*.*..*.............*.......*.TT",
   "TTTTTTTTTTTTTTTTT-TTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTT",
   "TTTTTTTTTTTTTTTTT-TTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTT",
   "TTTTTTTTTTTTTTTTT-TTTTTTTTTTT-TTTTTTTTTTTTTTTTTTTTTT",
   "TT...............--...\"\"\"\"\"\"\"-\"..................*TT",
   "TT......*..*t...*--*..\"\"\"\"\"\"\"-\"...........*.......TT",
   "TT.t..-..........--...\"\"\"\"\"\"\"-\"...........*.**....TT",
   "TT....-.\"\"\"\"\"....--.....\"\"\"\"\"-....*.........*.**..TT",
   "TT*...-\"\"\"\"\"\"\"...-------------....................TT",
   "TT....-\"\"\"\"\"\"\"...--......*...-....................TT",
   "TT.t..-\"\".\"\"\"\"..*--..........-..t.*.......t.......TT",
   "TT..*.-t\"\"\"\"\".t..--...\"\".....-........*...........TT",
   "TT....-..........--.\"\"\"\"\"....-....*..............tTT",
   "TT....-------------..\"\"\"...*.-.....*.........*....TT",
   "TT......\"\"\"......--......\"\"\"\"-..*...........*.....TT",
   "TT..*\"\"\"\"\"\"\"..t..--.....\"\"\"\"\"-\"..t....*........t..TT",
   "TT..\"\"\"\"\"\"\"\"\"....--..t..\".\"t\"-\"\"..................TT",
   "TT..\"\"\".\"\"\"\"\"*...--...*\"\".\".\"-.\"............*.....TT",
   "TT..\"\"\"\"\"\"\"\"\"\"...--....\".\"\"\"\"-\"*........-.........TT",
   "TT...\"\"\"\"\"\"\"\"\"\"..--.....*\"\"\"\"\"\".........-........*TT",
   "TT....\"\"\"\"\"\"\"\"...--......\"\"*\"\"..........-.........TT",
   "TT.......*....*..--..*..................-.t.......TT",
   "TT...............--...................*.-.*....*..TT",
   "TT...............--.................\"\"\"\"-.......t.TT",
   "TT.........t.....--........t.......\"*\"\"\"-\".....*.*TT",
   "TT...............--...............\"\"\"\"\"\"-\"\".......TT",
   "TT...t...........--...............\".\"\"..-\"\".......TT",
   "TT...............--...............\"\"\"\"\"\"-\"\".......TT",
   "TT......t........--............*.t.\"\"\"\"\"-\"....*...TT",
   "TT...............--........*...t....\"\"\"\"-.........TT",
   "TT.....*---------------------------------..*....*.TT",
   "TT......*\"\"\"\"\"\"..--.....................*.......*.TT",
   "TTt.....\"\"..\"\"\"\"\"--......*...\"\"\"\"**...............TT",
   "TTt.*...\"\"\"\"\"\"\"\"\"--........\"\"\"\"\"*\"................TT",
   "TT......\"\"\"\"\"\"\"\"\"--........\"\"\"\"\"\"\"..*..........t..TT",
   "TT....*.*\".\"\"\"\"..--.*.*....\"\"\"\"\"\"\"..*....*........TT",
   "TTTTTTTTTTTTTTTTT--TTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTT",
   "TTTTTTTTTTTTTTTTT--TTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTT"
  ],
  "houses": [],
  "npcs": [
   {
    "id": "f_s1",
    "kind": "trainer",
    "name": "黄巾哨兵",
    "sheet": "character_9_16",
    "idx": 4,
    "x": 13,
    "y": 15,
    "dir": 2,
    "trainer": {
     "team": [
      [
       "yt_soldier",
       4
      ],
      [
       "yt_archer",
       4
      ]
     ],
     "sight": 4,
     "intro": "黄巾哨兵：站住！这里是黄天的地盘！"
    }
   },
   {
    "id": "f_s2",
    "kind": "trainer",
    "name": "黄巾哨兵",
    "sheet": "character_9_16",
    "idx": 4,
    "x": 23,
    "y": 10,
    "dir": 1,
    "trainer": {
     "team": [
      [
       "yt_rider",
       5
      ],
      [
       "yt_mage",
       5
      ]
     ],
     "sight": 4,
     "intro": "黄巾哨兵：官军的探子？拿下！"
    }
   },
   {
    "id": "f_boss",
    "kind": "boss1",
    "name": "程远志",
    "sheet": "character_17_24",
    "idx": 7,
    "x": 17,
    "y": 3,
    "dir": 0,
    "trainer": {
     "team": [
      [
       "yt_soldier",
       6
      ],
      [
       "boss_cheng",
       7
      ]
     ],
     "sight": 3,
     "intro": "cheng_intro",
     "boss": true,
     "vanish": true
    }
   },
   {
    "id": "f_s3",
    "kind": "trainer",
    "name": "黄巾游骑",
    "sheet": "character_9_16",
    "idx": 4,
    "x": 36,
    "y": 32,
    "dir": 1,
    "trainer": {
     "team": [
      [
       "yt_rider",
       7
      ],
      [
       "yt_archer",
       7
      ]
     ],
     "sight": 4,
     "intro": "黄巾游骑：这一带的粮道，已经归黄天管了！"
    }
   }
  ],
  "chests": [
   {
    "id": "f_c1",
    "x": 4,
    "y": 21,
    "item": "wine",
    "n": 2,
    "gold": 0
   },
   {
    "id": "f_c2",
    "x": 31,
    "y": 8,
    "item": "ration",
    "n": 1,
    "gold": 30
   },
   {
    "id": "f_c3",
    "x": 7,
    "y": 7,
    "item": "armor",
    "n": 1,
    "gold": 0
   },
   {
    "id": "f_c4",
    "x": 44,
    "y": 35,
    "item": "charm",
    "n": 1,
    "gold": 80
   },
   {
    "id": "f_c5",
    "x": 10,
    "y": 35,
    "item": "wine",
    "n": 2,
    "gold": 0
   }
  ],
  "props": [
   {
    "img": "bonfire",
    "x": 15,
    "y": 22,
    "frames": 4,
    "fw": 32,
    "fh": 32
   },
   {
    "img": "bonfire",
    "x": 20,
    "y": 8,
    "frames": 4,
    "fw": 32,
    "fh": 32
   },
   {
    "img": "sunnyside_ore_blue",
    "x": 2,
    "y": 6,
    "frames": 1,
    "fw": 32,
    "fh": 32
   },
   {
    "img": "sunnyside_ore_stone",
    "x": 33,
    "y": 6,
    "frames": 1,
    "fw": 32,
    "fh": 32
   },
   {
    "img": "sunnyside_ore_orange",
    "x": 2,
    "y": 11,
    "frames": 1,
    "fw": 32,
    "fh": 32
   },
   {
    "img": "sunnyside_ore_blue_small",
    "x": 33,
    "y": 13,
    "frames": 1,
    "fw": 32,
    "fh": 32
   },
   {
    "img": "sunnyside_ore_stone_small",
    "x": 2,
    "y": 16,
    "frames": 1,
    "fw": 32,
    "fh": 32
   },
   {
    "img": "sunnyside_ore_orange_small",
    "x": 33,
    "y": 20,
    "frames": 1,
    "fw": 32,
    "fh": 32
   },
   {
    "img": "bonfire",
    "x": 40,
    "y": 30,
    "frames": 4,
    "fw": 32,
    "fh": 32
   },
   {
    "img": "sunnyside_ore_blue",
    "x": 46,
    "y": 12,
    "frames": 1,
    "fw": 32,
    "fh": 32
   },
   {
    "img": "sunnyside_ore_stone_small",
    "x": 46,
    "y": 24,
    "frames": 1,
    "fw": 32,
    "fh": 32
   },
   {
    "img": "sunnyside_ore_orange",
    "x": 4,
    "y": 30,
    "frames": 1,
    "fw": 32,
    "fh": 32
   }
  ],
  "events": [
   {
    "type": "warp",
    "x": 17,
    "y": 39,
    "to": "village",
    "tx": 13,
    "ty": 2,
    "dir": 0
   },
   {
    "type": "warp",
    "x": 18,
    "y": 39,
    "to": "village",
    "tx": 14,
    "ty": 2,
    "dir": 0
   },
   {
    "type": "warp",
    "x": 17,
    "y": 0,
    "to": "camp",
    "tx": 11,
    "ty": 18,
    "dir": 3
   },
   {
    "type": "bonfire",
    "x": 15,
    "y": 22
   },
   {
    "type": "bonfire",
    "x": 20,
    "y": 8
   },
   {
    "type": "bonfire",
    "x": 40,
    "y": 30
   },
   {
    "type": "story",
    "id": "f_refugee",
    "x": 12,
    "y": 34
   },
   {
    "type": "story",
    "id": "f_camp_ruin",
    "x": 34,
    "y": 34
   }
  ],
  "enc": [
   [
    "yt_soldier",
    3,
    5,
    40
   ],
   [
    "yt_archer",
    3,
    5,
    25
   ],
   [
    "yt_rider",
    4,
    6,
    25
   ],
   [
    "yt_mage",
    4,
    6,
    10
   ]
  ],
  "enc_rate": 0.13
 },
 "camp": {
  "id": "camp",
  "name": "黄巾大营",
  "start": [
   11,
   17
  ],
  "rows": [
   "WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW",
   "WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW",
   "T..........--*....................*T",
   "T.........*--......................T",
   "T..........--..................*...T",
   "T...*......--....*.................T",
   "T..........--.........*............T",
   "TWWWWWWWFFF--FFFWWWWWWWWWWWWWWWWWWWT",
   "T*....FFFFF--FFFFF.................T",
   "T.t\"\"\"FFFFF--FFFFF\"\"\"t...........t.T",
   "T..\"\"\"FFFFF--FFFFF\"\"\".......-......T",
   "T..\"\".FFFFF--FFFFF\"\"\".......-..*...T",
   "T.....FFFFF--FFFFF..........-......T",
   "T..*\"\"\"....--....\"\"\"........-......T",
   "T*.\"\"\"\"\"...--...\"\"\"\"\".......-..*...T",
   "T..\"\"\"\"\"...--...\"\"\"\"\"..*....-......T",
   "T..\"\"\".....--....\"-----------......T",
   "T.t.\"\"\"....--....\"\"\".t......-....t.T",
   "T........*.--...............-..\"\"\".T",
   "T..........--...............-.\"\"\".\"T",
   "T..........--......*........-.\"\"\"\"\"T",
   "T..........--..........*....-.\"\"\"\"\"T",
   "T..........--...............-..\"\"..T",
   "T.*........--...............-......T",
   "T..........------------------......T",
   "T..........--..*..............**.t*T",
   "T..........--.....t.*..\"\"\".........T",
   "T.*....*...--.........\"\"\"\"\".....*..T",
   "T..........--...........\"\"..*......T",
   "TTTTTTTTTTT--TTTTTTTTTTTTTTTTTTTTTTT"
  ],
  "houses": [
   {
    "img": "house_l_teal",
    "tx": 9,
    "ty": 2,
    "w": 6,
    "action": "tent"
   }
  ],
  "npcs": [
   {
    "id": "c_s1",
    "kind": "trainer",
    "name": "黄巾亲兵",
    "sheet": "character_9_16",
    "idx": 4,
    "x": 8,
    "y": 14,
    "dir": 2,
    "trainer": {
     "team": [
      [
       "ghost_soldier",
       7
      ],
      [
       "ghost_archer",
       7
      ]
     ],
     "sight": 3,
     "intro": "黄巾亲兵：擅闯大营，格杀勿论！"
    }
   },
   {
    "id": "c_s2",
    "kind": "trainer",
    "name": "黄巾亲兵",
    "sheet": "character_9_16",
    "idx": 4,
    "x": 15,
    "y": 10,
    "dir": 1,
    "trainer": {
     "team": [
      [
       "yt_mage",
       7
      ],
      [
       "ghost_mage",
       8
      ]
     ],
     "sight": 3,
     "intro": "黄巾亲兵：大贤良师在此，岂容你放肆！"
    }
   },
   {
    "id": "c_boss",
    "kind": "boss_final",
    "name": "张角",
    "sheet": "character_25_32",
    "idx": 6,
    "x": 11,
    "y": 8,
    "dir": 0,
    "trainer": {
     "team": [
      [
       "yt_mage",
       8
      ],
      [
       "boss_zhang",
       10
      ]
     ],
     "sight": 2,
     "intro": "zhang_intro",
     "boss": true
    }
   },
   {
    "id": "c_s3",
    "kind": "trainer",
    "name": "黄巾辎重兵",
    "sheet": "character_9_16",
    "idx": 4,
    "x": 28,
    "y": 20,
    "dir": 1,
    "trainer": {
     "team": [
      [
       "ghost_soldier",
       8
      ],
      [
       "yt_mage",
       8
      ]
     ],
     "sight": 3,
     "intro": "黄巾辎重兵：这些粮都是我们的！"
    }
   }
  ],
  "chests": [
   {
    "id": "c_c1",
    "x": 3,
    "y": 9,
    "item": "charm",
    "n": 1,
    "gold": 0
   },
   {
    "id": "c_c2",
    "x": 20,
    "y": 9,
    "item": "axe",
    "n": 1,
    "gold": 50
   },
   {
    "id": "c_c3",
    "x": 30,
    "y": 26,
    "item": "book",
    "n": 1,
    "gold": 0
   }
  ],
  "props": [
   {
    "img": "bonfire",
    "x": 9,
    "y": 18,
    "frames": 4,
    "fw": 32,
    "fh": 32
   },
   {
    "img": "sunnyside_ore_orange",
    "x": 2,
    "y": 3,
    "frames": 1,
    "fw": 32,
    "fh": 32
   },
   {
    "img": "sunnyside_ore_stone",
    "x": 21,
    "y": 3,
    "frames": 1,
    "fw": 32,
    "fh": 32
   },
   {
    "img": "sunnyside_ore_blue",
    "x": 2,
    "y": 12,
    "frames": 1,
    "fw": 32,
    "fh": 32
   },
   {
    "img": "sunnyside_ore_orange_small",
    "x": 21,
    "y": 12,
    "frames": 1,
    "fw": 32,
    "fh": 32
   },
   {
    "img": "sunnyside_ore_stone",
    "x": 32,
    "y": 12,
    "frames": 1,
    "fw": 32,
    "fh": 32
   },
   {
    "img": "sunnyside_ore_orange",
    "x": 24,
    "y": 22,
    "frames": 1,
    "fw": 32,
    "fh": 32
   },
   {
    "img": "bonfire",
    "x": 26,
    "y": 18,
    "frames": 4,
    "fw": 32,
    "fh": 32
   },
   {
    "img": "chapter_gate",
    "x": 11,
    "y": 12,
    "frames": 1,
    "fw": 32,
    "fh": 32
   }
  ],
  "events": [
   {
    "type": "warp",
    "x": 11,
    "y": 29,
    "to": "field",
    "tx": 17,
    "ty": 2,
    "dir": 0
   },
   {
    "type": "warp",
    "x": 12,
    "y": 29,
    "to": "field",
    "tx": 17,
    "ty": 2,
    "dir": 0
   },
   {
    "type": "bonfire",
    "x": 9,
    "y": 18
   },
   {
    "type": "bonfire",
    "x": 26,
    "y": 18
   },
   {
    "type": "door",
    "x": 11,
    "y": 12,
    "action": "chapter_gate"
   },
   {
    "type": "story",
    "id": "c_altar",
    "x": 26,
    "y": 14
   },
   {
    "type": "story",
    "id": "c_supply",
    "x": 26,
    "y": 22
   }
  ],
  "enc": [
   [
    "yt_soldier",
    6,
    8,
    20
   ],
   [
    "yt_rider",
    6,
    8,
    15
   ],
   [
    "ghost_soldier",
    6,
    8,
    20
   ],
   [
    "ghost_archer",
    6,
    8,
    15
   ],
   [
    "ghost_mage",
    7,
    9,
    15
   ],
   [
    "yt_mage",
    6,
    8,
    15
   ]
  ],
  "enc_rate": 0.14
 },
 "alliance": {
  "id": "alliance",
  "name": "盟军大营",
  "start": [
   12,
   15
  ],
  "rows": [
   "TTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTT",
   "T......................................T",
   "T...........................*..........T",
   "T......................................T",
   "T......................................T",
   "T.............*.....*..............*...T",
   "T....*-.....--......-..................T",
   "TWWWWWWWWWWFFFFWWWWWWWWWWWWWWWWWWWWWWWWT",
   "T.....-..FFFFFFFFF..-..................T",
   "T..t..-..FFFFFFFFF..-.t............t...T",
   "T.....---FFFFFFFFF---\"\"\"......-........T",
   "T..\"\"\"-..FFFFFFFFF..-\"\"\"\".....-........T",
   "T..\"\"\"-..FFFFFFFFF..-\"\"\"\".....-........T",
   "T.\"\"\"\"-..FFFFFFFFF..-\"\".\".....-..*.....T",
   "T.\"\"\"\"-.....--......-.\"\"......-........T",
   "T..t\"\"-.....--......-.t.......-........T",
   "T...........--............-----........T",
   "T...........--...*............-....t...T",
   "T...........--................-........T",
   "T....*......--................-........T",
   "T...........--............*...-........T",
   "T.....*.....--...............*-........T",
   "T...*.......-------------------..\"\"\"...T",
   "T.*.........--.........*....*...\"\"\"\"\"..T",
   "T...........--....*.............\"\"\"\"\"..T",
   "T.......*...--......*.....*.....\"\"\"t\"..T",
   "T...........--..........t........\"\"\"...T",
   "T...........--........................*T",
   "T.......*...--..........*..............T",
   "TTTTTTTTTTTT--TTTTTTTTTTTTTTTTTTTTTTTTTT"
  ],
  "houses": [
   {
    "img": "house_l_teal",
    "tx": 9,
    "ty": 2,
    "w": 6,
    "action": "alliance_tent"
   }
  ],
  "npcs": [
   {
    "id": "a_s1",
    "kind": "trainer",
    "name": "董卓亲兵",
    "sheet": "character_9_16",
    "idx": 4,
    "x": 7,
    "y": 12,
    "dir": 2,
    "trainer": {
     "team": [
      [
       "allied_archer",
       9
      ],
      [
       "allied_rider",
       9
      ]
     ],
     "sight": 3,
     "intro": "董卓亲兵：盟军走狗，纳命来！"
    }
   },
   {
    "id": "a_boss",
    "kind": "boss_chapter2",
    "name": "吕布",
    "sheet": "character_25_32",
    "idx": 7,
    "x": 12,
    "y": 9,
    "dir": 0,
    "trainer": {
     "team": [
      [
       "boss_lvbu",
       12
      ]
     ],
     "sight": 2,
     "intro": "lvbu_intro",
     "boss": true,
     "vanish": true,
     "mode": "romance"
    }
   },
   {
    "id": "a_envoy",
    "kind": "envoy",
    "sheet": "character_17_24",
    "idx": 3,
    "x": 30,
    "y": 18,
    "dir": 3
   }
  ],
  "chests": [
   {
    "id": "a_c1",
    "x": 3,
    "y": 11,
    "item": "charm",
    "n": 1,
    "gold": 0
   },
   {
    "id": "a_c2",
    "x": 22,
    "y": 14,
    "item": "ration",
    "n": 2,
    "gold": 60
   },
   {
    "id": "a_c3",
    "x": 32,
    "y": 26,
    "item": "book",
    "n": 1,
    "gold": 0
   }
  ],
  "props": [
   {
    "img": "bonfire",
    "x": 9,
    "y": 15,
    "frames": 4,
    "fw": 32,
    "fh": 32
   },
   {
    "img": "bonfire",
    "x": 30,
    "y": 14,
    "frames": 4,
    "fw": 32,
    "fh": 32
   }
  ],
  "events": [
   {
    "type": "warp",
    "x": 12,
    "y": 29,
    "to": "village",
    "tx": 13,
    "ty": 2,
    "dir": 0
   },
   {
    "type": "warp",
    "x": 13,
    "y": 29,
    "to": "village",
    "tx": 14,
    "ty": 2,
    "dir": 0
   },
   {
    "type": "bonfire",
    "x": 9,
    "y": 15
   },
   {
    "type": "bonfire",
    "x": 30,
    "y": 14
   },
   {
    "type": "story",
    "id": "a_lords",
    "x": 28,
    "y": 16
   }
  ],
  "enc": [
   [
    "allied_archer",
    8,
    10,
    50
   ],
   [
    "allied_rider",
    8,
    10,
    50
   ]
  ],
  "enc_rate": 0.1
 }
}
