# Knightfall (working name): V's transformation, Geryon and his knight

V's alternate Devil Trigger beside Nightmare: V's head on the knight's body, on Geryon's back. K's idea (2026-12-31), design settled with him in one round (2027-01-01). Findings in the files (motions, size, root motion, reins, fire, seams): `IDEAS.md`, *Geryon Rider*. How a move gets to feel right: `PLAYBOOK.md`. Now there: the first playable version, `src/knightfall.lua` (its head explains it), under *For testing*; hits: `build/build_knightfall.py`; test: `tools/test_knightfall.py`.

## Settled with K
1. **Call:** book button held + Nightmare's button ("exactly my thoughts").
2. **Cost: works just like Nightmare** (needs, price, drain: read his numbers, `NIGHTMARE.md`; needs three bars), "an alternative to it focused on mobility and less crowd control".
3. **The familiars as with Nightmare:** they stay and get what they get while he is out. Nightmare and Knightfall never at once: both are "activating DT". The same button ends the one that is on.
4. **Being hit: what Dante and Nero have in DT.** To be read out of the game first (damage taken, stagger, health coming back, damage dealt), not guessed.
   It is V's transformation DT: **white hair**, and **a filter on his voice**, like theirs rather than the Proto Angelo's; K wants to play with it.
5. **Beginning:** V dissolves, Geryon breaks out, rearing, and his stamp sends a shock wave that hits; depends on good effects for it. "Lean on the boss' moveset and make a kino DMC character DT out of it", **his play with time (Quicksilver) included**.
6. **End:** the same buttons or no DT: horse and knight's body vanish, V falls out of the air into **his heaviest landing**, with a recovery that an attack, a jump and so on can cancel once he is on the ground.
7. **Moving:** the stick walks or canters by how far it is pushed, after a second at full tilt the gallop; jump = the leap; lock-on aims the attacks and doesn't slow him. **The heart of it: attacks while moving, "a proper cavalry playstyle where he rides past enemies while slashing them".** Likely needs hit stop. First as the boss does it, then change.
8. **First playable version:** Slash, Cleave, Leap and stab, Lance charge. More once it is known how to make a boss's attack feel right for a player.

