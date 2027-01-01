# RE Engine asset tooling for DMC5

Desk research from docs and source code. Nothing was run or tested in game. "unsure" = inference or not shown by a source.

URL shorthand (append the path after the shorthand):
- CE = https://github.com/kagenocookie/REE-Content-Editor
- CEW = https://github.com/kagenocookie/REE-Content-Editor/wiki
- LIB = https://github.com/kagenocookie/RE-Engine-Lib/blob/master/REE-Lib
- EMV = https://github.com/alphazolam/EMV-Engine/blob/master
- REF = https://github.com/praydog/REFramework/blob/master
- LIST = https://github.com/Ekey/REE.PAK.Tool/blob/main/Projects/DMC5_STM_Release.list

## Versions and paths
- LIST confirms for DMC5: pfb.16, scn.19, user.2, mesh.1808282334, mdf2.10, tex.11, motlist.85, mot.65, motbank.1, chain.21, rcol.10, efx.1769672. Also motfsm2.31, fsmv2.30, bhvt.30, jcns.11, fbxskel.3, jmap.10, uvar.2, clip.27, tml.27. (LIST)
- LIST has no .gpuc, .clsp or .chain2 entries, so DMC5 has no GPU-cloth or collision-preset assets to copy. (LIST)
- Paths are `natives/x64/...`. Paths stored inside files omit `natives/x64/` and the version suffix. (CE/blob/master/docs/File-System.md)
- The Havens wiki now lives at https://github.com/Havens-Night/REEngine-Modding-Documentation (the REE-Modding-Wiki URL could not be cloned). It is general, mostly mesh/texture, little DMC5 depth.

