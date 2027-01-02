# Playbook: a move that feels right in the player's hands

Every line here was paid for: K felt the fault, the cause was measured, and the fix is in the mod. In the order in which a move is made. How to make and look at a motion as such: `ANIMATION.md`; the reasons and the long stories: `HANDOFF.md`, Lessons, and the move's own doc. **New lessons about feel go in here.**

## 1. Before anything is built
- List *all* motions of the character and its relatives, not a few (`motls.py`; same joints = its motions fit). "It has none" was wrong twice.
- Read its state machine (`bhvt.py`) and the motion's whole sheet (`sheet.py`, `trk.py`): windows, hits, effects, sounds, camera, jump data, inertia. A name is not a look. Write down what isn't taken over, and why.
- **A boss's attack: read his thinking, too** (`ai/enemy/...bhvt`, kit `aitree.py`, `ger_orders.py`): which states he is really sent into, and what his partner or mount does meanwhile. A motion in his list may be a leftover nobody plays, and entries that `motls.py` shows as None are blend trees (`mtree.py`), often the real attack. Knightfall's launcher was put together out of a leftover and another attack's rearing.
- **All that the original has comes along** (K): hits, effects, sounds, shells, hit stop, aiming, what the mount does. Tick it off (`ger_sheet.py`, `sheet.py`); what is left out gets a reason. Tell K for every move whether it is the original's or ours.
- How do the game's own characters do this kind of thing? Grep the docs, then measure. Don't ask K for a number that the game has.
- The frames of a chain on paper: wind-up, windows, how long the enemy is in the air (S 58 frames, M 76). Then suggest it.
- **A weapon that changes its shape has motions of its own:** read those, too. Knightfall's lance shoots out by itself in the very thrust we had used for weeks, and its own point went into the ground by 0.6 m.
- Look at it on the models (`ger_view.py`, `films.py`, `tools/model`), from three sides.

- **Stills lie about motion.** Before K gets it: how much faster than the original it runs (a big body: 1.3 at most), how long the blends are, whether standing feet slide (`ger_slip.py`, `ger_feet.py`). Knightfall v0.88.0 looked fine in a strip of pictures and "horrible" in the game: 3.0 times the pace, blends of 4 to 12.
- **A body that steps is held by the foot that stands,** not by the middle of both (`planted(.., steps=True)`): else it sways by half of each step. And the root goes an even way (`steady`): camera and hits go with it, what the body does above it belongs to the hip.
- **A heavy body rises with the blow, not before it** (K): crouch early and hold it, let the forehand leave the ground as the blade starts.
- **Take a motion whole, or cut it where he would pass through anyway.** Stiff is: a pose held still, a blend that carries every joint at once, a fall that begins halfway. Play a motion on, slow it, play it back (a rise played back is a fall, sink and all) before cutting two together; where a cut is needed, neck, head and tail come later than the trunk. Measure it against the original (`stiff.py`, `stance.py`).
- **Count how many joints are at their fastest at once** (kit `stiff.py`): the boss's own motions have half of them or fewer, a bow of ours had 80 % and K saw a robot. Let neck, head and tail follow the trunk.
- **A wind-up has to be read in every way out of it.** One that is cut short by what comes next looks like a skipped animation, even where the same one looks right when he stays in it (Knightfall v0.99.0). And no metre of way before the hooves push: take the speed out of the motion itself.
- **Before cutting a piece out, look where the feet are in it.** The "skid" of two versions was the bound before it: hooves in the air.
- **An animal has a voice:** wherever its head moves sharply it is heard, mouth and all (`cries.py`).
- **An attack closes in on the one it is locked on to, as all of the players' do,** while the feet step anyway. A boss's motion may take a step back each time: play the combo five times on one spot and measure the distance.
- **Put a move together before it is built, as it will play** (`build/score.py`, kit `kf_film.py`), and after that record what the script really plays (`kf_rec.py`, `kf_check.py`: sliding hooves, snaps, speed of the blade): films of the choices got K's answer in one round.
- **Ride up to a target by the way there, not by metres straight ahead:** the way past it, and how far the braking carries; brake when they are equal.
- **A stand-in presses like a hand:** the stick goes through its centre, buttons come early and late. Otherwise it proves what never happens.

## 2. The body
- A bigger body's motion: its angles on V's lengths, a scale from the *legs* (`legs.py`), lower toe on the ground frame by frame, and its own time: a body n times smaller moves about root n times as fast.
- A limb stays on the part that carries it (chest space). Arms within what bare arms can do (`armrange.py`). The sword 6 to 9 cm from the wrist (`grips.py`). What goes into the body: `audit.py`.
- Who hangs on something is tied to a *joint* of it, not to its root, and leans about half as far as it does; legs still, the upper body with a fifth of the shaking.

## 3. The blow
- **A combo is its pauses.** Nearly still (under 10 m/s), through the enemy at 110 to 160 m/s for 4 to 6 frames, then held 8 to 30. Check with `shape.py`. The time from blow to blow says nothing.
- Hold the pose until the last moment the next one may come, else he is pulled back: a bounce.
- **A held pose is never still:** momentum runs out the way of the blow, then a sway, feet planted (`settle.py`).
- Cut out of a longer combo, a motion ends at full speed: find where it comes to rest, take the pace off towards it (`ways.py`, `calm.py`: tip up to 0.30 and joints up to 0.09 were good to K).
- Home into V's own idle: hips first, arms last, over about 24 frames, the cane's arm on its way before he is all out of the pose.
- A big body needs a wind-up. Shorten it by pace (Proto Angelo 1.3), not by cutting it; then check launchers and follow-ups again, since the enemy falls no faster.

