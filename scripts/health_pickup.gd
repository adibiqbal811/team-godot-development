extends Area2D

const health_effect: int = 20

@onready var sprite_2d: Sprite2D = $Sprite2D
@onready var collision_shape_2d: CollisionShape2D = $CollisionShape2D
@onready var collected_sound: AudioStreamPlayer2D = $CollectedSound

var _is_collected: bool = false

func _ready() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if _is_collected:
		return
	
	# Check if the colliding body is the player
	if body.is_in_group("player") or body.name.to_lower() == "player" or body.has_method("heal"):
		_is_collected = true
		
		# 1. Call the player's heal(health_effect) function
		if body.has_method("heal"):
			body.heal(health_effect)
		
		# 2. Disable the collision shape safely to prevent multi-collection
		collision_shape_2d.set_deferred("disabled", true)
		
		# 3. Hide the sprite
		sprite_2d.visible = false
		
		# 4. Play the collection sound effect
		if collected_sound and collected_sound.stream:
			collected_sound.play()
			# 5. Wait for the sound to finish before queue_free()
			await collected_sound.finished
		
		queue_free()
