extends CharacterBody2D

@export var speed := 120.0
@export var health := 3
@export var knockback := 500.0
@export var personal_space := 40.0

var stunned := false

@onready var player: Node2D = get_tree().get_first_node_in_group("player")

func _physics_process(delta: float) -> void:
	if not stunned:
		var chase := global_position.direction_to(player.global_position)
		velocity = (chase + push_apart()) * speed
	move_and_slide()

func hit() -> void:
	health -= 1
	if health <= 0:
		queue_free()
		return
	stunned = true
	velocity = player.global_position.direction_to(global_position) * knockback
	modulate = Color.RED
	await get_tree().create_timer(0.2).timeout
	modulate = Color.WHITE
	stunned = false

func push_apart() -> Vector2:
	var push := Vector2.ZERO
	for other in get_tree().get_nodes_in_group("ghosts"):
		var gap := global_position.distance_to(other.global_position)
		if other != self and gap < personal_space:
			push += other.global_position.direction_to(global_position) * (1.0 - gap / personal_space) * 2
	return push
