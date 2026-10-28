extends Node2D

@onready var player: Player = $Player
@onready var health_bar: ProgressBar = $UI/HealthContainer/HealthProgressBar
@onready var health_label: Label = $UI/HealthContainer/HealthLabel
@onready var key_badge: Label = $UI/KeyBadge
@onready var enemies_label: Label = find_child("EnemiesRemainingLabel", true, false)
@onready var stats_detail_label: Label = find_child("StatsDetailLabel", true, false)
@onready var banner_label: Label = $UI/BannerLabel
@onready var profile_ui: ProfileUI = $UI/ProfileUI
@onready var pause_overlay: Control = $UI/PauseOverlay
@onready var pause_button: Button = get_node_or_null("UI/PauseButton")
@onready var resume_btn: Button = get_node_or_null("UI/PauseOverlay/Panel/VBox/ResumeBtn")
@onready var restart_btn: Button = get_node_or_null("UI/PauseOverlay/Panel/VBox/RestartBtn")
@onready var music: AudioStreamPlayer = $Music

var total_slimes_count: int = 15
var remaining_slimes: int = 15
var game_stats = {
	"slash_count": 0,
	"slash_damage_dealt": 0,
	"shoot_count": 0,
	"shoot_damage_dealt": 0,
	"damage_taken": 0
}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	if banner_label: banner_label.visible = false
	if pause_overlay: pause_overlay.visible = false
	if key_badge: key_badge.visible = false
	
	if pause_button:
		pause_button.pressed.connect(toggle_pause)
	if resume_btn:
		resume_btn.pressed.connect(toggle_pause)
	if restart_btn:
		restart_btn.pressed.connect(_restart_game)
	
	if player:
		player.health_changed.connect(_on_player_health_changed)
		player.player_died.connect(_on_player_died)
		player.attack_performed.connect(_on_player_attack_performed)
		_on_player_health_changed(player.health, player.max_health)
		
	# Count initial slimes
	var slimes = get_tree().get_nodes_in_group("enemies")
	total_slimes_count = slimes.size()
	remaining_slimes = total_slimes_count
	_update_hud()

func _input(event: InputEvent) -> void:
	# 4. Fitur pause dengan tombol ESC
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.keycode == KEY_ESCAPE and event.pressed and not event.echo):
		toggle_pause()

func toggle_pause() -> void:
	var is_paused = !get_tree().paused
	get_tree().paused = is_paused
	if pause_overlay:
		pause_overlay.visible = is_paused

func _restart_game() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func record_damage_dealt(source: String, amount: int) -> void:
	if source == "tebas":
		game_stats["slash_damage_dealt"] += amount
	elif source == "tembak":
		game_stats["shoot_damage_dealt"] += amount
	_update_hud()

func _on_player_attack_performed(attack_type: String, _damage: int) -> void:
	if attack_type == "tebas":
		game_stats["slash_count"] += 1
	elif attack_type == "tembak":
		game_stats["shoot_count"] += 1
	_update_hud()

func _on_player_health_changed(current_hp: int, max_hp: int) -> void:
	if health_bar:
		health_bar.max_value = max_hp
		health_bar.value = current_hp
	if health_label:
		health_label.text = "HP: %d / %d" % [current_hp, max_hp]
		
	if player:
		game_stats["damage_taken"] = player.stats.get("damage_taken", 0)
	_update_hud()

## 9. Slime terakhir mati -> Jatuhkan Kunci!
func notify_enemy_defeated(_enemy: Slime) -> bool:
	remaining_slimes -= 1
	_update_hud()
	
	if remaining_slimes <= 0:
		_show_banner("🔑 SLIME TERAKHIR KALAH! Kunci telah dijatuhkan!", Color(1.0, 0.85, 0.2))
		return true # This tells the slime it is the last one and must drop the key
	else:
		return false

## 10. Kunci diambil karakter dengan tombol E
func on_key_collected() -> void:
	if key_badge:
		key_badge.visible = true
	_show_banner("🔑 Kunci Diperoleh! Bawa ke Peti Rahasia!", Color(0.4, 1.0, 0.4))

## 13, 14, 15. Peti dibuka dengan menahan SPASI -> Munculkan kartu profil & statistik
func on_chest_opened() -> void:
	_show_banner("🎉 Peti Berhasil Dibuka! Menampilkan Kartu Tim Pengembang...", Color(1.0, 0.9, 0.3))
	if profile_ui:
		profile_ui.show_victory(game_stats)

## 9. Jika karakter kalah maka game mulai dari awal
func _on_player_died() -> void:
	_show_banner("💀 Karakter Gugur! Mengulang Game dari Awal...", Color(1.0, 0.3, 0.3))
	var timer = get_tree().create_timer(1.8)
	timer.timeout.connect(func():
		get_tree().reload_current_scene()
	)

func _update_hud() -> void:
	if enemies_label:
		enemies_label.text = "👾 Slime Tersisa: %d / %d" % [remaining_slimes, total_slimes_count]
	if stats_detail_label:
		stats_detail_label.text = "Tebas: %dx (%d HP) | Tembak: %dx (%d HP)" % [
			game_stats["slash_count"], game_stats["slash_damage_dealt"],
			game_stats["shoot_count"], game_stats["shoot_damage_dealt"]
		]

func _show_banner(msg: String, color: Color) -> void:
	if banner_label:
		banner_label.text = msg
		banner_label.modulate = color
		banner_label.visible = true
		var tween = create_tween()
		tween.tween_interval(3.0)
		tween.tween_property(banner_label, "modulate:a", 0.0, 0.5)
		tween.tween_callback(func(): banner_label.visible = false; banner_label.modulate.a = 1.0)
