extends CharacterBody2D

@export var speed := 400.0
@export var swing_time := 0.2
@export var roll_speed := 700.0
@export var roll_time := 0.3
@export var roll_cooldown := 0.4
@export var health := 3
@export var safe_time := 1.0
@export var knockback := 700.0
@export var knock_time := 0.15

var facing := Vector2.RIGHT
var swinging:= false
var rolling := false
var can_roll := true
var invincible := false
var knocked := false

@onready var broom: Area2D = $Broom
@onready var hurtbox: Area2D = $Hurtbox
@onready var health_label: Label = $HealthLabel

func _ready() -> void:
	broom.hide()
	broom.monitoring = false
	health_label.text = str(health)

func _physics_process(_delta: float) -> void:
	if rolling or knocked:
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
		
	if hurtbox.has_overlapping_bodies() and not invincible:
		hurt()
	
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

func hurt() -> void:
	health -=1
	health_label.text = str(health)
	if health <=0:
		get_tree().reload_current_scene()
		return
	invincible = true
	modulate = Color.RED
	var ghost := hurtbox.get_overlapping_bodies()[0]
	velocity = ghost.global_position.direction_to(global_position) * knockback
	knocked = true
	await get_tree().create_timer(knock_time).timeout
	knocked = false
	await get_tree().create_timer(safe_time).timeout
	modulate = Color.WHITE
	invincible = false
	
