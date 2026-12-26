## Builds a whole bendy mesh for one cutout piece: outline, quad ladder, UVs and bone weights.
## Used by auto_mesh_limb.gd (the editor button) and by tests/test_limb_mesher.gd.
##
## How it works: it walks along the bones from one end of the drawing to the other and drops a
## "rung" across the piece every so often. Each rung is just wide enough to cover the ink around it.
## The rung ends are the outline points, and the space between two rungs is one quad.
## Everything is measured from the skeleton's REST pose, so it does not matter how he is posed.
class_name LimbMesher
extends RefCounted

## Distance between rungs, in pixels: far from a joint, and close to one (where it bends).
const RUNG_GAP := 34.0
const RUNG_GAP_AT_JOINT := 14.0
## Empty space kept around the drawing so the outline never clips the ink.
const PADDING := 5.0
## Pixels fainter than this (0 to 255) count as empty.
const ALPHA_MIN := 12
## Loose marks smaller than this many pixels are treated as stray specks and ignored.
const SPECK_PIXELS := 60
## Auto guess only accepts a limb if the ink is this close to the bones (share of limb length).
const MAX_LIMB_FATNESS := 0.2


## Works out the mesh. Changes nothing in the scene.
## art: every texture the mesh has to cover (fill, and line if there is one), same canvas size.
## picked: the bones to use, or empty to guess them. One bone = stiff, two or more = bendy.
## Returns {error} or {polygon, polygons, bones, report, warnings}.
static func build(poly: Polygon2D, skel: Skeleton2D, art: Array[Texture2D],
		picked: Array[Bone2D] = [], blend_px: float = 40.0) -> Dictionary:
	var ink := _read_ink(art)
	if ink.has("error"):
		return ink
	var pixels: PackedVector2Array = ink.pixels
	var warnings: PackedStringArray = ink.warnings

	# Bones live in skeleton space, the drawing lives in the polygon's own space.
	var to_poly := poly.get_global_transform().affine_inverse() * skel.get_global_transform()
	var chain: Array[Bone2D] = []
	if not picked.is_empty():
		chain = _sort_chain(picked)
		if chain.is_empty():
			return {"error": "the selected bones must form one chain, each one the parent of the next"}
	else:
		chain = _guess_limb(pixels, skel, to_poly)
		if chain.is_empty():
			chain = _bone_named_like(poly.name, skel)
		if chain.is_empty():
			chain = _nearest_bone(pixels, skel, to_poly)
			if chain.is_empty():
				return {"error": "the skeleton has no bones"}
			warnings.append("not a limb, so I attached it to the nearest bone, %s. If that's wrong, select the right bone too and run it again" % chain[0].name)

	var spine := _spine(chain, to_poly)
	for i in spine.size() - 1:
		if spine[i].distance_to(spine[i + 1]) < 1.0:
			return {"error": "bone %s has no length, set its Length in the Inspector" % chain[i].name}
	var joints := _joint_distances(spine)

	var rungs := _place_rungs(pixels, spine, joints, blend_px)
	_fit_widths(pixels, rungs)
	var n := rungs.size()

	# Outline: down one side, back up the other. Point i and point (2n - 1 - i) share a rung.
	var points := PackedVector2Array()
	points.resize(n * 2)
	var along := PackedFloat32Array()
	along.resize(n * 2)
	for i in n:
		var r: Dictionary = rungs[i]
		points[i] = r.center + r.across * r.lo
		points[2 * n - 1 - i] = r.center + r.across * r.hi
		along[i] = r.along
		along[2 * n - 1 - i] = r.along
	var quads: Array = []
	for i in n - 1:
		quads.append(PackedInt32Array([i, i + 1, 2 * n - 2 - i, 2 * n - 1 - i]))

	warnings.append_array(_check_joints(chain, joints, rungs))
	if _has_folded_quad(points, quads):
		warnings.append("some rungs cross each other, the drawing is probably bent too sharply at a joint. Redraw it straighter")

	var names := PackedStringArray()
	for b in chain:
		names.append(b.name)
	return {
		"polygon": points,
		"polygons": quads,
		"bones": _weights(skel, chain, joints, along, blend_px),
		"report": "%d points, %d quads, on %s" % [n * 2, n - 1, " + ".join(names)],
		"warnings": warnings,
	}


