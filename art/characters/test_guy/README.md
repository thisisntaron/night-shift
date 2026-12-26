# Test guy (rig practice)

Drop the Procreate layer PNGs here (Share > PNG Files, full canvas, so every part keeps its position).

One fill + one line PNG per part. Fills in pure white (they get tinted in Godot), lines in black.

| Part | Files |
|---|---|
| head | head_fill.png, head_line.png |
| torso (include a hip piece that covers the tops of the legs) | torso_fill.png, torso_line.png |
| arm, screen left / right | arm_L_*.png, arm_R_*.png |
| hand, screen left / right (optional, keeps them round when arms bend) | hand_L_*.png, hand_R_*.png |
| leg, screen left / right | leg_L_*.png, leg_R_*.png |
| foot, screen left / right (optional) | foot_L_*.png, foot_R_*.png |
| pivot dots (red, not shown in game) | pivots.png |

## Current files (rig v2, Dec 21 2026, canvas 958x949, T pose)
Cleaner redraw. The hip is fill only (no line). hip_line.png is the old open-bottom line, kept only until the Hip_Line node
is deleted from the scene. Pivot dots in canvas pixels (x, y). "L" = screen left. v2 dots have no elbows or knees.

| Joint | L | R |
|---|---|---|
| neck | 477, 363 | |
| shoulder | 410, 389 | 540, 389 |
| hip center | 484, 580 | |
| hip | 415, 604 | 534, 602 (leg moved 11 px left by eye, Dec 26) |
| elbow (v1, arms barely changed) | 254, 394 | 705, 391 |
