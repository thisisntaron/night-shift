## Checks the auto mesh tool on the test guy's real art. Run from the project folder:
##   godot --headless -s tests/test_limb_mesher.gd
extends SceneTree

const ART := "res://art/characters/test_guy/"
const LIMBS := {
	"leg_L": "Thigh_L", "leg_R": "Thigh_R", "arm_L": "UpperArm_L", "arm_R": "UpperArm_R",
	"outfits/bellhop/pants_leg_L": "Thigh_L", "outfits/bellhop/sleeve_R": "UpperArm_R",
}
## Stiff pieces: art, node name, the one bone they should land on.
const STIFF := [
	["head", "Head_Fill", "Head"], ["torso", "Torso_Fill", "Torso"], ["hip", "Hip_Fill", "Hips"],
	["outfits/bellhop/pants_hip", "pant hip_fill", "Hips"], ["outfits/bellhop/shirt", "shirt_fill", "Torso"],
]

var failed := 0


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var guy: Node = load("res://characters/test_guy/test_guy.tscn").instantiate()
	root.add_child(guy)
	var skel: Skeleton2D = guy.get_node("Skeleton2D")
	var poly := Polygon2D.new()
	guy.get_node("Body").add_child(poly)

	for part: String in LIMBS:
		var art := _art(part)
		var mesh := LimbMesher.build(poly, skel, art)
		_check(not mesh.has("error"), part + " builds")
		if mesh.has("error"):
			continue
		_check(mesh.report.contains(LIMBS[part] + " +"), part + " picks the right bones")
		_check(_uncovered(art, mesh) == 0, part + " covers all of its ink")
		_check(_weights_add_up(mesh), part + " weights add up to 1")

		# The pose must not matter, only the rest pose does.
		var thigh: Bone2D = skel.get_node("Hips/Thigh_R")
		thigh.rotation += 0.7
		_check(LimbMesher.build(poly, skel, art).polygon == mesh.polygon, part + " ignores the current pose")
		thigh.rotation -= 0.7

	for row: Array in STIFF:
		var art := _art(row[0])
		poly.name = row[1]
		var guessed := LimbMesher.build(poly, skel, art)
		_check(guessed.get("report", "").ends_with("on " + row[2]), row[0] + " lands on " + row[2])
		_check(_uncovered(art, guessed) == 0 and _weights_add_up(guessed), row[0] + " covers all of its ink")
		var bone: Array[Bone2D] = [skel.find_child(row[2])]
		var chosen := LimbMesher.build(poly, skel, art, bone)
		_check(chosen.get("polygon") == guessed.polygon, row[0] + " is the same with the bone selected")
	var split: Array[Bone2D] = [skel.get_node("Hips/Torso/Head"), skel.get_node("Hips/Thigh_R")]
	_check(LimbMesher.build(poly, skel, _art("head"), split).has("error"), "unconnected bones are refused")

	print("FAILED: %d" % failed if failed else "All good")
	guy.free()
	quit(1 if failed else 0)


func _check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	if not ok:
		failed += 1


func _art(part: String) -> Array[Texture2D]:
	var out: Array[Texture2D] = [load(ART + part + "_fill.png")]
	var line := LimbMesher.line_path_for(out[0])
	if line != "":
		out.append(load(line))
	return out


## Counts ink pixels that no quad of the mesh covers.
func _uncovered(art: Array[Texture2D], mesh: Dictionary) -> int:
	var quads: Array[PackedVector2Array] = []
	for q: PackedInt32Array in mesh.polygons:
		var corners := PackedVector2Array()
		for i in q:
			corners.append(mesh.polygon[i])
		quads.append(corners)
	var missed := 0
	for p: Vector2 in LimbMesher._read_ink(art).pixels:
		if not quads.any(func(c): return Geometry2D.is_point_in_polygon(p, c)):
			missed += 1
	return missed


func _weights_add_up(mesh: Dictionary) -> bool:
	for i in mesh.polygon.size():
		var total := 0.0
		for k in range(1, mesh.bones.size(), 2):
			total += mesh.bones[k][i]
		if not is_equal_approx(total, 1.0):
			return false
	return true
