extends EnemyBase
class_name EnemyPatrol

## Enemy 1: Patrols a set of waypoints or wanders calmly
@export var patrol_radius: float = 120.0
@export var aggro_radius: float = 90.0

var _start_position: Vector2
var _current_target: Vector2
var _wait_timer: float = 0.0

func _ready() -> void:
	super._ready()
	_start_position = global_position
	_pick_new_patrol_point()

func _physics_process(delta: float) -> void:
	if is_dead:
		return
		
	var player = _get_player()
	var move_dir = Vector2.ZERO
	
	# If player gets too close, alert and bump toward player
	if is_instance_valid(player) and global_position.distance_to(player.global_position) < aggro_radius:
		move_dir = (player.global_position - global_position).normalized()
	else:
		# Standard patrol
		if _wait_timer > 0.0:
			_wait_timer -= delta
		else:
			var dist = global_position.distance_to(_current_target)
			if dist < 10.0:
				_wait_timer = randf_range(1.0, 2.5)
				_pick_new_patrol_point()
			else:
				move_dir = (_current_target - global_position).normalized()
				
	velocity = move_dir * speed
	move_and_slide()
	
	if sprite_2d and move_dir.x != 0:
		sprite_2d.flip_h = move_dir.x < 0

func _pick_new_patrol_point() -> void:
	var angle = randf() * TAU
	var dist = randf_range(30.0, patrol_radius)
	_current_target = _start_position + Vector2(cos(angle), sin(angle)) * dist
