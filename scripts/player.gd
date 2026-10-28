extends CharacterBody2D
class_name Player

signal health_changed(current_health: int, max_health: int)
signal health_updated(current_health: int)
signal player_died()
signal attack_performed(attack_type: String, damage: int)

@export var max_health: int = 100
@export var health: int = 100
@export var speed: float = 210.0
@export var melee_range: float = 100.0

@export var projectile_scene: PackedScene = preload("res://scenes/projectile.tscn")
@export var slash_sfx: AudioStream = preload("res://assets/audio/slash.wav")
@export var shoot_sfx: AudioStream = preload("res://assets/audio/shoot.wav")

const FRAME_STAND: Texture2D = preload("res://assets/Tiles/tile_0082.png")
const FRAME_WALK: Texture2D = preload("res://assets/Tiles/tile_0083.png")

@onready var sprite_2d: Sprite2D = $Sprite2D
@onready var audio_player: AudioStreamPlayer2D = $AudioStreamPlayer2D

var has_key: bool = false
var facing_direction: Vector2 = Vector2.DOWN

# Statistics tracking
var stats = {
	"slash_count": 0,
	"slash_damage_dealt": 0,
	"shoot_count": 0,
	"shoot_damage_dealt": 0,
	"damage_taken": 0
}

# Walking animation timer & state
var _walk_timer: float = 0.0
var _walk_frame_toggle: bool = false
var _attack_cooldown: float = 0.0

func _ready() -> void:
	add_to_group("player")
	health_changed.emit(health, max_health)
	health_updated.emit(health)
	if sprite_2d:
		sprite_2d.texture = FRAME_STAND

func _physics_process(delta: float) -> void:
	if health <= 0:
		return
		
	if _attack_cooldown > 0.0:
		_attack_cooldown -= delta
		
	# 1. 8-Directional Movement with WASD & Arrow Keys
	var input_vector: Vector2 = Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_action_pressed("ui_up"):
		input_vector.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_action_pressed("ui_down"):
		input_vector.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_action_pressed("ui_left"):
		input_vector.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_action_pressed("ui_right"):
		input_vector.x += 1.0

	if input_vector != Vector2.ZERO:
		input_vector = input_vector.normalized()
		facing_direction = input_vector
		velocity = input_vector * speed
		_animate_walking(delta)
	else:
		velocity = Vector2.ZERO
		_animate_idle()
		
	move_and_slide()

func _animate_walking(delta: float) -> void:
	_walk_timer += delta
	if _walk_timer >= 0.16:
		_walk_timer = 0.0
		_walk_frame_toggle = !_walk_frame_toggle
		if sprite_2d:
			sprite_2d.texture = FRAME_WALK if _walk_frame_toggle else FRAME_STAND
			# Vertical bobbing effect
			sprite_2d.position.y = -2.0 if _walk_frame_toggle else 0.0
			
	if sprite_2d:
		if velocity.x < -0.1:
			sprite_2d.flip_h = true
		elif velocity.x > 0.1:
			sprite_2d.flip_h = false

func _animate_idle() -> void:
	_walk_timer = 0.0
	if sprite_2d:
		sprite_2d.texture = FRAME_STAND
		sprite_2d.position.y = 0.0

func _unhandled_input(event: InputEvent) -> void:
	if health <= 0:
		return
		
	# 6. Attack using Enter key (Slash if near, Shoot if far)
	if event.is_action_pressed("ui_accept") or (event is InputEventKey and (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER) and event.pressed and not event.echo):
		perform_attack()

func perform_attack() -> void:
	if _attack_cooldown > 0.0 or health <= 0:
		return
		
	_attack_cooldown = 0.28
	
	# Find nearest living slime
	var nearest_enemy: Node2D = null
	var min_distance: float = 999999.0
	
	var enemies = get_tree().get_nodes_in_group("enemies")
	for enemy in enemies:
		if is_instance_valid(enemy) and not enemy.is_dead:
			var d = global_position.distance_to(enemy.global_position)
			if d < min_distance:
				min_distance = d
				nearest_enemy = enemy
				
	# Check distance: Near (<= 100px) -> Menebas, Far (> 100px) -> Menembak
	if is_instance_valid(nearest_enemy) and min_distance <= melee_range:
		_perform_slash(nearest_enemy)
	else:
		_perform_shoot(nearest_enemy)

func _perform_slash(target_slime: Node2D) -> void:
	stats["slash_count"] += 1
	stats["slash_damage_dealt"] += 25
	attack_performed.emit("tebas", 25)
	
	if audio_player and slash_sfx:
		audio_player.stream = slash_sfx
		audio_player.play()
		
	# Deal 25 HP damage to target slime
	if target_slime.has_method("take_damage"):
		target_slime.take_damage(25, "tebas")
		
	# Slash visual flash & effect
	if sprite_2d:
		sprite_2d.modulate = Color(1.8, 1.8, 0.4, 1.0)
		var tween = create_tween()
		tween.tween_property(sprite_2d, "modulate", Color.WHITE, 0.12)

func _perform_shoot(optional_target: Node2D) -> void:
	stats["shoot_count"] += 1
	attack_performed.emit("tembak", 10)
	
	if audio_player and shoot_sfx:
		audio_player.stream = shoot_sfx
		audio_player.play()
		
	# Determine shooting direction
	var shoot_dir: Vector2 = facing_direction
	if is_instance_valid(optional_target):
		shoot_dir = (optional_target.global_position - global_position).normalized()
	if shoot_dir == Vector2.ZERO:
		shoot_dir = Vector2.DOWN
		
	# Spawn projectile
	if projectile_scene:
		var proj = projectile_scene.instantiate()
		proj.position = global_position
		proj.direction = shoot_dir
		proj.damage = 10
		get_parent().add_child(proj)
		
	if sprite_2d:
		sprite_2d.modulate = Color(0.5, 0.9, 1.5, 1.0)
		var tween = create_tween()
		tween.tween_property(sprite_2d, "modulate", Color.WHITE, 0.12)

## 5. Health & Damage handling: Takes 10 HP damage from slimes
func take_damage(amount: int) -> void:
	if health <= 0:
		return
		
	health -= amount
	stats["damage_taken"] += amount
	if health < 0:
		health = 0
		
	health_changed.emit(health, max_health)
	health_updated.emit(health)
	
	if sprite_2d:
		sprite_2d.modulate = Color(1.0, 0.2, 0.2, 1.0)
		var tween = create_tween()
		tween.tween_property(sprite_2d, "modulate", Color.WHITE, 0.2)
		
	if health <= 0:
		die()

func heal(amount: int) -> void:
	health += amount
	if health >= max_health:
		health = max_health
	health_changed.emit(health, max_health)
	health_updated.emit(health)

func die() -> void:
	player_died.emit()
