## Editor button: select one or more limb Polygon2Ds (e.g. ArmL_Fill and ArmL_Line),
## put the skeleton in its rest pose, then open this file in the Script editor and
## press File > Run (Ctrl+Shift+X / Cmd+Shift+X). Undo with Ctrl+Z / Cmd+Z.
@tool
extends EditorScript

## How far the bend fades on each side of the joint, in pixels. Bigger = softer, noodlier bend.
const BLEND_PX := 40.0

func _run() -> void:
	var picked := EditorInterface.get_selection().get_selected_nodes()
	var polys := picked.filter(func(n): return n is Polygon2D)
	if polys.is_empty():
		print("Auto weight: select a limb Polygon2D first.")
		return
	var ur := EditorInterface.get_editor_undo_redo()
	ur.create_action("Auto weight limb")
	for poly: Polygon2D in polys:
		ur.add_undo_property(poly, "bones", poly.get("bones"))
		print("Auto weight: ", LimbWeights.apply(poly, BLEND_PX))
		ur.add_do_property(poly, "bones", poly.get("bones"))
	ur.commit_action(false)
