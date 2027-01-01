# Building large RE Engine / DMC5 gameplay mods: what holds up

"unsure" = my inference or not verified. Nothing here was tested in game.
Not read: https://github.com/Havens-Night/REE-Modding-Wiki (could not be retrieved). Its sister repo REEngine-Modding-Documentation was used instead.
Not found: any public source for a large DMC5 native moveset, playable boss or new weapon; large RE2-4 moveset mods.

## How notable mods are built
- Enhanced V (DMC5, V and familiars): author comments point to edited assets (motfsm2 for animation/speeds, pl0200.rcol for colliders). Another mod's no-knockback change clashed and was fixed in the rcol. https://www.nexusmods.com/devilmaycry5/mods/2071?tab=posts
- Vergil Unbound: a behaviour-tree JSON that the user loads by hand in the Behavior Tree Editor; built on DMC5 patch 6, later patches not guaranteed; needs the full skill list. https://www.nexusmods.com/devilmaycry5/mods/4128
- A V move-adding REFramework mod (v0.4) admits clunky controls, leftover Urizen projectiles and partial clashes with Enhanced V. https://www.nexusmods.com/devilmaycry5/mods/4837
- Co-op Trainer: script plus REFramework, needs plugin version 1.16.0+ and a stated game version; publishes a list of what does not sync. https://www.nexusmods.com/devilmaycry5/mods/353
- SSSiyan trainer: began as a Cheat Engine table; later moved into REFramework and redid its detours to reduce mod conflicts. https://www.nexusmods.com/devilmaycry5/mods/369
- A boss-swap mod installed through Fluffy replaces enemy spawns; it is now labelled broken since the Vergil update. https://www.nexusmods.com/devilmaycry5/mods/68
- SF6 MMDK: Lua edits the loaded game data (actions with frame-ranged keys for motion, hitbox, cancel, VFX, sound) at match start; new moves are clones of real ones; per-character mods are small Lua files on a shared library. https://github.com/alphazolam/MMDK
- MMDK adds motlists and effects at runtime by resource path instead of overwriting the character's files. https://github.com/alphazolam/MMDK
- MH Wilds Moveset Manager: one Lua script plus data files; other mods register with it from their own Lua. https://www.nexusmods.com/monsterhunterwilds/mods/4664

## Moving logic out of script
- Behavior Tree Editor can save and load actions, conditions, transition events and new nodes, with Lua-driven dummies for new behaviour; arrays/lists and object pointers are listed as unsupported fields. It is a Lua script, not part of REFramework. https://github.com/praydog/RE-BHVT-Editor
- Its loader applies saved nodes by array index and overwrites node IDs, arrays and objects; a node-count mismatch only warns. So a saved tree is tied to one vanilla tree and will stomp other edits to it (the second half: unsure). https://github.com/praydog/RE-BHVT-Editor/blob/main/reframework/autorun/node_display.lua
- REE Content Editor reads and writes DMC5 files, stores .user/.pfb/.msg edits as field-level diffs in "bundles", and outputs loose natives or a patch PAK. This is the route for merging with other mods. https://github.com/kagenocookie/REE-Content-Editor
- Same tool: some additions still need runtime hooks; some changes are not detected by partial patching and need full replace; pfb/scn patching depends on stable object names. https://github.com/kagenocookie/REE-Content-Editor
- RCOL request sets (hitboxes, hurtboxes) can be edited visually on the mesh. https://github.com/kagenocookie/REE-Content-Editor/wiki/RCOL-Request-set-colliders
- Custom IDs may need enum injection (plugin, nightly REFramework, plugin version 1.14.0+); its hook can fire too late for initial data setup, and hardcoded enum mappings are not covered. https://github.com/kagenocookie/REE-Enum-Injector
- Heavy or impossible-in-Lua work can go into a native DLL that Lua calls. https://cursey.github.io/reframework-book/api/general/best-practices.html

