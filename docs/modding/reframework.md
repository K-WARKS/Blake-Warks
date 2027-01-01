# REFramework Lua for DMC5: facts that affect mod health

Researched 2027-01-01. "Code" claims were read in REFramework master f9bd649 (2026-12-30), not run in a game.
"unsure" marks guesses. "Advice" marks my recommendation, not a sourced fact.

**Version gap, read first.** Last tagged release: v1.5.9.1 (March 2025, plugin API 1.10). Master: API 1.17, 761 commits ahead.
Many fixes below exist only in nightlies, so users on "stable" run a different Lua runtime. [REL] [NIGHT] [API]

## Sources
- SDK https://cursey.github.io/reframework-book/api/sdk.html
- RMO https://cursey.github.io/reframework-book/api/types/REManagedObject.html
- BEST https://cursey.github.io/reframework-book/api/general/best-practices.html
- RET https://cursey.github.io/reframework-book/api/general/Notes-on-Method-Arguments.html (ByRef) and .../Notes-on-Return-Types.html
- TYPES https://cursey.github.io/reframework-book/api/types/ (ValueType, SystemArray, REResource, RETransform pages)
- RE https://cursey.github.io/reframework-book/api/re.html
- THR https://cursey.github.io/reframework-book/api/thread.html
- JSON https://cursey.github.io/reframework-book/api/json.html
- CS https://cursey.github.io/reframework-book/api_cs/general/index.html (also Notes-On-Threading.html, benchmarks.html)
- SR https://github.com/praydog/REFramework/blob/f9bd649/src/mods/ScriptRunner.cpp
- BIND https://github.com/praydog/REFramework/blob/f9bd649/src/mods/bindings/Sdk.cpp
- JS https://github.com/praydog/REFramework/blob/f9bd649/src/mods/bindings/Json.cpp
- HM https://github.com/praydog/REFramework/blob/f9bd649/src/HookManager.cpp
- HOOKS https://github.com/praydog/REFramework/blob/f9bd649/src/mods/Hooks.cpp
- API https://github.com/praydog/REFramework/blob/f9bd649/include/reframework/API.h
- PL https://github.com/praydog/REFramework/blob/f9bd649/src/mods/PluginLoader.cpp
- C/<hash> https://github.com/praydog/REFramework/commit/<hash>
- REL https://github.com/praydog/REFramework/releases
- NIGHT https://github.com/praydog/REFramework-nightly/releases
- EMV https://github.com/alphazolam/EMV-Engine (EMV Engine/reframework/autorun/EMV Engine/init.lua)
- MMDK https://github.com/alphazolam/MMDK
- WIKI https://github.com/Havens-Night/REEngine-Modding-Documentation/wiki (the "REE-Modding-Wiki" URL did not clone)
- COOP https://www.nexusmods.com/devilmaycry5/mods/353?tab=posts
- NXREF https://www.nexusmods.com/devilmaycry5/mods/2760?tab=posts
- UW https://github.com/sidnei-almeida/dmc5-ultrawide-fix

## Object lifetime
- Engine objects are normally ref-counted for you while Lua holds them. Newly created ones (create_instance, new arrays) need `:add_ref()` to survive. [RMO]
- "Local" objects (ref count <= 0) get a wrapper that holds no reference; keeping the Lua variable does not keep the object. [BIND]
- Since 2026-12-09 callbacks run inside an engine managed frame: an un-add_ref'd object made in `re.on_frame` is destroyed at frame end. Older builds destroyed some objects immediately and could crash (#1910). [C/b4299b5]
- `add_ref_permanent()` survives script reset and is never undone by REFramework. Each reset then leaks another copy. [RMO]
- `force_release()` works on any object and can crash. `release()` is only for references Lua took. [RMO]
- After `release()`, drop the variable. `add_ref()` on the stale wrapper can grab a different object now at that address. [BIND]
- Writing an object into a field with `obj.field = x` / `set_field` handles both ref counts; do not add your own. [RMO]
- `REResource` is NOT auto ref-counted: `sdk.create_resource(...):add_ref()`, then `res:create_holder(type):add_ref()`. A wrong type or path gives nil. [TYPES] [SDK]
- Create resources, prefabs and userdata once and cache them; not per move or per frame. (Advice)
- `create_instance` may return nil for some types; the `simplify=true` argument is the documented fallback. [SDK]
- Master adds `sdk.create_instance_global` / `create_userdata_global`; v1.5.9.1 lacks them, so do not depend on them. [BIND] [REL]
- Alive check: EMV treats an object as dead if it is not a managed object, its ref count (qword at 0x8) is <= 0, or a component's GameObject pointer (0x10) is invalid. [EMV]
- `sdk.is_managed_object` is a costly pointer probe (IsBadReadPtr); use at boundaries, not everywhere. [SDK]
- `sdk.get_managed_singleton` returns nil when absent and does a fresh lookup each call [BIND]. Advice: fetch once per frame, never keep across scene changes.

