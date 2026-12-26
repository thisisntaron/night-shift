## Editor button: makes the whole mesh for a piece (outline, ladder, weights, line copy).
##
## 1. Select the piece's fill Polygon2D (e.g. LegR_Fill). It only needs a Texture.
## 2. Open this file in the Script editor and press File > Run (Ctrl+Shift+X / Cmd+Shift+X).
## It guesses the bones: two for a limb, one for a stiff piece like the head. To choose them yourself, Ctrl/Cmd+click the bones as well:
## one bone = stiff piece, two or more in a row = bendy piece.
## The matching line node is updated too. A brand new piece also gets its line node created; a piece
## that already has a mesh and no line (like the hip) is left lineless on purpose. Undo with Ctrl+Z / Cmd+Z.
@tool
extends EditorScript

## How far the bend fades on each side of a joint, in pixels. Bigger = softer, noodlier bend.
const BLEND_PX := 40.0


func _run() -> void:
	var fills: Array[Polygon2D] = []
	var bones: Array[Bone2D] = []
	for n in EditorInterface.get_selection().get_selected_nodes():
		if n is Bone2D:
			bones.append(n)
		elif n is Polygon2D:
			var fill := _fill_for(n)
			if not fills.has(fill):
				fills.append(fill)
	if fills.is_empty():
		print("Auto mesh: select a piece's fill Polygon2D first.")
		return
	for fill in fills:
		_mesh_piece(fill, bones)


func _mesh_piece(fill: Polygon2D, bones: Array[Bone2D]) -> void:
	var root := EditorInterface.get_edited_scene_root()
	if fill.texture == null:
		print("Auto mesh: %s: give it a Texture first." % fill.name)
		return
	var skel := fill.get_node_or_null(fill.skeleton) as Skeleton2D
	if skel == null:
		var found := root.find_children("*", "Skeleton2D")
		if found.size() != 1:
			print("Auto mesh: %s: set its Skeleton property first." % fill.name)
			return
		skel = found[0]

	# The line art shares the fill's mesh, so the mesh has to cover both.
	var line := _sibling(fill, "_fill", "_line")
	var line_tex: Texture2D = line.texture if line else null
	if line_tex == null and (line or fill.polygon.is_empty()):
		var path := LimbMesher.line_path_for(fill.texture)
		if path != "":
			line_tex = load(path)
	var art: Array[Texture2D] = [fill.texture]
	if line_tex:
		art.append(line_tex)

	var mesh := LimbMesher.build(fill, skel, art, bones, BLEND_PX)
	if mesh.has("error"):
		print("Auto mesh: %s: %s." % [fill.name, mesh.error])
		return

	var skel_path := fill.get_path_to(skel)
	var ur := EditorInterface.get_editor_undo_redo()
	ur.create_action("Auto mesh " + fill.name, UndoRedo.MERGE_DISABLE, root)
	_set_mesh(ur, fill, skel_path, mesh)
	if line:
		if line.texture == null:
			ur.add_do_property(line, "texture", line_tex)
			ur.add_undo_property(line, "texture", null)
		ur.add_do_property(line, "transform", fill.transform)
		ur.add_undo_property(line, "transform", line.transform)
		_set_mesh(ur, line, skel_path, mesh)
	elif line_tex:
		line = Polygon2D.new()
		line.name = _swap_ending(fill.name, "_fill", "_line")
		line.texture = line_tex
		line.transform = fill.transform
		line.z_index = fill.z_index
		line.z_as_relative = fill.z_as_relative
		ur.add_do_method(fill, "add_sibling", line, true)
		ur.add_do_property(line, "owner", root)
		ur.add_do_reference(line)
		_set_mesh(ur, line, skel_path, mesh)
		ur.add_undo_method(fill.get_parent(), "remove_child", line)
	ur.commit_action()

	print("Auto mesh: %s%s: %s" % [fill.name, " and its line" if line else " (no line art found)", mesh.report])
	for w in mesh.warnings:
		print("   Heads up: ", w, ".")


## Queues the new mesh values with their old ones for undo.
func _set_mesh(ur: EditorUndoRedoManager, poly: Polygon2D, skel_path: NodePath, mesh: Dictionary) -> void:
	var values := {
		"skeleton": skel_path,
		"offset": Vector2.ZERO,
		"texture_offset": Vector2.ZERO,
		"texture_scale": Vector2.ONE,
		"texture_rotation": 0.0,
		"internal_vertex_count": 0,
		"polygon": mesh.polygon,
		"uv": mesh.polygon,
		"polygons": mesh.polygons,
		"bones": mesh.bones,
	}
	for key in values:
		ur.add_do_property(poly, key, values[key])
		ur.add_undo_property(poly, key, poly.get(key))


## If a line node is selected, work from its fill instead.
func _fill_for(poly: Polygon2D) -> Polygon2D:
	var fill := _sibling(poly, "_line", "_fill")
	return fill if fill else poly


## The node next to this one with the other ending: LegR_Fill -> LegR_Line. Upper or lower case.
func _sibling(poly: Polygon2D, from: String, to: String) -> Polygon2D:
	if not str(poly.name).to_lower().ends_with(from):
		return null
	var wanted := _swap_ending(poly.name, from, to).to_lower()
	for n in poly.get_parent().get_children():
		if n is Polygon2D and str(n.name).to_lower() == wanted:
			return n
	return null


func _swap_ending(text: String, from: String, to: String) -> String:
	if not text.to_lower().ends_with(from):
		return text + to
	var stem := text.left(-from.length())
	# Keep the naming style: LegR_Fill -> LegR_Line, shirt_fill -> shirt_line.
	var capital := text[stem.length() + 1] == text[stem.length() + 1].to_upper()
	return stem + ("_" + to.substr(1).capitalize() if capital else to)
