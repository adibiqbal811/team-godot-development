extends Area2D
class_name Projectile

@export var speed: float = 600.0
@export var damage: int = 10
@export var lifetime: float = 1.2

var direction: Vector2 = Vector2.RIGHT
var _lifetime_timer: float = 0.0

func _ready() -> void:
	collision_layer = 8
	collision_mask = 2
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	_lifetime_timer += delta
	if _lifetime_timer >= lifetime:
		queue_free()

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemies") and body.has_method("take_damage"):
		body.take_damage(damage, "tembak")
		queue_free()
