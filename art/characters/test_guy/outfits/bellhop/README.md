# Bellhop outfit (default)

Overlay pieces for the test guy, same 958x949 canvas and T pose as the body. Fills white (tint in Godot), lines black.
Shoes are part of the pants leg line layers. The tie comes later as its own piece (automatic jiggle).

| Piece | Bone(s) | z_index |
|---|---|---|
| pants_leg_L / R | Thigh + Shin (ladder + auto weight tool) | 0 |
| pants_hip | Hips (rigid) | 1 |
| sleeve_L | UpperArm_L (rigid) | 2 |
| shirt | Torso (rigid) | 3 |
| sleeve_R | UpperArm_R (rigid) | 4 |

Body part z_index: legs 0, hip 1, arm_L 2, torso 3, arm_R 4, head 5. A clothing piece shares its body part's z and sits
lower in the scene tree (in the Outfit_Bellhop node), so it draws on top of that part but under the next one.
