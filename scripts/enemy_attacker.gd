extends EnemyBase
class_name EnemyAttacker

## Enemy 3: Brute Yeti that telegraphs and performs a charging dash attack
@export var attack_trigger_range: float = 230.0
@export var dash_speed: float = 260.0
@export var charge_cooldown_time: float = 3.0

enum State { WANDER, WINDUP, DASH, RECOVER }
var state: State = State.WANDER

var _state_timer: float = 0.0
var _dash_vector: Vector2 = Vector2.ZERO
var _charge_cooldown: float = 0.0
var _wander_dir: Vector2 = Vector2.ZERO

func _ready() -> void:
	super._ready()
	max_health = 60
	health = 60
	speed = 45.0
	attack_damage = 25
	drop_chance = 0.75

func _physics_process(delta: float) -> void:
	if is_dead:
		return
		
	if _charge_cooldown > 0.0:
		_charge_cooldown -= delta
		
	var player = _get_player()
	
	match state:
		State.WANDER:
			_state_timer -= delta
			if _state_timer <= 0.0:
				_state_timer = randf_range(1.5, 3.0)
				_wander_dir = Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized() if randf() > 0.4 else Vector2.ZERO
				
			velocity = _wander_dir * speed
			move_and_slide()
			
			# Check if player enters charge trigger range
			if is_instance_valid(player) and _charge_cooldown <= 0.0:
				var dist = global_position.distance_to(player.global_position)
				if dist < attack_trigger_range:
					_start_windup(player)
					
		State.WINDUP:
			# Stopped, telegraphing attack with red flash / shake
			velocity = Vector2.ZERO
			_state_timer -= delta
			if sprite_2d:
				sprite_2d.position = Vector2(randf_range(-2, 2), randf_range(-2, 2))
			if _state_timer <= 0.0:
				_start_dash()
				
		State.DASH:
			# Charging fast straight forward!
			velocity = _dash_vector * dash_speed
			move_and_slide()
			_state_timer -= delta
			if _state_timer <= 0.0:
				_end_dash()
				
		State.RECOVER:
			# Brief recovery stun after dash
			velocity = Vector2.ZERO
			_state_timer -= delta
			if _state_timer <= 0.0:
				state = State.WANDER
				_charge_cooldown = charge_cooldown_time

func _start_windup(player: Node2D) -> void:
	state = State.WINDUP
	_state_timer = 0.65 # 0.65s telegraph
	_dash_vector = (player.global_position - global_position).normalized()
	if sprite_2d:
		sprite_2d.modulate = Color(1.8, 0.4, 0.4, 1.0) # Intense warning red telegraph
		sprite_2d.flip_h = _dash_vector.x < 0

func _start_dash() -> void:
	state = State.DASH
	_state_timer = 0.55 # 0.55s dash burst
	if sprite_2d:
		sprite_2d.position = Vector2.ZERO
		sprite_2d.modulate = Color(1.4, 0.8, 0.2, 1.0) # Yellow/Orange dash trail

func _end_dash() -> void:
	state = State.RECOVER
	_state_timer = 0.8 # Brief stun
	if sprite_2d:
		sprite_2d.modulate = Color.WHITE
