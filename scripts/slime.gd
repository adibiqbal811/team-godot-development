extends CharacterBody2D
class_name Slime

signal slime_died(slime: Slime)

@export var max_health: int = 100
@export var health: int = 100
@export var speed: float = 65.0
@export var attack_damage: int = 10
@export var aggro_radius: float = 290.0
@export var attack_cooldown: float = 1.0

@export var health_pickup_scene: PackedScene = preload("res://scenes/HealthPickup.tscn")
@export var key_scene: PackedScene = preload("res://scenes/key.tscn")

@onready var sprite_2d: Sprite2D = $Sprite2D
@onready var collision_shape_2d: CollisionShape2D = $CollisionShape2D
@onready var hitbox: Area2D = get_node_or_null("Hitbox")
@onready var hitbox_collision: CollisionShape2D = get_node_or_null("Hitbox/CollisionShape2D")
@onready var hp_bar: ProgressBar = get_node_or_null("HealthBar")

var is_dead: bool = false
var _can_attack: bool = true
var _player_target: Node2D = null
var _wander_dir: Vector2 = Vector2.ZERO
var _wander_timer: float = 0.0

func _ready() -> void:
	add_to_group("enemies")
	if hp_bar:
		hp_bar.max_value = max_health
		hp_bar.value = health

func _physics_process(delta: float) -> void:
	if is_dead:
		return
		
	if not is_instance_valid(_player_target):
		_player_target = get_tree().get_first_node_in_group("player")
		
	var move_dir: Vector2 = Vector2.ZERO
	
	# 8. Saat memasuki radar spawn, slime otomatis mendekati & menyerang karakter
	if is_instance_valid(_player_target):
		var dist = global_position.distance_to(_player_target.global_position)
		if dist <= aggro_radius:
			move_dir = (_player_target.global_position - global_position).normalized()
		else:
			move_dir = _get_wander(delta)
	else:
		move_dir = _get_wander(delta)
		
	velocity = move_dir * speed
	move_and_slide()
	
	if sprite_2d and move_dir.x != 0:
		sprite_2d.flip_h = move_dir.x < 0

func _get_wander(delta: float) -> Vector2:
	_wander_timer -= delta
	if _wander_timer <= 0.0:
		_wander_timer = randf_range(1.5, 3.5)
		if randf() < 0.4:
			_wander_dir = Vector2.ZERO
		else:
			_wander_dir = Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized()
	return _wander_dir

func take_damage(amount: int, attack_source: String = "") -> void:
	if is_dead:
		return
		
	health -= amount
	if hp_bar:
		hp_bar.value = health
		
	# Notify main of damage dealt for stats
	var main_node = get_tree().current_scene
	if main_node and main_node.has_method("record_damage_dealt"):
		main_node.record_damage_dealt(attack_source, amount)
		
	if sprite_2d:
		sprite_2d.modulate = Color(1.8, 0.3, 0.3, 1.0)
		var tween = create_tween()
		tween.tween_property(sprite_2d, "modulate", Color.WHITE, 0.15)
		
	if health <= 0:
		die()

func die() -> void:
	if is_dead:
		return
	is_dead = true
	slime_died.emit(self)
	
	# Safely disable collision shapes deferred
	if collision_shape_2d:
		collision_shape_2d.set_deferred("disabled", true)
	if hitbox_collision:
		hitbox_collision.set_deferred("disabled", true)
	if hitbox:
		hitbox.set_deferred("monitoring", false)
		hitbox.set_deferred("monitorable", false)
	if hp_bar:
		hp_bar.visible = false
		
	# 9. Slime yang dikalahkan terakhir kali akan mengeluarkan item kunci!
	var main_node = get_tree().current_scene
	var is_last: bool = false
	if main_node and main_node.has_method("notify_enemy_defeated"):
		is_last = main_node.notify_enemy_defeated(self)
		
	if is_last:
		_drop_key()
	else:
		# Slimes 1-14 have 40% chance to drop health pickup
		if randf() < 0.4:
			_drop_health_pickup()
			
	if sprite_2d:
		var tween = create_tween()
		tween.tween_property(sprite_2d, "modulate:a", 0.0, 0.25)
		tween.tween_property(sprite_2d, "scale", sprite_2d.scale * 1.3, 0.25)
		await tween.finished
		
	queue_free()

func _drop_key() -> void:
	if key_scene:
		var key_item = key_scene.instantiate()
		key_item.position = global_position
		var items_node = get_tree().get_first_node_in_group("items")
		if not items_node: items_node = get_parent()
		items_node.call_deferred("add_child", key_item)

func _drop_health_pickup() -> void:
	if health_pickup_scene:
		var pickup = health_pickup_scene.instantiate()
		pickup.position = global_position
		var items_node = get_tree().get_first_node_in_group("items")
		if not items_node: items_node = get_parent()
		items_node.call_deferred("add_child", pickup)

func _on_hitbox_body_entered(body: Node2D) -> void:
	if is_dead or not _can_attack:
		return
	if body.is_in_group("player") and body.has_method("take_damage"):
		body.take_damage(attack_damage)
		_can_attack = false
		get_tree().create_timer(attack_cooldown).timeout.connect(func(): _can_attack = true)
