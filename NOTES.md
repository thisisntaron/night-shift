# Night Shift: project notes

Read this first in any new chat. It holds what the code can't say: direction, decisions, and how we work.
Keep it short and update it when something important changes. Do NOT update the slide deck.
The Night Shift master plan is [DESIGN.md](DESIGN.md) (started Dec 30 2026 at Aaron's request, filled in step by step with him).
Only move something to "decided" there when Aaron says so.

**Notion (since Dec 31 2026):** Aaron's project hub is the private Notion page "Night Shift": to do board, roadmap status, design doc,
sketchbook (sorted by type) and idea dump. The Notion design doc is the one to keep current; DESIGN.md is the Dec 30 2026 copy it came from.
Game to dos go on the Notion board. The Todoist project stays as it was until Aaron trusts Notion. This file stays the home for technical notes.

## What this is (decided Dec 19 2026)
- Working title: **Night Shift** (may be workshopped later).
- A cozy, silly game about a historic hotel with catacombs underneath, inspired by the real hotel where Aaron works.
- **Night (the main game):** a roguelike dungeon crawler in the catacombs/tunnels under the hotel. Runs earn money.
- **Day (downtime):** running the hotel through WarioWare style MICRO games: very short, rapid fire, back to back,
  like a real hotel shift of a million unrelated tasks. Ideas so far: Papers Please style guest info checks,
  Cooking Mama style towel and sheet folding, Diner Dash style amenity delivery. More to come.
- **Progression:** money buys hotel upgrades, cosmetics and staff hires. You start short staffed with only a few rooms
  and do everything yourself; hiring lets you choose where to focus. Random special events keep days fresh.
- **Haunted hotel** (Aaron, Dec 19 2026): the hotel is definitely haunted. Ghosts are one of the dungeon enemies, and
  they sometimes bother guests during the day, which triggers special events.
  Idea (Aaron, Dec 19 2026): you can befriend a ghost and it joins the hotel staff.
- **Main character** (Aaron, Dec 19 2026): a simple base "little guy" in a bellhop style white shirt, black tie and black pants.
  You unlock clothes and hairstyles to make him your own; they swap onto the same cutout rig (one texture slot per body part,
  hair split into front and back layers). Sketch: [concept/hero_base_sketch.jpg](concept/hero_base_sketch.jpg) (bald base, and one with hair and a ponytail).
  Character creation (Aaron, Dec 19 2026): at the start you pick one of the two base bodies from the sketch
  (how you want to present yourself), plus hair color and skin color. More bodies and styles unlock as you go.
  Art implication: keep line art and color fills on SEPARATE layers per part, so skin and hair can be tinted in Godot
  (modulate, or a palette swap shader) instead of drawing every color.
- **Demo size** (Aaron, Dec 30 2026): 5 micro games, 1 dungeon floor (about 8 shuffled rooms), 3 enemies plus 1 boss,
  3 upgrades, 1 staff hire. Details in DESIGN.md.
- **Dungeon view** (Aaron, Dec 30 2026): angled top down. Walk any direction, characters only face left or right (one rig, flipped).
- **Dungeon combat** (Aaron, Dec 30 2026): swing hotel gear and dodge roll. The starter weapon, and the only one in the demo, is a broom. No parry in the demo, maybe an upgrade later.
- **Ending a run** (Aaron, Dec 30 2026): leave through an exit with all your loot, or get knocked out and keep half.
- **Day and night connection** (Aaron, Dec 30 2026), all three plus shared money: good shifts give a night perk, catacomb finds fix
  hotel problems, and ghosts you skip prank the next day. Small demo versions are proposed in DESIGN.md.
- **Demo micro games** (Aaron, Dec 30 2026): check the ID, fold the towel, room service dash, plunge the toilet, too many bags.
- **Demo cast** (Aaron, Dec 30 2026): basic ghost, a bat that drops things, a bone pile that rebuilds itself once, the boss is
  The Guest Who Never Checked Out, and the staff hire is the befriended ghost.
- **No ending** for now: the goal is to make the hotel as nice and cool as possible.
- Hobby project for learning. Shipping is not required. Start small.

## Phase: building milestone 1 (since Dec 30 2026)
- The planning phase produced [DESIGN.md](DESIGN.md): demo scope plus a 9 milestone build roadmap, approved by Aaron.
- Milestone 1 is one gray box dungeon room. **Aaron writes this code** and Claude guides one small step at a time,
  like the rig. Don't write it for Aaron unless asked.
- Placeholder art (Aaron, Jan 2 2027): Aaron draws simple 2 frame art to replace the gray boxes. It lives in `art/placeholder/`.
  Frames are 240 x 256, feet on the bottom edge. The player faces right (flip in code for left). Use a sprite node
  at scale 0.25 and position (0, -32), which puts the feet on the node's origin.
  `broom.png` is 288 x 96 and points right: a child of Broom at scale 0.25 and position (45, 0) lines it up with the hit shape.
- Engine: still Godot 4.7.2, GDScript.
- Art style DECIDED for now (Dec 19 2026): hand drawn (Flash/webcomic look, Aaron's background) with cutout rigs
  (draw body parts once, animate them with Godot's Skeleton2D / bones instead of frame by frame). Aaron is still sketching.
  Test it on the micro games first, since they are tiny. Pixel art stays the fallback.

## Godot project and rigging (Dec 19 2026)
- The Godot 4.7.2 project now lives at the repo root (`project.godot`). `archive/.gdignore` makes Godot skip the old game.
- Rig approach DECIDED: Skeleton2D + Bone2D with **Polygon2D skinning**, so limbs bend like noodles (rubber hose look).
  Rigid parts (head, torso, hands, feet) just sit on bones. Aaron builds it himself in the editor with step by step guidance.
- Practice character art goes in `art/characters/test_guy/` (naming table in its README): full canvas Procreate PNG export,
  one fill (pure white, tinted in Godot) + one line PNG per part, plus a red `pivots.png` dots layer marking joints.
- Meshes for bendy pieces (Aaron, Dec 26 2026): do NOT hand trace them. Use `tools/auto_mesh_limb.gd`: select the piece's fill
  Polygon2D (it only needs a texture), open the script in the Script editor, File > Run. It makes the outline, quad ladder and
  weights, and updates the matching line node (`X_Fill` + `X_Line`, `x_fill.png` + `x_line.png`); a brand new piece gets its line
  node created. It guesses the bones: two for a limb, else the bone the piece is named after (Head, Torso, Hip), else the
  nearest one. Ctrl/Cmd+click bones too to choose them (one bone = stiff piece, two or more in a row = bendy). Rerun it after
  changing art or moving a joint. Works from the rest pose, so the current pose doesn't matter. Logic in `tools/limb_mesher.gd`,
  test: `godot --headless -s tests/test_limb_mesher.gd`.
- Pieces that never bend (head, hip, hats, props) can also be a plain sprite on a bone, but the tool meshes them fine too.
- `tools/auto_weight_limb.gd` only redoes the weights of a mesh you shaped by hand (select it in rest pose, File > Run).
- Extreme bends (Aaron, Dec 20 2026): limbs stay 2 bones; keep normal bends under ~90 degrees. For extreme poses (hug, carrying
  a tray) swap in a separately drawn bent limb piece instead of folding the mesh (classic Flash trick).
- Outfits (Aaron, Dec 21 2026): OVERLAY approach. The bald base body stays intact; each clothing piece is its own skinned
  Polygon2D on the same bones (line + fill, white fills for tinting), shown or hidden per outfit. Baggy clothes are planned,
  so clothing gets its own bigger meshes instead of reusing the body meshes. Draw outfits on the same canvas and T pose.
  Body parts a piece fully covers are HIDDEN while it is worn: `characters/outfit.gd` on the outfit node, list them in `hides`.
  Draw order uses z_index (see art/characters/test_guy/outfits/bellhop/README.md).
- Mac setup: clone the repo locally (GitHub Desktop is easiest) and open `project.godot` in Godot.

## Open questions
- Why the hotel has tunnels under it in the story.
- Target hardware: the Retroid Pocket (landscape) was the plan for Parry the Moon; confirm it still applies.

## How we work
- Claude edits the repo directly, tests headless, exports, and pushes to main. Explain each change: what code, what it does, why.
- Aaron's preferences: ask clarifying questions before detailed answers, offer several choices, challenge him if he is wrong,
  no em or en dashes, emoticons are fine outside school and work.
- Commits end with the attribution lines the session gives. Aaron sometimes commits too; always `git pull --rebase` first.

## Repo layout
- Repo renamed from parry-the-moon to night-shift (Dec 19 2026). Old GitHub URLs redirect.
- `archive/parry-the-moon/` holds the whole old game (Godot project, art, web build, 3DS port, its NOTES.md).
  Commit 2acd2e2 is the last commit before the move (the full history is kept in git).
- The old GitHub Actions (Android APK build, 3DS build) were moved to `archive/parry-the-moon/github-workflows/`,
  so they no longer run. The old `android-latest` release still exists.
- GitHub Pages still serves from the repo root, so the old web build now lives at `/archive/parry-the-moon/`
  (https://thisisntaron.github.io/night-shift/archive/parry-the-moon/). The old parry-the-moon Pages URL stops working.
- When the new Godot project starts at the root, add an empty `.gdignore` inside `archive/` so Godot skips the old project.