## Why mods crash, conflict or "work on my machine"
### Versions
- Game updates change files and layout: a Nov 2025 Steam update of DMC5 broke exe byte-patch fixes. https://github.com/sidnei-almeida/dmc5-ultrawide-fix
- Edited .pfb/.user files taken from an older pak than the latest patch can cause an endless loading screen; so can a missing or misspelled referenced asset. https://github.com/Havens-Night/REEngine-Modding-Documentation/wiki/Troubleshooting
- After a game update, Fluffy users must force-uninstall all mods (if installed), verify files, then "Re-read game archives". https://nexusmods.com/devilmaycry5/mods/64
- Newer Lua APIs are missing on old REFramework builds (a DMC5 script requires a build with thread.get_hook_storage). https://www.nexusmods.com/devilmaycry5/mods/5029
- A plugin declares a required REFramework API version and optionally a game name; wrong major or newer minor is refused with a load error. https://github.com/praydog/REFramework/blob/master/src/mods/PluginLoader.cpp

### Files and load order
- Fluffy warns when a mod's files overlap an installed one; it works by invalidating PAK entries and copying loose files, and uninstall restores backups. Its page documents no load-order control. https://nexusmods.com/devilmaycry5/mods/64
- Content Editor's patcher overwrites unknown mod files at the same path. https://github.com/kagenocookie/REE-Content-Editor/wiki/Scene-editing
- Mesh and MDF material names/count must match, including alternate MDFs used in cutscenes. https://github.com/Havens-Night/REEngine-Modding-Documentation/wiki/Troubleshooting

### Hooks and Lua state
- All scripts share one Lua state: keep everything local. https://cursey.github.io/reframework-book/api/general/best-practices.html
- Several callbacks can sit on one method; if any pre-hook returns SKIP_ORIGINAL the original is skipped for everyone. https://github.com/praydog/REFramework/blob/master/src/HookManager.cpp
- get_/set_ methods are often folded into shared native code, so a hook can receive unrelated objects: check the type. https://cursey.github.io/reframework-book/api/general/best-practices.html
- The hook args table is reused after the pre-hook: copy values. Pass pre-to-post data through thread.get_hook_storage(), not globals (hooks may run concurrently and recursively). https://cursey.github.io/reframework-book/api/sdk.html and https://cursey.github.io/reframework-book/api/thread.html
- Per-entity update hooks cost frame time; cache type/method/field lookups. https://cursey.github.io/reframework-book/api/general/best-practices.html
- Script reset removes the script's hooks in current master, but your cleanup goes in re.on_script_reset (on_config_save runs first). Changes written into game objects will presumably persist unless you restore them (unsure). https://github.com/praydog/REFramework/blob/master/src/mods/ScriptRunner.cpp

