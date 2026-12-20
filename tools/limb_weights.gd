## Sets smooth skin weights on a Polygon2D limb (two bones: upper + lower).
## Used by auto_weight_limb.gd (the editor button) and by the headless test.
class_name LimbWeights
extends RefCounted

## Auto-picks the limb's two bones (a parent bone and its end-of-chain child, like
## UpperArm_L + Forearm_L) by finding the pair whose bones run closest through the mesh.
## blend_px: how far (in pixels, each side of the joint) the bend fades between the bones.
## Returns a short report string.
static func apply(poly: Polygon2D, blend_px: float = 40.0) -> String:
	var skel := poly.get_node_or_null(poly.skeleton) as Skeleton2D
	if skel == null:
		return "%s: set its Skeleton property first" % poly.name
	if poly.polygon.is_empty():
		return "%s: has no points yet" % poly.name

	# Make sure every skeleton bone is in the polygon's bone list (like Sync Bones).
	var listed := {}
	for i in poly.get_bone_count():
		listed[str(poly.get_bone_path(i))] = i
	for b in _all_bones(skel):
		var p := str(skel.get_path_to(b))
		if not listed.has(p):
			poly.add_bone(NodePath(p), PackedFloat32Array())
			listed[p] = poly.get_bone_count() - 1

	# Vertices in global space (skeleton should be in its rest pose).
	var verts: Array[Vector2] = []
	for v in poly.polygon:
		verts.append(poly.to_global(v))

	# Pick the (upper, lower) pair that fits the mesh best.
	var best_upper: Bone2D
	var best_lower: Bone2D
	var best_score := INF
	for lower in _all_bones(skel):
		var upper := lower.get_parent() as Bone2D
		if upper == null or _has_child_bone(lower):
			continue
		var a := upper.global_position
		var j := lower.global_position
		var tip := lower.to_global(Vector2.RIGHT.rotated(lower.get_bone_angle()) * lower.get_length())
		var score := 0.0
		for v in verts:
			score += minf(_seg_dist(v, a, j), _seg_dist(v, j, tip))
		if score < best_score:
			best_score = score
			best_upper = upper
			best_lower = lower
	if best_lower == null:
		return "%s: no upper/lower bone pair found" % poly.name

	# Weight = how far past the joint each point is, along the upper bone's direction,
	# faded smoothly over blend_px on each side. Upper + lower always add up to 1.
	var joint := best_lower.global_position
	var dir := (joint - best_upper.global_position).normalized()
	var n := verts.size()
	var w_upper := PackedFloat32Array()
	var w_lower := PackedFloat32Array()
	w_upper.resize(n)
	w_lower.resize(n)
	for k in n:
		var t := (verts[k] - joint).dot(dir)
		var wl := smoothstep(-blend_px, blend_px, t)
		w_lower[k] = wl
		w_upper[k] = 1.0 - wl

	var zeros := PackedFloat32Array()
	zeros.resize(n)
	var up_path := str(skel.get_path_to(best_upper))
	var lo_path := str(skel.get_path_to(best_lower))
	for i in poly.get_bone_count():
		var p := str(poly.get_bone_path(i))
		if p == up_path:
			poly.set_bone_weights(i, w_upper)
		elif p == lo_path:
			poly.set_bone_weights(i, w_lower)
		else:
			poly.set_bone_weights(i, zeros)
	return "%s: weighted to %s + %s (blend %d px)" % [poly.name, best_upper.name, best_lower.name, blend_px]


static func _all_bones(n: Node) -> Array[Bone2D]:
	var out: Array[Bone2D] = []
	for c in n.get_children():
		if c is Bone2D:
			out.append(c)
		out.append_array(_all_bones(c))
	return out


static func _has_child_bone(b: Node) -> bool:
	for c in b.get_children():
		if c is Bone2D:
			return true
	return false


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))
