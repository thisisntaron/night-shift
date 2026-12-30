# Night Shift: master design doc

The plan we build from. We fill it in one step at a time, and nothing here is locked until Aaron says so.

- **Decided** = Aaron said it.
- **Proposed** = Claude's suggestion, waiting for a yes, a no, or a better idea.
- **Open** = nobody has picked yet.

| Step | What we settle | Status |
|---|---|---|
| 1 | Demo size | **decided** (Dec 30 2026) |
| 2 | How the dungeon plays (camera, combat, what a run is) | **decided** (Dec 30 2026) |
| 3 | How day and night connect | **decided** (Dec 30 2026), demo versions proposed |
| 4 | Which micro games | **decided** (Dec 30 2026) |
| 5 | Characters and enemies | **decided** (Dec 30 2026) |
| 6 | Build roadmap | **approved** (Dec 30 2026), milestone 1 in progress |

## The game in short (decided)

Run a historic, haunted hotel by day through rapid fire micro games. Crawl the catacombs beneath it at night.
Money from both goes into the hotel: upgrades, staff and cosmetics.

- The dungeon crawler is the main game. The hotel is the downtime.
- Cozy and silly.
- You start short staffed with a few rooms. Hiring lets you choose where to focus.
- Ghosts are dungeon enemies, and they bother guests by day. You can befriend one and it joins the staff.
- No ending for now. It's a hobby project, so we start small.
- Hand drawn, cutout rigs, Godot 4.7.2.

## Step 1: demo size (decided Dec 30 2026)

**Aaron picked B, one good loop:** 5 micro games, 1 dungeon floor with about 8 shuffled rooms, 3 enemies plus 1 boss,
3 upgrades and 1 staff hire. A is the first milestone on the way there.

**The question the demo answers (proposed):** is it fun to go day, night, spend money, and want another day?
Anything that doesn't help answer that waits until after the demo.

| | A. Tiny | B. One good loop (picked) | C. Big slice |
|---|---|---|---|
| Micro games | 3 | 5 | 8 or more |
| Dungeon | 1 floor, about 5 rooms | 1 floor, about 8 rooms, shuffled each run | 3 floors |
| Enemies | 2 | 3, plus 1 boss | 6 or more, plus 3 bosses |
| Things to buy | 1 | 3 upgrades and 1 staff hire | a full shop |
| Main risk | too thin to tell if the loop is fun | the boss and shuffled rooms take real work | a first game that stalls halfway |

**Why 5 micro games:** at about 5 seconds each, plus a short gap, a day of 10 rounds lasts around a minute.
With 5 games you see each one about twice a day, and the second one can be faster. With 3 it repeats too soon.
With 8 or more, most of the work goes into the side of the game that is meant to be the downtime.
These numbers are a starting guess. Playtesting decides.

**A is not wasted.** It's the first milestone on the way to B, so we can stop there if it drags.

**Not in the demo (proposed):** character creator beyond hair and skin color, random special events beyond one ghost prank,
hotel decorating, more than one staff member, story, online anything.

## Step 2: how the dungeon plays (decided Dec 30 2026)

**View (decided by Aaron, Dec 30 2026): angled top down.** You walk in any direction in a room, but the character only ever
faces left or right.

