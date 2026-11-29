
extends CharacterBody3D

@export var animation_player: AnimationPlayer
@export var move_speed: float = 3.0
@export var rotation_speed: float = 5.0
@export var attack_range: float = 1.0
@export var max_health: float = 50.0 
@export var attack_damage: float = 10.0
@export var attack_cooldown: float = 1.5

@onready var detection_area: Area3D = $DetectionArea
@onready var health_fill: MeshInstance3D = $HealthBar/Fill

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var player: CharacterBody3D = null
var current_health: float = 0.0
var attack_timer: float = 0.0
var is_attacking: bool = false
var attack_animation_timer: float = 0.0
var is_dead: bool = false


func _ready() -> void:
	current_health = max_health
	
	detection_area.body_entered.connect(_on_body_entered)
	detection_area.body_exited.connect(_on_body_exited)
	
	if animation_player:
		animation_player.animation_finished.connect(_on_animation_finished)
		animation_player.play("idle")


func _on_body_entered(body: Node3D) -> void:
	if body is CharacterBody3D and body.name == "player":
		player = body
		print("Enemy detected the player")


func _on_body_exited(body: Node3D) -> void:
	if body == player:
		player = null
		print("Enemy lost sight of player.")


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0
	
	if attack_timer > 0.0:
		attack_timer -= delta
		
	if is_attacking:
		attack_animation_timer -= delta
		if attack_animation_timer <= 0.0:
			is_attacking = false
		
	if player != null and is_instance_valid(player):
		var distance := global_position.distance_to(player.global_position)
		
		if is_attacking:
			velocity.x = 0.0
			velocity.z = 0.0
			
		elif distance > attack_range:
			var direction := player.global_position - global_position
			direction.y = 0.0
			direction = direction.normalized()

			velocity.x = direction.x * move_speed
			velocity.z = direction.z * move_speed

			var target_angle := atan2(-direction.x, -direction.z)

			rotation.y = lerp_angle(
				rotation.y,
				target_angle,
				rotation_speed * delta
			)
			play_animation("walk")

		else:
			velocity.x = 0.0
			velocity.z = 0.0
			
			if attack_timer <= 0.0:
				attack()
				attack_timer = attack_cooldown
				print("enemy is within attack range!")
			else:
				play_animation("idle")

	else:
		velocity.x = move_toward(velocity.x, 0.0, move_speed)
		velocity.z = move_toward(velocity.z, 0.0, move_speed)
		
		if not is_attacking:
			play_animation("idle")
			
	move_and_slide()
	
func take_damage(amount: float) -> void:
	if is_dead:
		return
	
	current_health -= amount
	current_health = max(current_health, 0.0)
	update_health_bar()
	print("enemy health: ", current_health)
	
	if current_health <= 0:
		die()
		
func die() -> void:
	if is_dead:
		return
	
	is_dead = true
	player = null
	velocity = Vector3.ZERO
	
	detection_area.set_deferred("monitoring", false)
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	print("enemy defeated")
	
	if animation_player and animation_player.has_animation("die"):
		animation_player.play("die")
		await animation_player.animation_finished
		
	queue_free()
	
func attack() -> void:
	if is_attacking or not is_instance_valid(player):
		return
	is_attacking = true
	attack_timer = attack_cooldown
	
	if animation_player:
		attack_animation_timer = animation_player.get_animation("attack-melee-right").length
	else:
		attack_animation_timer = 0.8
	play_animation("attack-melee-right")
	print("enemy attacks the player!")
	player.take_damage(attack_damage)
		
func play_animation(animation_name: String) -> void:
	if animation_player == null:
		return
		
	if animation_player.current_animation != animation_name:
		animation_player.play(animation_name)
		
func _on_animation_finished(animation_name: StringName) -> void:
	if animation_name == "attack-melee-right":
		is_attacking = false
		
func update_health_bar() -> void:
	var health_ratio: float = current_health / max_health
	health_fill.scale.x = health_ratio
	health_fill.position.x = -0.6 * (1.0 - health_ratio)