## Threads and hooks
- `re.on_frame` runs on the game thread at BeginRendering (not in Present); application entries on the game thread. [HOOKS] [SR]
- GUI-draw callbacks and transform updates can run on engine worker threads. [SR]
- `sdk.hook` callbacks run on whichever thread calls the method; one hooked method was seen on 8+ threads (C# docs). [CS]
- Each Lua state has one lock, so Lua hooks from many threads queue up. In a C# benchmark this turned 15 ms into about 150 ms. [SR] [CS]
- Hooks are installed on the next `on_frame`, not at the `sdk.hook` call. [SR]
- `sdk.hook` is global to all instances; filter on `this` (`sdk.to_managed_object(args[2])`) before acting. `sdk.hook_vtable(obj, method, ...)` is per object, virtual methods only. [SDK]
- args are raw pointers: [1] thread context, [2] this, [3+] parameters (static: parameters start at [2]). Convert with to_managed_object / to_int64 / to_float; mask to_int64 for bool/int. [SDK]
- Trivial getters/setters are often merged by the compiler, so unrelated calls enter your hook. Type-check before touching anything. [BEST]
- Pass pre-to-post data through `thread.get_hook_storage()`, not upvalues; it is safe under recursion. [THR]
- ByRef/out parameters need manual pointer dereference (`sdk.to_valuetype(ptr,"System.UInt64")`, field mValue); read out-params in post. [RET]
- `SKIP_ORIGINAL` from any mod's pre-hook skips the original; post hooks still run and retval is not meaningful. [HM] [SDK]
- Always `return retval` in post. Code assigns whatever the Lua function produced, even after an error, to the return value (garbage or 0: effect unsure). [SR]
- A Lua error in a pre-hook is logged and the original still runs. [SR]
- Returning `re.CallbackNextAction.STOP` removes a `re.*` callback. Errors do not remove it; it fails again every frame. [SR]

## Calls, values, arrays, strings
- `obj:call`, `get_field`, `set_field` hash-look-up the name each time; cache `find_type_definition():get_method()/get_field()` at load, use `method:call(obj,...)` and `field:get_data(obj)`. [BEST]
- Overloads need the full prototype, e.g. `call("foo(System.Int32)", x)`; `obj:foo()` does not pick by argument. [RMO]
- A failed engine call raises a Lua error ("Invoke threw an exception"). [BIND]
- Older builds encode numbers by Lua subtype: integer to a float parameter, or `4/2` to an int parameter, arrives as junk. Fixed 2026-11-17. Use `1.0` vs `1` deliberately. [C/37c843e]
- DMC5 only: before 2026-11-23, `arr[i] = number/string/ValueType` threw and stored nothing. On older builds use `arr:call("Set", i, v)` (unsure it works on v1.5.9.1; test). [C/0a4cfb7]
- `ValueType` is a local copy: changing it changes nothing until you pass or assign it back. [TYPES]
- More ValueType fixes landed 2026-11 (wrong `this` on method calls, nested calls from hooks clobbering each other, value passed as address). Test value-type calls on the oldest build you support. [C/4095347] [C/958b184] [C/4717260]
- On SystemArray use `pairs` or `get_elements()`; `ipairs` skips element 0 and overruns. `get_elements()` builds a table of full objects (allocation). [TYPES]
- System.String returns become Lua strings; a Lua string argument creates a new managed string on every call. Pre-make and `add_ref` hot ones (advice). [RET] [BIND]
- `transform:set_position(p, true)` (no_dirty) seems needed when the scene is locked. [TYPES]

## Frame order and which entry to use
- Names come from `via.ModuleEntry`. The book's list reads in this order (execution order unsure): UpdateHID ... UpdateBehavior ... UpdateMotion ... UpdateConstraintsBegin, LateUpdateBehavior, UpdateConstraintsEnd ... PrepareRendering ... LockScene ... BeginRendering. [RE]
- `on_pre_application_entry` runs before the engine step, `on_application_entry` after it. [HOOKS]
- UpdateBehavior: game logic. EMV, MMDK and the official VR scripts use it or its pre form for state and input reactions. [EMV] [MMDK]
- Post UpdateMotion: first point to override animation output. Built-in FirstPerson relies on it, and also re-applies around LateUpdateBehavior. https://github.com/praydog/REFramework/blob/f9bd649/src/mods/FirstPerson.cpp
- Hand IK in the RE8 VR script is applied at post LateUpdateBehavior and pre PrepareRendering (i.e. twice, after later stages). https://github.com/praydog/REFramework/blob/f9bd649/scripts/re8_vr.lua
- Final overrides: FreeCam writes joints at pre LockScene, before the transform job [https://github.com/praydog/REFramework/blob/f9bd649/src/mods/FreeCam.cpp]; EMV re-applies frozen joints at post PrepareRendering and updates joint positions at pre LockScene. [EMV]
- I found no source placing chain (cloth/hair) simulation. Whether joint edits should feed chains or land after them needs an in-game test (unsure).
- To find the right slot, log the value at several entries; EMV's Hooked Method Inspector can attach to entry names. [EMV]
- Never do gameplay writes in `on_draw_ui`; the book also says to minimise game calls in `on_frame`/`on_draw_ui`. [RE]

## Performance
- Lua costs about 1.5 us per reflected call (10,000 in 15-16 ms; C# 2-3 ms). Budget per frame accordingly. [CS]
- In per-entity update hooks: exit early, cache, stagger work over frames. [BEST]
- GC: REFramework stops Lua's auto GC and collects at EndRendering. Defaults in code: Step, Generational; user-adjustable in the menu, so settings differ per machine. [SR]
- Type "Full" collects everything every frame: a likely hitch source if a user picked it (unsure on magnitude). [SR]
- Menu > ScriptRunner > Garbage Collection Stats shows Lua MB; watch it for leaks. [SR]
- Avoid per-frame tables, closures, string concatenation, `get_elements()` and new Vector3f in hot paths (advice; standard Lua).
- Master tracks wrapper references per address and releases them a few frames after Lua drops them; older builds used `__gc` and could hold references for hundreds of frames. [C/0160498]
- REFramework's menu has an application-entry profiler (pre/engine/post time per entry). [HOOKS]
- Use `via.Application` `get_UpTimeSecond` for timing. [https://cursey.github.io/reframework-book/examples/Example-Snippets.html]

## Robustness
- Reset Scripts: config-save callbacks, then script_reset, then the Lua state is destroyed and its hooks removed. Engine changes (time scale, fields, spawned objects, added components) stay: restore them in `re.on_script_reset`. [SR]
- All scripts share one Lua state. Make everything `local`, prefix module folders, imgui labels and data paths. [BEST]
- Autorun scripts can be unticked by users; non-ANSI filenames are skipped in master. [SR]
- Treat player, managers, scene and components as nil-able every frame (title, loading, cutscenes). DMC5 player: `app.PlayerManager` -> `get_manualPlayer` (component) -> `get_GameObject`; check each step. [Example-Snippets page above]
- `pcall` risky blocks; log once per distinct error, not per frame (advice). "Log Lua Errors to Disk" is off by default, so ask bug reporters to enable it. [SR]
- `json.dump_file`/`load_file` are confined to `reframework/data`; load returns nil when missing or corrupt. [JSON] [JS]
- Saving is atomic (tmp + rename) only since 2026-10-31; on v1.5.9.1 a crash mid-save can leave a truncated file. Merge loaded settings over defaults. [C/37ec82d] [JS]
- An empty table is saved as `null` and loads as nil. Tables with number keys that are not 1..n come back with string keys. [JS] [JSON]
- Save on change and in `re.on_config_save`, not every frame. [JSON]
- Builds differ: expose `reframework:get_tag()`, `get_commits_past_tag()`, `get_commit_hash()` in your log, and feature-test functions (`if sdk.create_instance_global then`). [SR]
- `sdk.get_tdb_version()` is 67 for DMC5. Current master still supports DMC5 in the single universal REFramework.zip; only dinput8.dll is needed without VR. [NIGHT] https://github.com/praydog/REFramework/blob/f9bd649/shared/sdk/GameIdentity.cpp
- Installing REFramework via Fluffy has added VR files that crash flat-screen DMC5; tell users to copy dinput8.dll by hand (COOP sticky, April 2025). [COOP]
- The co-op trainer requires REFramework API 1.15+, and "requires a newer minor version" means the user's build is old. [COOP]
- Game updates: one mod reports a DMC5 update on 2025-11-22 (build 24901913) that changed the exe layout [UW]; a Nexus user reported another on 2026-09-24 breaking their REFramework [NXREF]. Dates on these pages are inconsistent: unsure. Have users update to a current nightly after any patch.
- The pre-raytracing `dx11_non-rt` branch is documented for RE2/3/7 [WIKI: Converting...]; I found nothing showing DMC5 has one. The universal build drops non-RT RE2/3/7. [NIGHT]
- DX11 vs DX12: both have had DMC5 crash reports (https://github.com/praydog/REFramework/issues/1338, open, v1.5.9.1). Ask reporters which they use. [COOP]
- Distribution: Fluffy layout is `modinfo.ini` + `natives/` + `reframework/autorun` + `reframework/data`. [WIKI: Packaging-Mods] Shipping a default settings JSON overwrites user settings on reinstall (advice).

## Native plugin vs Lua
- Stay in Lua for logic: hot reset, no compile, hooks auto-removed. [SR]
- Go native for heavy per-entity or multi-threaded work; the book suggests plugins exposing functions to Lua. [BEST]
- C#: 3-7x faster single-threaded, up to 80x under threaded hooks, hot-reload from `plugins/source`. Needs .NET 10 runtime, a nightly and csharp-api.zip on every user's machine. [CS]
- C# hooks are not serialized: you must lock shared state; your own threads must call `API.LocalFrameGC()`. [CS]
- C++ DLL: no runtime dependency; declare the required version. Wrong major or newer minor = not loaded. [PL]
- C++ trade-offs (advice): crashes take the game down, no reset-reload, antivirus friction, ABI care. Use only for a measured bottleneck.
- A plugin touching the Lua state must hold `lock_lua`/`unlock_lua`. [API] [C/c2dc4db]

## For this mod
1. Pick a minimum nightly, check it at load, show a clear on-screen warning. Stable v1.5.9.1 is far behind. (advice; [REL] [NIGHT])
2. `add_ref` everything you create and keep; `add_ref_permanent` only for true once-per-process objects, guarded against re-creation. [RMO]
3. Never trust a cached player/component across frames without a validity check; drop all caches when the player changes. [EMV]
4. Cache every type, method and field at load; no `obj:call("name")` in hot hooks. [BEST]
5. In every hook: filter `this` first, early-return, use hook storage, always return retval. [BEST] [THR] [SR]
6. Keep one registry of engine changes and undo all of it in `re.on_script_reset`. [SR]
7. Write float literals for float parameters, and use `Set` for DMC5 array writes, while older builds matter. [C/37c843e] [C/0a4cfb7]
8. Settings: defaults-merge on load, versioned schema (advice), save only on change; remember empty tables become nil. [JS]
9. Error reporting: rate-limited pcall logging with mod version + REFramework commit hash + DX11/12. (advice; [SR])
10. Profile before going native (entry profiler, GC stats, timing around your hooks); if native is needed, C++ avoids the .NET 10 install. [HOOKS] [SR] [CS]
