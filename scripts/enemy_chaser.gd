extends EnemyBase
class_name EnemyChaser

## Enemy 2: Rogue / Hunter that actively detects and chases the player
@export var detection_range: float = 380.0
@export var lose_range: float = 550.0

var _is_chasing: bool = false
var _wander_dir: Vector2 = Vector2.ZERO
var _wander_timer: float = 0.0

func _physics_process(delta: float) -> void:
	if is_dead:
		return
		
	var player = _get_player()
	var move_dir = Vector2.ZERO
	
	if is_instance_valid(player):
		var dist = global_position.distance_to(player.global_position)
		if not _is_chasing and dist < detection_range:
			_is_chasing = true
			# Visual alert flash
			if sprite_2d:
				sprite_2d.modulate = Color(1.3, 1.3, 0.5, 1.0)
				var tween = create_tween()
				tween.tween_property(sprite_2d, "modulate", Color.WHITE, 0.3)
		elif _is_chasing and dist > lose_range:
			_is_chasing = false
			
		if _is_chasing:
			move_dir = (player.global_position - global_position).normalized()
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
		_wander_timer = randf_range(1.5, 3.0)
		if randf() < 0.35:
			_wander_dir = Vector2.ZERO
		else:
			_wander_dir = Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized()
	return _wander_dir