## 4. The links
- Blend 14 to 20 frames for a big body, 3 to 8 for V. Largest step at the first and the last possible press: `jump.py`, `links.py`, `snaps.py`.
- A follow-up begins where his pose is, not at its frame 0 (`fits`). One that hits 4 frames after its start needs the pose it was made for.
- The game blends out of *one* motion only: never two changes within a few frames; the stick waits until a blend is mostly over (`smooth`).
- Two held poses: blend inside the file. The game's own blend starts and stops dead.
- Every attack after itself, too.

## 5. The stick and the buttons
- A press is remembered for 45 ticks on the big ones; one for the attack that is already running counts only in the last part before it may begin again.
- Hand control back as the motion comes to rest: attack first, then jump, then walk, then on into the run without passing through the stand.
- Attacks turn to the locked-on target until just before the hit, without lock-on to the stick; "back" as an input never turns. The game's own turning off (`Enemy.updateRotateY`).
- An attack made for a distance has its way built in: scale it in the stride (feet stay right) by where the target is; no edge, no wall.
- Camera as on foot: same distance, not centring itself, no soft lock. The stick is a way in the world.
- Directions for attacks only with lock-on.
- **A stick let go of springs back past its centre,** as far as half way for some frames: never take that for the other direction (from 0.65 on at once, less only when it stays).

## 6. Moving about
- A loop never passes through the stand. Look at the pace over a whole round (it may vary by some 20 %), not only at the seam (`loopfit.py`, `steps.py`); feet that slide: `slip.py`.
- Speeds K has accepted: Proto Angelo to the sides 2.9 m/s, Queen to the sides 6.3 and back 5.6.
- Start, loop and end are three motions: let go of the stick and it runs out.
- **Which motion follows which isn't in the names:** compare the last pose with the first of all others (`ger_links.py`). Under 1 degree it was made to follow; 15 is a cut that K sees.
- **A gait goes on through every change of direction; its start, with smoke and sounds, belongs to the change from something slower.** Starts out of a stand creep for their first frames: out of a landing or a turn go into the loop, or into a spring, not through them (Knightfall v0.95.0; Elden Ring's horse does the same, `KNIGHTFALL.md`). **Out of the stand too:** all the way on the stick and he must move at once (K: "a full dead second"); into the loop, turned as he goes, if the stand is near enough to one of its frames.
- **What happens once to K's liking happens everywhere:** each landing from rearing has the same stomp, shake and hit stop; an exception needs a reason. And what is soft stays soft: the last steps after a skid are steps (K, v0.96.0: "a second pop").
- **A skid, a brake, a landing ends with its recoil.** Cut before it, it looks clipped.
- **Into a loop, or out of one, at the place of the stride where the poses meet:** 16 degrees against 25. Wait for it where there is time to.
- A motion that begins at a run needs a run. A press during a move waits for its end.
- Bent gaits (_L, _R) are the tightest turn, to be blended in by how sharp the turn is, not played as they are.

## 7. The hit
- What is seen must hit, and nothing else: joints beside shapes, for *every* attack at once (`rc2.py`, `emtab.py`). Small demons are lower than a big one swings.
- An attack of several blows staggers and draws in (`HitBackDir` 6); only the last one throws (`lashreach.py`).
- The last blow of a combo: hit stop, shake "medium", rumble 4. The other blows without.
- **How far somebody flies is up to the hit** (`BlownTransType` S, M, L, LL), **not to his weight class**; that says whether he is thrown at all (`KNIGHTFALL.md`, *Now*).
- **A blow that springs at somebody stops short of whoever still stands there, and follows whoever flies:** measure to the nearest in his way in every frame, not once at the press.
- Damage from `tools/dps.py`, against V's and Nightmare's combos.

## 8. Sound and effects
- A swing is heard before it lands: whooshes 24 to 28 frames, cries 17 to 56 (`snd_env.py`).
- Loudness as heard at the camera (`levels.py`, `atten.py`), beside what sounds with it.
- An effect of a boss brings blur, light and glow of its size: look at its layers first (`efxa.py`). Colour from the picture up, not by a tint alone.

## 9. Before K gets it
- **Whatever is asked for again and again has to end:** effects, objects, collisions. Kit `endless.py` over the effects before K gets them (v0.97.0: thousands of prints that never ended, slower and slower, then a crash).
- Stand-ins press at random for minutes, at the ends of loops, with the stick pushed.
- Count in time, not in frames (K plays at about 115 a second).
- One step at a time, a short list of what to look at. The same fault twice: the idea is wrong, not the number. His clip, frame by frame.
- Taste is K's: two or three variants, his pick, the rest out.

## What this doesn't cover yet
- **A boss's shells in V's hands.** First try, the electric floor: made, seen, ended at will, V unhurt, but it hit no demon (cause unknown; `KNIGHTFALL.md`, *Now*). Until that is found: their picture at most, the hits our own or a familiar's.
- **More than one kind of attack at once on one body** (lance, lightning, time by three buttons): which may overlap, and what it costs him.
- A beginning and an end for a transformation (out of V, back into V).