What that means for building it:
- One rig per character, flipped to face the other way. No back or side drawings.
- No gravity and no jumping, so a room is a floor, walls, obstacles and enemies.
- Whoever stands lower on the screen draws in front (Godot's Y sort does this).
- Attacks going up or down need to read clearly without a front or back drawing, so the weapon or effect shows the direction.

**Combat (decided by Aaron, Dec 30 2026): swing and dodge.** You whack things with hotel gear (a broom, a piece of luggage)
and roll out of the way. Parry is left out of the demo and could come back later as an upgrade.

Starting rules to test in gray boxes (proposed):
- Two buttons: swing and roll. Swing goes the way you're moving, or the way you last moved.
- You can't be hurt during the roll, and there's a short wait before the next one.
- Every enemy shows a clear wind up before it attacks, so getting hit feels like your mistake.
- One weapon in the demo: the broom, your starter weapon (Aaron, Dec 30 2026). More weapons come after.

**Ending a run (decided by Aaron, Dec 30 2026): keep half, or leave early with it all.** Exits let you go home with everything
you found. If you push on and get knocked out, you wake up in the lobby with half.

Proposed for the demo: one exit about halfway through the floor and one after the boss, so there is one clear
"leave now or risk it" moment each night.

## Step 3: how day and night connect (decided Dec 30 2026)

**Aaron wants all three, on top of sharing money:**

- **A. Good shifts give a night perk.** Do well by day and a guest tips you something for that night.
- **B. Catacomb finds fix hotel problems.** Bring back lost luggage or a missing key to solve a guest's request.
- **C. Ghosts you skip haunt the next day.** Ghosts left alone at night prank your micro games.

**Demo versions (proposed), in build order.** Each is the smallest version that still shows the idea:

1. **A:** 2 or 3 perks, such as coffee that makes you faster.
2. **C:** one prank that works on top of any micro game, such as a ghost covering part of the screen.
   Building it into the shared frame means no micro game needs its own prank version.
3. **B:** one lost luggage request. A guest asks by day, the bag is in the catacombs that night, you hand it over next morning.

If the demo drags, cut B first, then C. Both come back after the demo.

## Step 4: micro games (decided Dec 30 2026)

**Aaron picked these five for the demo.** Each uses a different input, so each one is a new small coding lesson.
How each one plays is still a proposal.

| Build order (proposed) | Micro game | You do | Input |
|---|---|---|---|
| 1 | Plunge the toilet | mash before it overflows | mashing |
| 2 | Fold the towel | follow the folds in order | directions in sequence |
| 3 | Check the ID | spot what doesn't match the booking | pick yes or no |
| 4 | Room service dash | dodge your way to the right door | move and dodge |
| 5 | Too many bags | keep the stack from tipping | small left and right nudges |

The order runs from simplest to build to hardest. All five work with just buttons or a stick.

Spares for later: answer the phone on the right ring, find the right key on a huge ring, shush the ghost before the guest wakes up.

**How to build them:** one shared frame handles the timer, the one word instruction, win or lose, and speed. Each micro game
plugs into it. The frame is the hard part, and every game after the first gets cheaper.

## Step 5: characters and enemies (decided Dec 30 2026)

**Aaron picked** the bat, the bone pile, the boss and the ghost hire. How each one behaves is still a proposal.

| Who | Role | How it works (proposed) | Art |
|---|---|---|---|
| The bellhop (you) | player, day and night | | body rig done, outfit in progress |
| Basic ghost | enemy | floats at you, winds up, lunges | small, no legs |
| Bat | ranged enemy | hovers out of reach and drops things. A shadow on the floor shows where it will land. It swoops low after a few drops, and that's when you hit it | body plus two wings |
| Bone pile | slow, tough enemy | walks slowly and hits hard. Falls apart when beaten, then rebuilds itself once unless you whack the pile first | separate bones, so falling apart is easy to animate |
| The Guest Who Never Checked Out | boss | see below | the biggest art job in the demo |
| Befriended ghost | the one staff hire | takes one micro game off your plate each day | the basic ghost with a bellhop hat |
| Guests | front desk and hallways | 3 looks | bellhop rig with new hair and clothes |
| The manager | teaches the game | short lines at the start of a shift | one drawing, a few expressions, no rig |

**Boss sketch (proposed):** a guest from long ago, still in a bathrobe, furious about the service. Three attacks to learn:
throws room service trays, slams a huge suitcase, and rings the bell to call one basic ghost.
At half health they speed up. When you win, they finally check out.

**Rough art count for the demo:** 4 new rigs (ghost, bat, bones, boss), 3 guest looks and 1 manager drawing.

## Step 6: build roadmap (approved by Aaron, Dec 30 2026)

**Now: milestone 1, one fun room.** Aaron writes the code, Claude guides one small step at a time.

Two rules. Every milestone ends with something you can play. Gray boxes come first, so we never draw art for an idea
that turns out not to be fun.

| # | Milestone | What gets built | Done when | Aaron can draw meanwhile |
|---|---|---|---|---|
| 1 | One fun room | move, swing, roll, one gray ghost, health | whacking the ghost feels good with no art at all | finish the bellhop outfit, a walk and a broom swing |
| 2 | One micro game | the shared frame (timer, one word instruction, win or lose, speed) plus the toilet | you can play it five times in a row, getting faster | toilet and plunger |
| 3 | The ugly loop | lobby, day, night, money, one upgrade, plus the towel and ID games | you can play three days in a row without help from the editor | basic ghost, towel |
| 4 | **Is it fun?** | nothing new, just play it and have a friend play it | we decide to go on, change it, or cut | sketch the boss |
| 5 | A real dungeon | 8 shuffled rooms, bat, bone pile, two exits, lose half on a knockout | two runs in a row feel different | bat, bones |
| 6 | A real day | room service and bags, night perks, 3 upgrades, ghost hire | a good shift changes how you play that night | guests, manager |
| 7 | The boss | The Guest Who Never Checked Out | you can beat them, but not on the first try | boss rig |
| 8 | Crossovers | ghost prank first, then the lost luggage request | each one makes somebody laugh | leftovers |
| 9 | Finish | real art everywhere, sound, title screen, saving, hair and skin color picker | a friend plays start to finish with nobody helping | backgrounds, title art |

**If it drags, cut in this order:** lost luggage, ghost prank, third upgrade, shuffled rooms (use fixed ones), boss half health phase.

**Never cut:** milestone 1 feeling good, and the full loop of day, night, spend, repeat.

## Other open questions

- Is the Retroid Pocket (landscape, buttons) still the target? It sets the screen shape and whether anything can use touch.
- Who is this demo for: just Aaron, friends, coworkers, or a public page?
- Why does the hotel have tunnels under it?
