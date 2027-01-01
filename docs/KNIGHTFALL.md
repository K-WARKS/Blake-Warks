# Knightfall (working name): V's transformation, Geryon and his knight

V's alternate Devil Trigger beside Nightmare: V's head on the knight's body, on Geryon's back. K's idea (2026-12-31), design settled with him in one round (2027-01-01). Findings in the files (motions, size, root motion, reins, fire, seams): `IDEAS.md`, *Geryon Rider*. How a move gets to feel right: `PLAYBOOK.md`. Now there: only the look, `src/geryon.lua`, under *For testing*.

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

## Next, in this order
1. K's run of v0.84.0: size, head, lightning on the weapon, aura on the mantle, reins (now the game's own cloth with its shapes on the horse's neck).
2. Read, before building: Dante's and Nero's DT (4); the boss's own numbers and ways: `app.Em5500Parameter` (MoveParam, RushParam, RushSpeedParam, AfterImageParam, QSSpeedRate ..), `IsHitStopNormalOnly`, his state machines and the sheets of the four attacks (`sheet.py`, `trk.py`): hits, effects, sounds, camera, hit stop.
3. **The playable version:** V away, the stick, the camera (`ride_camera.lua`), jump, the four attacks with hits credited to V (as in `ride.lua`). Walls and ground: nothing yet, he goes through everything.
4. Timing, hit stop, effects, sounds of the four, with K, until they feel right. Then beginning and end, white hair, voice, DT, a line in *Features*, the shop, the rest of the moves, Quicksilver.
