extends Area2D
class_name KeyItem

@onready var prompt_label: Label = $PromptLabel
@export var pickup_sound: AudioStream = preload("res://assets/audio/health_pickup.wav")

var _player_in_range: Player = null

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	if prompt_label:
		prompt_label.visible = false

func _physics_process(_delta: float) -> void:
	if _player_in_range and is_instance_valid(_player_in_range):
		if Input.is_key_pressed(KEY_E):
			_collect_key(_player_in_range)

func _on_body_entered(body: Node2D) -> void:
	if body is Player or body.is_in_group("player"):
		_player_in_range = body
		if prompt_label:
			prompt_label.visible = true

func _on_body_exited(body: Node2D) -> void:
	if body == _player_in_range:
		_player_in_range = null
		if prompt_label:
			prompt_label.visible = false

func _collect_key(player: Player) -> void:
	player.has_key = true
	var main_node = get_tree().current_scene
	if main_node and main_node.has_method("on_key_collected"):
		main_node.on_key_collected()
	queue_free()