## The spot to look for a piece's line art: leg_R_fill.png -> leg_R_line.png. "" if there is none.
static func line_path_for(fill: Texture2D) -> String:
	var path := fill.resource_path
	var base := path.get_basename()
	if not base.to_lower().ends_with("_fill"):
		return ""
	var line := base.left(-4) + "line." + path.get_extension()
	return line if ResourceLoader.exists(line) else ""


# --- Reading the drawing ---

## Collects the inked pixels of all the art together, minus stray specks.
static func _read_ink(art: Array[Texture2D]) -> Dictionary:
	var images: Array[Image] = []
	var area := Rect2i()
	for tex in art:
		var img := tex.get_image()
		if img == null:
			return {"error": "can't read the pixels of its texture"}
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		if not images.is_empty() and img.get_size() != images[0].get_size():
			return {"error": "fill and line PNGs are different sizes, export both on the same canvas"}
		images.append(img)
		var used := img.get_used_rect()
		if used.has_area():
			area = area.merge(used) if area.has_area() else used
	if not area.has_area():
		return {"error": "its texture is empty"}

	var warnings := PackedStringArray()
	if area.size == images[0].get_size():
		warnings.append("the drawing fills its whole canvas. Was the Procreate background left on?")

	var w := area.size.x
	var h := area.size.y
	var solid := PackedByteArray()
	solid.resize(w * h)
	for img in images:
		var data := img.get_region(area).get_data()
		for i in w * h:
			if data[i * 4 + 3] >= ALPHA_MIN:
				solid[i] = 1

	# Flood fill each separate blob of ink, keeping the ones that are not just specks.
	var pixels := PackedVector2Array()
	var specks := 0
	var origin := Vector2(area.position) + Vector2(0.5, 0.5)
	for start in w * h:
		if solid[start] != 1:
			continue
		var blob := PackedInt32Array([start])
		solid[start] = 2
		var head := 0
		while head < blob.size():
			var at := blob[head]
			head += 1
			var x := at % w
			var y := at / w
			for ny in range(maxi(y - 1, 0), mini(y + 2, h)):
				for nx in range(maxi(x - 1, 0), mini(x + 2, w)):
					var next := ny * w + nx
					if solid[next] == 1:
						solid[next] = 2
						blob.append(next)
		if blob.size() < SPECK_PIXELS:
			specks += 1
			continue
		for at in blob:
			pixels.append(origin + Vector2(at % w, at / w))
	if pixels.is_empty():
		return {"error": "its texture only has tiny specks in it"}
	if specks > 0:
		warnings.append("ignored %d stray speck(s) in the art" % specks)
	return {"pixels": pixels, "warnings": warnings}


# --- Bones ---

## Finds the limb (an upper bone with a single end bone, like Thigh_R + Shin_R) closest to the ink.
static func _guess_limb(pixels: PackedVector2Array, skel: Skeleton2D, to_poly: Transform2D) -> Array[Bone2D]:
	var best: Array[Bone2D] = []
	var best_fatness := MAX_LIMB_FATNESS
	var step := maxi(1, pixels.size() / 1500)
	for lower in LimbWeights._all_bones(skel):
		var upper := lower.get_parent() as Bone2D
		if upper == null or LimbWeights._has_child_bone(lower) or _child_bones(upper).size() != 1:
			continue
		var pair: Array[Bone2D] = [upper, lower]
		var spine := _spine(pair, to_poly)
		var total := 0.0
		var count := 0
		for i in range(0, pixels.size(), step):
			total += minf(LimbWeights._seg_dist(pixels[i], spine[0], spine[1]),
					LimbWeights._seg_dist(pixels[i], spine[1], spine[2]))
			count += 1
		var fatness := total / count / maxf(1.0, spine[0].distance_to(spine[1]) + spine[1].distance_to(spine[2]))
		if fatness < best_fatness:
			best_fatness = fatness
			best = pair
	return best


