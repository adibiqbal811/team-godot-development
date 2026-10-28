extends CharacterBody2D
class_name EnemyBase

signal enemy_died(enemy: EnemyBase)

@export_range(0.0, 1.0) var drop_chance: float = 0.5
@export var health_pickup_scene: PackedScene = preload("res://scenes/HealthPickup.tscn")

@export var max_health: int = 30
@export var health: int = 30
@export var speed: float = 60.0
@export var attack_damage: int = 15
@export var attack_cooldown: float = 1.0

@onready var sprite_2d: Sprite2D = $Sprite2D
@onready var collision_shape_2d: CollisionShape2D = $CollisionShape2D
@onready var hitbox: Area2D = get_node_or_null("Hitbox")
@onready var hitbox_collision: CollisionShape2D = get_node_or_null("Hitbox/CollisionShape2D")

var is_dead: bool = false
var _can_attack: bool = true
var _player_target: Node2D = null

func _ready() -> void:
	add_to_group("enemies")

func _get_player() -> Node2D:
	if not is_instance_valid(_player_target):
		_player_target = get_tree().get_first_node_in_group("player")
	return _player_target

## Spawns health pickup at global_position in items container node
func drop_item() -> void:
	if not health_pickup_scene:
		return
		
	var drop = health_pickup_scene.instantiate()
	drop.position = global_position
	
	# Access items container via group or parent
	var items_node: Node = get_tree().get_first_node_in_group("items")
	if not items_node and get_parent():
		items_node = get_parent().get_node_or_null("Items")
	if not items_node:
		items_node = get_parent()
		
	if items_node:
		items_node.call_deferred("add_child", drop)

## Handles death, deferred collision disabling, and drop chance
func die() -> void:
	if is_dead:
		return
	is_dead = true
	enemy_died.emit(self)
	
	# Safely disable collisions deferred
	if collision_shape_2d:
		collision_shape_2d.set_deferred("disabled", true)
	if hitbox_collision:
		hitbox_collision.set_deferred("disabled", true)
	if hitbox:
		hitbox.set_deferred("monitoring", false)
		hitbox.set_deferred("monitorable", false)
		
	# Random drop roll
	if randf() <= drop_chance:
		drop_item()
		
	# Death animation
	if sprite_2d:
		var tween = create_tween()
		tween.tween_property(sprite_2d, "modulate:a", 0.0, 0.25)
		tween.tween_property(sprite_2d, "scale", sprite_2d.scale * 1.3, 0.25)
		await tween.finished
		
	queue_free()

func take_damage(amount: int) -> void:
	if is_dead:
		return
	health -= amount
	
	if sprite_2d:
		sprite_2d.modulate = Color(1.0, 0.2, 0.2, 1.0)
		var tween = create_tween()
		tween.tween_property(sprite_2d, "modulate", Color.WHITE, 0.15)
		
	if health <= 0:
		die()

func _on_hitbox_body_entered(body: Node2D) -> void:
	if is_dead or not _can_attack:
		return
	if body.is_in_group("player") or body.has_method("take_damage"):
		_deal_damage(body)

func _deal_damage(player_node: Node2D) -> void:
	if not _can_attack or is_dead:
		return
	if player_node.has_method("take_damage"):
		player_node.take_damage(attack_damage)
		_can_attack = false
		get_tree().create_timer(attack_cooldown).timeout.connect(func(): _can_attack = true)
