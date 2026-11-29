extends CharacterBody3D

@export var speed: float = 5.0
@export var rotation_speed: float = 10.0
@export var max_health: float = 100.0


@onready var visuals: Node3D = $visuals
@onready var camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D
@onready var interaction_area: Area3D = $InteractionArea
@onready var animation_player: AnimationPlayer = $"visuals/character-male-a2/AnimationPlayer"
@onready var attack_area: Area3D = $AttackArea
@onready var fill: ColorRect = $"../HUD2/PlayerHealth/Fill"

var nearby_objects: Array[Node3D] = []
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var wood_count: int = 0
var current_health: float
var is_attacking: bool = false
var attack_damage: float = 20.0
var attack_cooldown: float = 0.8
var attack_timer = 0.0
var hit_enemies: Array[Node3D] = []
signal inventory_changed(wood_count: int)

func _ready() -> void:
	current_health = max_health
	update_health_bar()
	interaction_area.area_entered.connect(_on_area_entered)
	interaction_area.area_exited.connect(_on_area_exited)
	animation_player.animation_finished.connect(_on_animation_finished)
	attack_area.monitoring = true
	print("PLAYER INTERACTION READY")
	
func _physics_process(delta: float) -> void:
	if attack_timer > 0:
		attack_timer -= delta
	#get player input
	var input_dir := Input.get_vector(
	"move_left",
	"move_right",
	"move_foward",
	"move_backward"
	)
	var forward := -camera.global_basis.z
	var right := camera.global_basis.x
	
	forward.y = 0
	right.y = 0
	
	forward = forward.normalized()
	right = right.normalized()
	
	var direction := right * input_dir.x - forward * input_dir.y
	
	direction = direction.normalized()
	
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	
	if not is_on_floor():
		velocity.y -= gravity * delta
		
	if direction.length() > 0.1:
		var target_angle := atan2(-direction.x, -direction.z)
		visuals.rotation.y = lerp_angle(
			visuals.rotation.y,
			target_angle,
			rotation_speed * delta
		)
		
	move_and_slide()
	
	update_animation()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and not event.is_echo():
		interact()
		
	if event.is_action_pressed("attack") and not event.is_echo():
		attack()

func _on_area_entered(area: Area3D) -> void:
	print("AREA DETECTED: ", area.name)
	if area.name == "AttackArea":
		return
	var target := area.get_parent() as Node3D

	if target != null and target.has_method("interact"):
		if not nearby_objects.has(target):
			nearby_objects.append(target)

		print("INTERACTABLE OBJECT FOUND: ", target.name)

func _on_area_exited(area: Area3D) -> void:
	var target := area.get_parent() as Node3D

	if target != null:
		nearby_objects.erase(target)

func interact() -> void:
	print("OPTION PRESSED")

	if nearby_objects.is_empty():
		print("NO OBJECTS IN RANGE!")
		return

	var target := nearby_objects[0]

	if is_instance_valid(target):
		print("INTERACTING WITH: ", target.name)
		target.interact(self)
	else:
		nearby_objects.erase(target)
		
func attack() -> void:
	if is_attacking:
		return
		
	is_attacking = true
	attack_timer = attack_cooldown
	hit_enemies.clear()
	
	animation_player.play("attack-melee-right")
	await get_tree().create_timer(0.2).timeout
	
	if not is_inside_tree():
		return
	
	deal_attack_damage()
	print("Player Attacking!")
	
func deal_attack_damage() -> void:
	for body in attack_area.get_overlapping_bodies():
		if body.is_in_group("enemies") and body.has_method("take_damage"):
			if hit_enemies.has(body):
				continue
			
			hit_enemies.append(body)
			body.take_damage(attack_damage)
			print("Enemy hit")
	
func _on_animation_finished(animation_name: StringName) -> void:
	if animation_name == "attack-melee-right":
		is_attacking = false

func add_wood(amount: int) -> void:
	wood_count += amount
	inventory_changed.emit(wood_count)
	print("wood: ", wood_count)

func update_animation() -> void:
	if is_attacking:
		return
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	
	if horizontal_speed > 0.1:
		animation_player.play("walk")
	else:
			animation_player.play("idle")
			
func take_damage(amount: float) -> void:
	current_health -= amount
	current_health = max(current_health, 0.0)
	update_health_bar()
	
	print("Player health:", current_health)
	
	if current_health <= 0:
		print("player defeated!!")

func update_health_bar() -> void:
	var health_ratio: float = current_health / max_health
	fill.size.x = 220.0 * health_ratio