## For stiff pieces: the bone the piece is named after (Head_Fill -> Head, "pant hip_fill" -> Hips).
static func _bone_named_like(piece: String, skel: Skeleton2D) -> Array[Bone2D]:
	for bone in LimbWeights._all_bones(skel):
		if piece.to_lower().contains(str(bone.name).to_lower().trim_suffix("s")):
			return [bone]
	return []


## For stiff pieces with any other name (a shirt, a hat): the bone closest to the ink.
static func _nearest_bone(pixels: PackedVector2Array, skel: Skeleton2D, to_poly: Transform2D) -> Array[Bone2D]:
	var best: Array[Bone2D] = []
	var best_total := INF
	var step := maxi(1, pixels.size() / 1500)
	for bone in LimbWeights._all_bones(skel):
		var single: Array[Bone2D] = [bone]
		var spine := _spine(single, to_poly)
		var total := 0.0
		for i in range(0, pixels.size(), step):
			total += LimbWeights._seg_dist(pixels[i], spine[0], spine[1])
		if total < best_total:
			best_total = total
			best = single
	return best


## Puts hand picked bones in parent to child order. Empty if they are not one chain.
static func _sort_chain(picked: Array[Bone2D]) -> Array[Bone2D]:
	var chain: Array[Bone2D] = []
	for b in picked:
		var parent := b.get_parent() as Bone2D
		if parent == null or not picked.has(parent):
			if not chain.is_empty():
				return []
			chain.append(b)
	while chain.size() < picked.size():
		var next := _child_bones(chain[-1]).filter(func(b): return picked.has(b))
		if next.size() != 1:
			return []
		chain.append(next[0])
	return chain


static func _child_bones(b: Bone2D) -> Array[Bone2D]:
	var out: Array[Bone2D] = []
	for c in b.get_children():
		if c is Bone2D:
			out.append(c)
	return out


## The rest pose bone line in the polygon's space: each bone's start, then the last bone's tip.
static func _spine(chain: Array[Bone2D], to_poly: Transform2D) -> PackedVector2Array:
	var out := PackedVector2Array()
	for b in chain:
		out.append(to_poly * b.get_skeleton_rest().origin)
	var last := chain[-1]
	var tip := Vector2.from_angle(last.get_bone_angle()) * last.get_length()
	# A bone that auto calculates its length points at its child, which may be posed. Use its rest.
	var kids := _child_bones(last)
	if last.get_autocalculate_length_and_angle() and not kids.is_empty():
		tip = kids[0].rest.origin
	out.append(to_poly * (last.get_skeleton_rest() * tip))
	return out


