# Cane combo

Done. Damage since v0.8.0-alpha: 90 % of Vergil's 40 and 50; 115 % while the cane is powered up by the taunt (K). Per second, one enemy, no hit stop: V's own cane bouncing off 56, powered up 80;
the combo 78 and 100; Mirage Edge's Combo A at 100 % of Vergil's level 2: 87 (Vergil's own: 66, 87, 104 by concentration level).

## Item 4 — Cane combo (groundwork for Mirage Edge), confirmed by K in v0.4.0-alpha, balanced in v0.4.3-alpha
K's idea: V's cane tap becomes the first two hits of Yamato Combo A (they use the scabbard), mirrored; with less than three bars of DT the cane still bounces off
(first version: only with none; K found that too easy).
- **Skeletons:** V and Vergil share joint names, hierarchy and axes, and left and right are exact mirror images. Mirroring a motion = swap `L_`/`R_`,
  negate x of translations, negate y and z of rotations. Only the hip's height differs (V's legs are 0.971 of Vergil's). The engine has a mirror switch
  (`TreeLayer.MirrorSymmetry`, `Fsm2ActionPlayMotion.Mirror`), unused in both state machines and untested. We bake instead, because
  Vergil's sequence tracks name his colliders and sounds. The baked cane points 8 degrees off the mirrored scabbard; hands land within 8 cm.
- **Tools:** `tools/mot.py` reads motlist.85 / mot.65: joints, key tracks, sampling, forward kinematics, sequence tracks
  (`python3 tools/mot.py <motlist> <id …>`). `build/build_motions.py` writes our motion list and bank (bank 190, motions 1 and 2): V's cane
  attack (bank 20, motion 5000) with the joints' keys replaced and Vergil's timing in the sequence tracks. Start and end blend with V's battle idle.
- **Timing (frames):** hit 1 strikes 10-14, next attack from 15, all cancels from 43; hit 2 strikes 7-11. Vergil's 25 and 52
  after it let the two hits chain without end, so hit 2 has the downtime of V's own attack
  when it meets nothing (motion 5000: strike at 15; attack 40, the rest 50 frames after it): attack 47, the rest 57;
  the jump keeps Vergil's 25 (K: DMC jump-cancels liberally). K wants this one, not
  the bounce's (60, v0.4.1). Hit 2 carries V 1.9 m forward, hit 1 0.4 m.
- **Hits:** V's own request sets 80, 81, 85 (his powered-up taunt, `BP挑発`) have the same three spheres on `R_WeaponHand` as Vergil's 30 / 32 on
  `L_WeaponHand`. The script writes Vergil's numbers (40 / 50 damage, reaction 50, blunt; half of his DT) into their `AttackUserData` for the swing and puts the old ones back.
  AttackFlag NoDie | DyingEnable: weakens, never kills.
- **V's cane attack in his state machine:** `Checkmate > FinishAttack > Ground > Swing` (motion 5000) → `Success` if sets 50-58 (flag Catch) caught a weakened
  enemy (frame 18), → `Repelled` (5020) if they hit a healthy one (frame 13). Our motions don't have those sets, so there is neither bounce nor finish.
- **Script (`src/cane_combo.lua`):** before UpdateMotion it looks at layer 0; when the game has started 20/5000 it changes to 190/1, or 190/2 if the attack came
  out of 190/1. It leaves V's own attack alone under 3000 DT (bounce) and with a weakened enemy within 4 m in front (finish). In the air nothing changes yet.
  The bank goes into a dynamic bank slot behind slot 0, which the game uses for shared throws. `python3 tools/test_combo.py src/cane_combo.lua` tests the logic.
- v0.4.0 run: K likes the look and the blend; flinch, bounce, finish, summoned canes, cancelled stanzas and Angel all work. Log: every hit landed with 40 / 50,
  no errors. Logging removed.
- **Powered-up cane** (his taunt from Bloody Palace, "BP状態"): `PlayerV.PhotonSword.get_enable`, a timer (`Pl0200PowerUpProvokeParamter.ContinueTime`); `WeaponStick.StickStatus.LightSaber`
  is the same question. The second track of motion 5000 then uses the sets 54 / 55 / 57 (100 damage) for 50 / 51 / 56 (70). Our motions have one track for both, so the script asks. Powered up,
  the combo needs no DT.
- Open: a trail on the swing, the air tap. Hit 1 can be walked out of at frame 43 (V's own attack: 65) and started again.
