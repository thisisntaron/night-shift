extends CharacterBody2D

@export var speed := 120.0
@export var health := 3
@export var knockback := 500.0

var stunned := false

@onready var player: Node2D = get_tree().get_first_node_in_group("player")

func _physics_process(delta: float) -> void:
	if not stunned:
		velocity = global_position.direction_to(player.global_position) * speed 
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
