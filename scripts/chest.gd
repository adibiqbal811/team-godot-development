extends Area2D
class_name LockedChest

signal chest_opened()

@export var hold_duration: float = 1.5
@export var open_sfx: AudioStream = preload("res://assets/audio/chest_open.wav")

@onready var prompt_label: Label = $PromptLabel
@onready var hold_bar: ProgressBar = $HoldProgressBar
@onready var audio_player: AudioStreamPlayer2D = $AudioStreamPlayer2D

var is_opened: bool = false
var hold_timer: float = 0.0
var _player_in_range: Player = null

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	if prompt_label: prompt_label.visible = false
	if hold_bar: hold_bar.visible = false

func _process(delta: float) -> void:
	if is_opened or not _player_in_range or not is_instance_valid(_player_in_range):
		return
		
	if not _player_in_range.has_key:
		if prompt_label:
			prompt_label.text = "🔒 Peti Terkunci! Butuh Kunci dari Slime Terakhir."
			prompt_label.visible = true
		if hold_bar:
			hold_bar.visible = false
	else:
		if prompt_label:
			prompt_label.text = "Tahan [SPASI] untuk Membuka Peti"
			prompt_label.visible = true
		if hold_bar:
			hold_bar.visible = true
			
		# Check holding Space
		if Input.is_key_pressed(KEY_SPACE) or Input.is_action_pressed("ui_accept"):
			hold_timer += delta
			if hold_bar:
				hold_bar.value = (hold_timer / hold_duration) * 100.0
			if hold_timer >= hold_duration:
				_open_chest()
		else:
			hold_timer = max(0.0, hold_timer - delta * 2.5)
			if hold_bar:
				hold_bar.value = (hold_timer / hold_duration) * 100.0

func _on_body_entered(body: Node2D) -> void:
	if body is Player or body.is_in_group("player"):
		_player_in_range = body

func _on_body_exited(body: Node2D) -> void:
	if body == _player_in_range:
		_player_in_range = null
		hold_timer = 0.0
		if prompt_label: prompt_label.visible = false
		if hold_bar: hold_bar.visible = false

func _open_chest() -> void:
	is_opened = true
	if prompt_label: prompt_label.visible = false
	if hold_bar: hold_bar.visible = false
	
	if audio_player and open_sfx:
		audio_player.stream = open_sfx
		audio_player.play()
		
	chest_opened.emit()
	
	var main_node = get_tree().current_scene
	if main_node and main_node.has_method("on_chest_opened"):
		main_node.on_chest_opened()