## Tools
- REE Content Editor (CE): the main recommendation. Lists DMC5 as supported. Reads PAKs directly; read/write for pfb, scn, user, mdf2, efx, motlist, motbank, motfsm2/bhvt, rcol, chain, clip, uvar; 3D scene and animation preview; glTF/FBX import/export. Very actively developed (last commit 2026-12-31). Needs .NET 10. (CE/blob/master/README.md)
- CE's DMC5-specific config is only a bookmark to `scene/masterscene.scn.19`; no DMC5 "entity" editors. (CE/tree/master/configs/dmc5)
- REE-Lib (CE's library, .NET, MIT): scriptable read/modify/write of the same formats. Best bridge to your own pipeline. Fetches per-game RSZ and list data from REE-Lib-Resources. (https://github.com/kagenocookie/RE-Engine-Lib)
- REasy (Python/Qt, MIT, active 2026-12): edits SCN, PFB, USER, RCOL, MOT, MOTLIST, MOTBANK, JCNS, FBXSKEL, BHVT, FSMV2, MOTFSM2, CLIP/TML, MESH, TEX, BNK/PCK; DMC5 listed, including WEL and GUI. It says it does not edit .efx. (https://github.com/seifhassine/REasy)
- RszTool (C#/WPF): user, pfb, scn only; copy/paste/duplicate GameObjects, add or paste components. Last commit 2024-04; superseded in practice by REE-Lib. Needs rszdmc5.json copied next to it. (https://github.com/czastack/RszTool)
- RE_RSZ: 010 Editor template plus rszdmc5.json (full DMC5 class/field dump) for SCN/PFB/USER/RCOL/FSM. Its README points to CE/REasy for newer dumps. (https://github.com/alphazolam/RE_RSZ)
- 010 templates: motlist (plus clip-key and translation scripts), motbank, mesh, mdf, tex, uvar, jmap, cfil. No DMC5 guarantee per file. (https://github.com/alphazolam/RE-Engine-010-Templates)
- Chain 010 template: https://github.com/alphazolam/REE_Chain-Template
- RE Mesh Editor (Blender, mesh + mdf2 + tex, DMC5 supported). NSACloud has ended support for his RE addons. Warns Blender 5.1 is very slow; stay at 5.0 or lower. (https://github.com/NSACloud/RE-Mesh-Editor)
- RE Chain Editor (Blender, chain incl. DMC5 version 21, create from scratch). Same end-of-support notice. (https://github.com/NSACloud/RE-Chain-Editor)
- RE Toolbox: deprecated, merged into RE Mesh Editor; do not install. (https://github.com/NSACloud/RE-Toolbox)
- RE Asset Library (Blender asset browser/extractor), also end of support. (https://github.com/NSACloud/RE-Asset-Library)
- Noesis fmt_RE_MESH: DMC5 mesh/tex, loads motlists. Last commit 2024-09. The wiki advises RE Mesh Editor instead (Blender FBX via Noesis can corrupt UV2, causing stutters). (https://github.com/alphazolam/fmt_RE_MESH-Noesis-Plugin ; https://github.com/Havens-Night/REEngine-Modding-Documentation/wiki/Troubleshooting)
- Unpack/pack: RETool (https://www.fluffyquack.com), REE.PAK.Tool (https://github.com/Ekey/REE.PAK.Tool), ree-pak-rs (https://github.com/eigeen/ree-pak-rs), or CE's PAK browser. Always take the latest-patch copy of a file; stale pfb/user can hang loading. (Troubleshooting page above)
- Runtime inspection: EMV Engine (DMC5 listed; console, RSZ resource editor, prefab/enemy spawner). (https://github.com/alphazolam/EMV-Engine)
- EFX structs as 010 template: https://github.com/kagenocookie/REE-EFX-Unified

## Prefabs and scenes
- A file holds an RSZ block: instance list (one per GameObject, component and nested object) plus an object table for those addressed by id. (LIB/RszFile/RSZFile.cs)
- pfb GameObject records are (objectId, parentId, componentCount); components follow their GameObject in the object table. Order and counts must agree. (LIB/RszFile/PfbFile.cs)
- scn additionally has folders, GameObject GUIDs and a prefab path table. (LIB/RszFile/ScnFile.cs)
- DMC5 uses RSZ version 8: userdata is embedded as nested RSZ blocks inside the file. pfb.16 has no userdata path table (added after 16). (LIB/RszFile/RSZFile.cs, PfbFile.cs)
- GameObjectRef: scn links by GUID; pfb uses a separate ref table (objectId, propertyId, arrayIndex, targetId). propertyId comes from per-game metadata; if missing, REE-Lib logs "Unknown PFB game object ref field" and drops the ref. (LIB/RszFile/PfbFile.cs)
- Refs to objects outside the extracted subtree cannot be written into the pfb (unsure how each tool reports it). Diff ref counts after conversion.
- scn to pfb, option 1: REE-Lib `ScnFile.ExtractGameObjectToPfb(name, pfb)`. It searches by name and clones the subtree. (LIB/RszFile/ScnFile.cs)
- Option 2: RszTool, Copy GameObject in the scn, Paste in a donor pfb. (https://github.com/czastack/RszTool/blob/master/RszTool.App/ViewModels/GameObjectCopyHelper.cs)
- Option 2 and `FromScnGameObject` copy instances only; I saw no explicit GUID-to-pfb-ref conversion there (unsure whether it resolves later). Verify refs. (same files)
- After structural edits in REE-Lib call `RebuildInfoTable()` (scn/user) or `RebuildInfoTables()` (pfb) before saving. (https://github.com/kagenocookie/RE-Engine-Lib/blob/master/readme.md)
- Adding things: CE scene tree has New GameObject, Copy GameObject, Instantiate Prefab and component add; REE-Lib has `AddComponent(go, className)`; RszTool has Add Component / Paste Instance As Component. Copying a working component from a shipped file keeps its field values sane. (CE/blob/master/ContentEditor.App/Imgui/App/SceneTreeEditor.cs)
- Duplicating in scn: REE-Lib re-points internal GUID refs to the new GUIDs; hand-copied bytes will not. (LIB/RszFile/ScnFile.cs, FixGameObjectRef)
- A game update or wrong RSZ dump breaks parsing; use the dump matching the file. (CEW/Common-issues)
- A missing referenced asset can cause endless loading: check every resource path. (Havens Troubleshooting)

## Instantiating a prefab at run time (Lua)
- Pattern used by EMV: `sdk.create_instance("via.Prefab"):add_ref()`, `set_Path("path/without/natives.pfb")`, check `get_Exist`, keep a reference. (EMV/EMV%20Engine/reframework/autorun/EMV%20Engine/init.lua, add_pfb_to_cache)
- Then `set_Standby(true)` and `instantiate(via.vec3, via.Quaternion, via.Folder)`. EMV queues the instantiate for a later frame, not inline. (EMV/Enemy%20Spawner/reframework/autorun/Enemy%20Spawner.lua)
- It needs a live via.Folder. EMV uses `findFolder("ModdedTemporaryObjects")`, falling back to "Develop" on DMC5. (init.lua, spawned_prefabs_folder)
- On player reload EMV deactivates and reactivates that folder, commented as fixing infinite loading. Own your cleanup across mission reloads. (Enemy Spawner.lua)
- EMV finds the result by returned object or by name, and for some games calls awake on components manually; test whether your components start by themselves. (Enemy Spawner.lua)

## Chain (cloth)
- chain.21 sizes differ from later games (node 64 bytes, group 48, setting 128, collision 56). Do not paste structs from newer chain files. (https://github.com/NSACloud/RE-Chain-Editor/blob/main/modules/file_re_chain.py)
- Chain bones: `name_00, name_01, ..., name_end`, oriented upward, and must NOT be in the .fbxskel or the chain does not work. (CEW/Chains)
- File parts: groups, nodes, collisions (attached to bones), chain links (move groups together), shared settings, wind. Every group needs a valid setting. (CEW/Chains)
- Tying an end: each node has `constraintJntNameHash` (murmur hash of a joint name); RE Chain Editor exposes it as "Constraint Joint Name". Whether it pins the way you want in DMC5 needs an in-game test. (LIB/OtherFiles/ChainFile.cs; RE-Chain-Editor/modules/re_chain_propertyGroups.py)
- Chain links carry shrink/expand distance limits between two end bones: useful for reins or paired straps (use is unsure). (ChainFile.cs, ChainLink)
- Angle limits do nothing unless Angle Limit Radius > 0; the limit object's X axis should follow the bone tail (or oppose it). (https://github.com/mhvuze/MonsterHunterRiseModding/wiki/Editing-Chains-with-RE-Chain-Editor , MH Rise)
- Sphere and capsule are the usual collision shapes; others may behave differently from the editor preview. Colliders of one chain file do not affect another. (same, MH Rise)
- Live tuning: EMV or REFramework's Chain viewer, then copy values back. EMV can block chain file reload until restart. (same)
- Tuning knobs: damping, spring force and max velocity, stretch interaction, shock absorption, reduce-self-distance, node gravityCoef/windCoef. (re_chain_propertyGroups.py)
- Jitter/whirling and behaviour under scaled objects: I found NO sourced cause or fix. Treat any explanation as a hypothesis and test (unsure).

## Motions
- CE edits motlist.85: preview on a mesh, copy/paste single mots between lists, import glTF (preferred; FBX can break rotations; 60 fps), save. (CEW/Animation-tools)
- Loop flag: mot header `blending` 0 = looping, -1 = not; CE exposes it as "Looping". (CE/blob/master/ContentEditor.App/Imgui/Editors/MotlistEditor.cs)
- For a clean loop also make first and last pose match and check frameCount/startFrame/endFrame (general practice, unsure for DMC5 specifics). Header: LIB/RszFile/MotFile.cs
- Root motion sits on the `root` bone tracks (CE's "disable root motion" just ignores that bone). (CE/blob/master/ContentEditor.App/Graphics/Animator.cs)
- DMC5 behaviour clip track `app.player.RotationSpeedTrack` also drives root rotation (fields RotationSpeed, RotationType, UpdateHomingAngle, IgnoreRotationLock). Check it on turning motions. (CEW/TODOs ; RE_RSZ/rszdmc5.json)
- DMC5 (mot.65) uses its own key compression tables, and CE does not yet auto-pick compression for imports. Check imported clips for precision loss. (MotFile.cs ; CEW/TODOs)
- Retargeting is limited: bone renaming works, only very small proportion changes are feasible; mappings are JSON. Only a `human.json` mapping ships. (CEW/Animation-tools ; CE/tree/master/configs/mot_retargeting)
- motbank.1 = list of (motlist path, BankID, BankType mask) plus a uvar path. (LIB/RszFile/MotbankFile.cs)
- Own bank at run time: create `via.motion.DynamicMotionBank`, `set_MotionList`, `set_OverwriteBankID(true)`, `set_BankID(n)`, attach with `setDynamicMotionBankCount`/`setDynamicMotionBank`, play with `layer:changeMotion(bank, motion, ...)`. No vanilla motlist edit needed. (EMV init.lua)
- CE can also save one mot as a standalone file. (CE/blob/master/ContentEditor.App/Imgui/Dialogs/MotFileActionHandler.cs)

## Behaviour trees / FSM
- Playable Vergil's files: `animation/player/pl0800/motfsm/pl0800.motfsm2` plus `_add`, `_add_02`, `_overwrite_01`, `_overwrite_02`, and `ai/player/pl0800/pl0800_auto.bhvt`. (LIST) **V is `pl0200`** (corrected by us; the same below): `animation/player/pl0200/motfsm/`, `pl0200_override.motfsm2` among them.
- CE edits bhvt/motfsm2 offline: node name, priority, flags, actions, states, transitions, reference tree; can add child nodes and paste copies (it makes IDs unique and pulls referenced nodes; if unresolved, it strips the copy's states). (CE/blob/master/ContentEditor.App/Imgui/Editors/BhvtEditor.cs)
- CE has no live motfsm2 preview (listed as wishful). Graph-level correctness is only testable in game. (CEW/TODOs)
- RE-BHVT-Editor (REFramework Lua): edits the live tree; add nodes, states, duplicate actions/conditions; save/load at run time; Lua-driven custom actions (start/update/end), conditions, transition events. (https://github.com/praydog/RE-BHVT-Editor)
- Its save/load does not yet cover arrays/lists, object pointers or unknown value types. Last commit 2025-05. (same)
- Adding a live node relocates the node array and rewrites pointers; treat as fragile (unsure). (https://github.com/praydog/RE-BHVT-Editor/blob/master/reframework/autorun/node_display.lua)

## Effects
- efx.1769672 is the DMC5 version in REE-Lib, with many DMC5-specific attribute structs; CE lists read/write. Some fields are still unknown. (LIB/OtherFiles/EfxFile.cs ; LIB/OtherFiles/EFX)
- Round-trip a file unchanged and byte-compare before editing it (my advice).
- Effect providers are pfb files: `vfx/effectprovider/epv_player/epv_pl0800/` holds `epv_pl0800.pfb.16` plus `epvs_pl0800_*_mot_00` / `_prg_00`. So they are editable with the prefab tools. (LIST)
- Relevant classes: `via.effect.script.EPVStandard`, `EPVStandardData` (Elements, Version), many `EPVExpert*`. (https://github.com/alphazolam/RE_RSZ/blob/main/rszdmc5.json)
- efd paths are folder names under `vfx/` for efx files; I found no separate "efd format" (unsure). (LIST, LIB/OtherFiles/EFX/EfxTypeLightning.cs comment)

## Packaging and loading
- Without help the game reads PAKs first. Fluffy "invalidates" the PAK entry so the loose `natives` file is found; game updates restore the PAKs. (https://github.com/mhvuze/MonsterHunterRiseModding/wiki/How-Modded-Files-are-Loaded,-Title-Updates,-and-You , described for MH Rise; same engine mechanism, unsure for DMC5 details)
- Fluffy skips PAK invalidation when REFramework's Loose File Loader is enabled. (https://www.nexusmods.com/site/mods/818 , changelog 3.041)
- REFramework loose loader supports DMC5 (legacy calling convention). It must be enabled; for DMC5 the hook is installed on the first frame, not at early init, so very early files may be missed (inference). It can log accessed and loose files: use that to prove your file loaded. (REF/src/mods/LooseFileLoader.cpp)
- Fluffy mod layout: `modinfo.ini`, screenshot, `natives/x64/...`, `reframework/autorun/...` in one folder/zip. (https://github.com/Havens-Night/REEngine-Modding-Documentation/wiki/Packaging-Mods)
- modinfo keys: name, version, author, description, screenshot, category; `AddonFor`, `NameAsBundle`, `requirement`, `DummyMod`, `MenuPriority` for grouped options. Fluffy reports conflicts with installed mods. (Packaging wiki ; Nexus 818)
- CE "bundles" can partial-patch shared files (user.2 by default) and emit loose files or a patch PAK; scn/pfb default to full replacement. Applying patches can overwrite other loose mods. (CE/blob/master/README.md ; CEW/Scene-editing)
- REE-Lib `PakWriter` / REE.PAK.Tool can build PAKs. (LIB/Pak/PakWriter.cs)
- rcol: CE shows request-set shapes on the mesh with gizmos, a useful check for your rcol generator. (CEW/RCOL-Request-set-colliders)

## For this mod
1. Adopt CE as the GUI and REE-Lib as the script library. Keep your Python generators, but diff their output against a REE-Lib round-trip.
2. Build the horse pfb by extracting the GameObject subtree from the scn.19 (REE-Lib `ExtractGameObjectToPfb` or RszTool paste), then reopen it and audit every GameObjectRef and resource path.
3. Ship new prefabs, motlists and chains under your own paths: no conflicts with other mods, and no vanilla replacement.
4. Spawn with via.Prefab: preload, `set_Standby(true)`, instantiate next frame into a known folder; handle destroy and mission reload.
5. Load your motlists through DynamicMotionBank with an unused BankID instead of replacing V's motlists (UBW does).
6. Enable REFramework's loose-file logging in every test to confirm the file was actually requested.
7. For chains: bones out of fbxskel, `_end` naming, prototype pinning with Constraint Joint Name on one strap first; tune live, then bake values.
8. Leave motfsm2 surgery until needed: drive states from Lua first, use RE-BHVT-Editor to prototype, then bake into motfsm2 with CE.
9. For effects, clone V's own effect lists (`epv_player/epv_pl0200/`) and shipped efx files and change little; verify unchanged round-trips first.
10. Pin tool versions and archive them (CE, RE addons with no further support, rszdmc5.json) so the pipeline stays reproducible.