Why V has it (a thought of ours, K hasn't said): in the game his hair goes white when Nightmare is out, because the black *is* Nightmare. White hair in Knightfall then says what the horse is made of, and why the two can't be out together.

## K's verdicts on the look
Size 0.46 (by their height): head misaligned. 0.65 (by the faces): body and horse too big. **0.50 (head with hair against helmet with horns, from the front): accepted.** The attacks at pace 1.5: "quick and floaty", "weak, empty". Gaits and fire fine. The weapon is the knight's own.
**v0.84.0 (2027-01-01): size, head, lightning and mantle accepted ("looks sick").** The reins "flopping around wildly" and too large: v0.84.1, waiting for him.

## The first playable version (v0.85.0, waiting for K's run)
*In it:* call and end with the buttons, V gone and back, stick, leap, four attacks that hit, camera, walls, pause, death. *Not yet:* price and drain, beginning and end (he falls out of the saddle, that is all), white hair, voice, the boss's sounds and effects for the attacks, orders to the familiars while he rides, slopes (the horse stays level), Dante's and Nero's DT numbers.
- **How it stands:** horse and knight are objects of ours without any thinking. V stays as the body: unseen, in `Event.IdleMode` (the game's empty state: no action, no way out of its own, so *we* must take him out), put where the horse's motion goes each frame. So walls, ground, lock-on, camera and the demons' aim are the game's. `DisableActionCancel` in each frame: `Player.doCharacterUpdateCommon` then leaves out `updateCancel`, so none of his moves or orders.
- **His blows are V's own attacks:** his unseen hands are put to the knight's weapon and the horse's neck, and the boss's shapes hang there at our size, thicker by half. V's fourth group of colliders, after Mirage Edge's two.
- **Inputs (mine, K hasn't seen them):** V Attack slash, again the back slash, and so on; lock-on + away from the target cleave; lock-on + towards it the lance charge (as long as it is held, or until he is near the target); jump the leap; V Attack early in the leap: leap and stab.
- **What the boss has for it** (kit `ger_seams.py`, `trk.py`): `1095` and `41` are one-piece slashes (hits at 20 to 28 and 13 to 25), made to be quick; 40 + 43 and 12 + 14 have long wind-ups. Canter starts with a turn of 90 and 180 degrees are there (move 1014 to 1017, done by frame 60). Out of a start the loop goes on at 0, 108 or 124; out of a leap at 39. The leaps have no height in the root. The jump attack turns by 59 degrees after the landing, the charge's end by 180 from frame 40 to 140.
- **Pace:** a slash hits after 20 ticks, front and back about 45 apart; gallop about 12 m/s, about turn at a gallop 1.5 s (`turns` 1.3: a little tighter than the bent gaits are made for).
- **Damage:** slashes 110 each (about 150 a second tapped; Nightmare's Combo A 165), cleave 250, lance 60 for the horse and 250, leap and stab 300. Never kills, as Nightmare. Not in `tools/dps.py` yet.

## K's run of v0.85.0 (2027-01-01), and v0.86.0 (waiting for him)
- *K:* goes where he points, hits seem to land, walls fine, camera fine for now; the reins whirl round the line from bit to hand; snapping when changing direction at low speed; hits "don't feel very good yet"; Nightmare's button didn't end it.
- *Found in the log and the files:* **(1)** a motion just changed still has the old one's frame until the motions have run: 17 of some 55 hits fell in the first frame of a blow, and a start's whole turn came at once (the snapping). `frame()`. **(2)** the button: `shared.night` is the button of the *pad*, `buttonOnFlags` are flags (`0x10000`). **(3)** most motions of the weapon have a place left over in its joint `_000` (41: 2.9 m from the hand at our size, 54: 13.8 m): in all but the front slash the lance should have floated beside him. Put to nought each frame (`grip`). **(4)** the reins: hung by us as a curve now (`rope`), not by the cloth; why that whirled isn't known.
- *New, to be tried:* slashes 30 degrees outward from the shoulder (reach beside him 2.5 m instead of 1.0, at chest height; kit `ger_slash.py`), and a **leap with height of its own**: from 24 to 54 no hoof is on the ground, so there he goes up 2.5 m and on at the speed he had, and the motion is stretched over that time (0.8 s). Sliders for both.
- **K: full movement during all moves is wrong**; each attack needs its own way of taking the horse along. And the motions were made for a man beside a horse of twice the size. First round of questions put to him with v0.86.0. What there is to build with (full size; kit `ger_rear.py`, `ger_ideas.py`): *rears* in `attack` 0 (0 to 60, hooves 3.5 m up), 1, 18, 2, 3 (spear raised), 90 to 94 (stamp, 4.8), and **`move` 102 / 103: he rears and turns 180 degrees on his hind legs** (turn 10 to 60); `move` 120 / 121 into and out of a portal (121 begins with all four hooves 2.2 m up: the beginning?); `move` 3 to 8 sidesteps; `attack` 25, 26 a stop out of the rush. The knight's cleave (14) is a *rising* sweep: back, along the ground, up in front: a launcher.

## Next, in this order
1. His run of v0.86.0 and his answers on the attacks; then build them one by one.
2. Dante's and Nero's DT (4), read out of the game before it is built.
3. Timing, hit stop, effects, sounds of the four, with K, until they feel right: the boss's tracks have them all by frame (`trk.py` on `em5501_rideattack`, `em5500_attack`; his effects are containers 0, 3 and 4, his sounds `SND_MOT_EM5500/EM5501_*`).
4. Then beginning and end, price, white hair, voice, DT, a line in *Features*, the shop, the rest of the moves, Quicksilver.