## How far along the spine each joint between two bones is.
static func _joint_distances(spine: PackedVector2Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var total := 0.0
	for i in range(1, spine.size() - 1):
		total += spine[i - 1].distance_to(spine[i])
		out.append(total)
	return out


# --- Rungs ---

static func _place_rungs(pixels: PackedVector2Array, spine: PackedVector2Array,
		joints: PackedFloat32Array, blend_px: float) -> Array[Dictionary]:
	# How far the ink reaches past both ends of the spine.
	var length := 0.0
	for i in spine.size() - 1:
		length += spine[i].distance_to(spine[i + 1])
	var first_dir := (spine[1] - spine[0]).normalized()
	var last_dir := (spine[-1] - spine[-2]).normalized()
	var from := INF
	var to := -INF
	for p in pixels:
		from = minf(from, (p - spine[0]).dot(first_dir))
		to = maxf(to, (p - spine[-1]).dot(last_dir))
	from -= PADDING
	to += length + PADDING

	# Rung positions: a tight, even group around every joint, wider gaps in between.
	var stops := PackedFloat32Array([from])
	for j in joints:
		var half := ceili(blend_px / RUNG_GAP_AT_JOINT)
		for k in range(-half, half + 1):
			var at := j + k * blend_px / half
			if at > stops[-1] + RUNG_GAP_AT_JOINT * 0.5 and at < to - RUNG_GAP_AT_JOINT * 0.5:
				stops.append(at)
	stops.append(to)

	var rungs: Array[Dictionary] = []
	for i in stops.size():
		if i > 0:
			var pieces := maxi(1, ceili((stops[i] - stops[i - 1]) / RUNG_GAP))
			for k in range(1, pieces):
				rungs.append(_rung(lerpf(stops[i - 1], stops[i], float(k) / pieces), spine, joints, blend_px))
		rungs.append(_rung(stops[i], spine, joints, blend_px))
	return rungs


static func _rung(along: float, spine: PackedVector2Array, joints: PackedFloat32Array, blend_px: float) -> Dictionary:
	var seg := 0
	while seg < joints.size() and along > joints[seg]:
		seg += 1
	var seg_start := joints[seg - 1] if seg > 0 else 0.0
	var center := spine[seg] + (spine[seg + 1] - spine[seg]).normalized() * (along - seg_start)
	# Turn the rung gradually if the limb was drawn bent.
	var angle := (spine[1] - spine[0]).angle()
	for j in joints.size():
		var turn := (spine[j + 1] - spine[j]).angle_to(spine[j + 2] - spine[j + 1])
		angle += turn * smoothstep(-blend_px, blend_px, along - joints[j])
	var dir := Vector2.from_angle(angle)
	return {"along": along, "center": center, "dir": dir, "across": dir.orthogonal(), "lo": INF, "hi": -INF}


## Makes every rung wide enough for the ink on both sides of it, so no pixel is cut off.
static func _fit_widths(pixels: PackedVector2Array, rungs: Array[Dictionary]) -> void:
	for p in pixels:
		# Find the two rungs this pixel sits between (halving search).
		var a := 0
		var b := rungs.size() - 1
		while b - a > 1:
			var mid := (a + b) / 2
			if (p - rungs[mid].center).dot(rungs[mid].dir) >= 0.0:
				a = mid
			else:
				b = mid
		for r: Dictionary in [rungs[a], rungs[b]]:
			var side: float = (p - r.center).dot(r.across)
			r.lo = minf(r.lo, side - PADDING)
			r.hi = maxf(r.hi, side + PADDING)
	# A gap in the drawing leaves rungs with no ink: borrow the width of the one before.
	for i in rungs.size():
		if rungs[i].lo > rungs[i].hi:
			rungs[i].lo = rungs[i - 1].lo if i > 0 else -PADDING
			rungs[i].hi = rungs[i - 1].hi if i > 0 else PADDING


## Warns when a joint is not in the middle of the drawing (bone in the wrong spot).
static func _check_joints(chain: Array[Bone2D], joints: PackedFloat32Array, rungs: Array[Dictionary]) -> PackedStringArray:
	var out := PackedStringArray()
	for j in joints.size():
		for r in rungs:
			if absf(r.along - joints[j]) > 0.5:
				continue
			var off: float = (r.lo + r.hi) / 2.0
			if absf(off) > (r.hi - r.lo) * 0.25:
				out.append("bone %s sits %d px away from the middle of the drawing, so either the bone or the art is in the wrong spot" % [chain[j + 1].name, roundi(absf(off))])
	return out


static func _has_folded_quad(points: PackedVector2Array, quads: Array) -> bool:
	for q: PackedInt32Array in quads:
		for k in 4:
			var a := points[q[k]]
			var b := points[q[(k + 1) % 4]]
			var c := points[q[(k + 2) % 4]]
			if (b - a).cross(c - b) > 0.0:
				return true
	return false


# --- Weights ---

## Same soft blend as limb_weights.gd, for any number of bones: each joint hands over from one
## bone to the next across blend_px on both sides. Both ends of a rung get the same weights.
static func _weights(skel: Skeleton2D, chain: Array[Bone2D], joints: PackedFloat32Array,
		along: PackedFloat32Array, blend_px: float) -> Array:
	var out := []
	for bone in LimbWeights._all_bones(skel):
		var w := PackedFloat32Array()
		w.resize(along.size())
		var k := chain.find(bone)
		if k >= 0:
			for i in along.size():
				var reached := 1.0 if k == 0 else smoothstep(-blend_px, blend_px, along[i] - joints[k - 1])
				var passed := 0.0 if k == joints.size() else smoothstep(-blend_px, blend_px, along[i] - joints[k])
				w[i] = maxf(0.0, reached - passed)
		out.append(skel.get_path_to(bone))
		out.append(w)
	return out