### Time, pause, cutscenes, co-op, saves, language
- Overlays and frame-rate displays (GShade etc.) are named by a DMC5 trainer as causes of crashes or a missing window. https://www.nexusmods.com/devilmaycry5/mods/369
- re.on_frame runs every rendered frame, so frame counting or os.clock() there will likely drift with frame rate, pause, hitstop and slow motion (unsure; no DMC5 source). Engine-phase callbacks exist: re.on_application_entry. https://cursey.github.io/reframework-book/api/re.html
- A delta time is readable from via.Application get_DeltaTime (used in praydog's RE7 utility); check its units in DMC5. https://github.com/praydog/REFramework/blob/master/scripts/utility/RE7.lua
- Scene time scale is via.Scene get/set_TimeScale; tools change it, so read it rather than assume 1.0. https://github.com/alphazolam/EMV-Engine
- Co-op: effects spawned by V (World of V, Summoned Swords, Doppelganger) and some objects do not sync; back up saves for the experimental features. https://www.nexusmods.com/devilmaycry5/mods/353
- A PvP script author believes damage is resolved on the victim's machine, so every player needs the mod (their README says untested). https://github.com/Iksanbro/Dmc-mods
- A boss-control mod is reported to crash with the co-op trainer and to differ by which pak patch files are present (user comments only). https://www.nexusmods.com/devilmaycry5/mods/3319?tab=posts
- Saves: the SSSiyan trainer warns of possible save corruption. https://www.nexusmods.com/devilmaycry5/mods/369
- Language packs: no source found. Custom text likely needs entries for every language in .msg (unsure).

## Good habits seen in the wild
- Log the version at load; version shown in the menu title. https://github.com/Iksanbro/Dmc-mods
- Wrap load, draw, save and reset cleanup in pcall; restore every changed player parameter on disable and reset. https://github.com/Iksanbro/Dmc-mods/blob/claude/dmc5-pvp-multiplayer-mod-c1cpi9/reframework/autorun/DMC5_PvPFix.lua
- Discover methods at startup, report "installed N/M" and an error counter in the menu, offer an "observe only" mode. https://github.com/Iksanbro/Dmc-mods
- Run the logic against a mock of REFramework and the game outside the game. https://github.com/Iksanbro/Dmc-mods/tree/claude/dmc5-pvp-multiplayer-mod-c1cpi9/tests
- Feature and per-character toggles in the menu. https://github.com/alphazolam/MMDK
- Settings in reframework/data JSON, saved on on_config_save; load_file returns nil when missing, so supply defaults. Paths are sandboxed and relative. https://cursey.github.io/reframework-book/api/json.html
- Runtime checks available: reframework:get_game_name(), get_version_major/minor/patch(), get_commit_count(); sdk.get_tdb_version(). https://github.com/praydog/REFramework/blob/master/src/mods/ScriptRunner.cpp
- Package as one Fluffy folder: modinfo.ini (name, version, author, description, screenshot, optional requirement/addonfor), natives/ at exact game paths, reframework/autorun and data. https://github.com/Havens-Night/REEngine-Modding-Documentation/wiki/Packaging-Mods
- For fast iteration, edit the installed files in the game folder (or let Fluffy re-copy them) and reload by restarting the mission; copy changes back. https://www.patreon.com/FluffyQuack/posts/workflows-for-on-45460253
- Permissions: state what others may do with your files and credit asset sources (DMC5 pages commonly forbid reuse, conversion or sale without asking). https://www.nexusmods.com/devilmaycry5/mods/4837

## What the mod page / README should say
- Tested game build and date, and the REFramework build required. https://github.com/sidnei-almeida/dmc5-ultrawide-fix
- Install with exact paths, required DLC/unlocks, controls, known issues, uninstall (including leftover data files). https://www.nexusmods.com/devilmaycry5/mods/5029 and https://github.com/sidnei-almeida/dmc5-ultrawide-fix
- How to verify it loaded: re2_framework_log.txt exists and names dmc5; Insert opens the menu. https://github.com/sidnei-almeida/dmc5-ultrawide-fix
- Named conflicts and what works partially; overlays to disable; save backup advice. https://www.nexusmods.com/devilmaycry5/mods/4837 and https://www.nexusmods.com/devilmaycry5/mods/369

## What a bug report should contain
- re2_framework_log.txt, reframework_crash.dmp after a crash, REFramework version, reproduction steps, expected result, OS/GPU/CPU, Proton if used. https://github.com/praydog/REFramework/blob/master/.github/ISSUE_TEMPLATE/bug_report.md
- The previous session's log survives as re2_framework_log.prev.txt in current builds. https://github.com/praydog/REFramework/blob/master/src/REFramework.cpp
- If the game folder is not writable, logs and data go to %APPDATA%\REFramework\DevilMayCry5\. https://github.com/praydog/REFramework/blob/master/src/REFramework.cpp
- For moveset bugs: character, weapon, move, input device, camera angle. https://www.nexusmods.com/devilmaycry5/mods/5029

## For this mod
1. Check at start: game name, REFramework version/commit, presence of every native file and method you rely on; disable only the affected feature and say so in the menu and log.
2. State the tested DMC5 build; re-extract every shipped .pfb/.user/.rcol/.motfsm2 from the newest pak after any game update.
3. Move static tuning (hitboxes, damage, speeds, transitions) into rcol/user/motfsm2; keep script for input, state and what data cannot express.
4. Build shared data files as Content Editor bundles (field diffs) so merging with Enhanced V and similar is possible.
5. Avoid shipping a runtime-loaded whole behaviour tree; if you must edit trees in script, find nodes by name/ID, verify them, and change only what you need (unsure, based on the index-based loader).
6. Put every hook in pcall, check `this` is your V, prefer post-hooks over SKIP_ORIGINAL, and use hook storage.
7. Time everything from game time or motion frames, then test at 30/60/120/unlocked, through pause, hitstop, slow motion, cutscene skip, death, retry and character switch.
8. Restore all altered game state on reset, disable, mission exit; test Reset Scripts while mounted or transformed.
9. Decide co-op support and say it; assume V-side spawns will not sync.
10. One "bug report" section listing log, crash dump, prev log, REFramework version, other mods, mission, move and input; have the script log its own version and enabled features at load.
