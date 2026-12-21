## Put this on an outfit node (e.g. Outfit_Bellhop). In the Inspector, add the body parts
## this outfit fully covers to "Hides" (e.g. Hip_Fill, Hip_Line). While the outfit is
## visible those parts are hidden; when it is hidden they come back. Works in the editor too
## (toggle the outfit's eye icon). If several outfits hide the same part, it stays hidden
## until none of them are showing.
@tool
class_name Outfit
extends Node2D

const GROUP := &"outfits"

## Body parts this outfit covers completely.
@export var hides: Array[Node2D] = []:
	set(value):
		# When a part is removed from the list, make sure it is not left hidden.
		var removed := hides.filter(func(n): return not value.has(n))
		hides = value
		for n in removed:
			if is_instance_valid(n):
				n.visible = true
		_refresh_all()


func _enter_tree() -> void:
	add_to_group(GROUP)
	_refresh_all.call_deferred()


func _exit_tree() -> void:
	remove_from_group(GROUP)
	_refresh_all.call_deferred()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		_refresh_all()


## Recomputes visibility for every part any outfit can hide.
func _refresh_all() -> void:
	if not is_inside_tree():
		return
	var covered := {}
	var all_parts := {}
	for o in get_tree().get_nodes_in_group(GROUP):
		if not (o is Outfit):
			continue
		for part in o.hides:
			if not is_instance_valid(part):
				continue
			all_parts[part] = true
			if o.visible and o.is_inside_tree():
				covered[part] = true
	for part in all_parts:
		part.visible = not covered.has(part)
