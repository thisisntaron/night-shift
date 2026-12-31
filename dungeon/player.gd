extends CharacterBody2D

@export var speed := 300.0
@export var swing_time := 0.2
@export var roll_speed := 700.0
@export var roll_time := 0.3
@export var roll_cooldown := 0.4

var facing := Vector2.RIGHT
var swinging:= false
var rolling := false
var can_roll := true

@onready var broom: Area2D = $Broom

func _ready() -> void:
	broom.hide()
	broom.monitoring = false

func _physics_process(_delta: float) -> void:
	if rolling:
		move_and_slide()
		return
	var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if direction != Vector2.ZERO:
		facing = direction
	velocity = direction * speed
	move_and_slide()
	
	if Input.is_action_just_pressed("swing") and not swinging: 
		swing()
	
	if Input.is_action_just_pressed("roll") and can_roll and not swinging:
		roll()
		
func swing() -> void:
	swinging = true
	broom.show()
	broom.monitoring = true
	broom.rotation = facing.angle() - deg_to_rad(60)
	var tween := create_tween()
	tween.tween_property(broom, "rotation", facing.angle() + deg_to_rad(60), swing_time)
	await tween.finished
	broom.hide()
	broom.monitoring = false
	swinging = false

func _on_broom_body_entered(body: Node2D) -> void:
	if body.has_method("hit"):
		body.hit()

func roll() -> void:
	rolling = true
	can_roll = false
	velocity = facing.normalized() * roll_speed
	modulate.a = 0.5
	await get_tree().create_timer(roll_time).timeout
	modulate.a = 1.0
	rolling = false
	await get_tree().create_timer(roll_cooldown).timeout
	can_roll = true
