extends Control
class_name ProfileUI

@onready var card1: TextureRect = $HBoxContainer/TextureRect
@onready var card2: TextureRect = $HBoxContainer/TextureRect2
@onready var card3: TextureRect = $HBoxContainer/TextureRect3
@onready var stats_panel: PanelContainer = $StatsPanel
@onready var stats_label: Label = $StatsPanel/VBox/StatsLabel
@onready var praise_label: Label = $StatsPanel/VBox/PraiseLabel
@onready var restart_button: Button = $StatsPanel/VBox/RestartButton

func _ready() -> void:
	visible = false
	if restart_button:
		restart_button.pressed.connect(_on_restart_pressed)

func show_victory(stats: Dictionary) -> void:
	visible = true
	
	# Prepare statistics text
	var slash_count: int = stats.get("slash_count", 0)
	var slash_dmg: int = stats.get("slash_damage_dealt", slash_count * 25)
	var shoot_count: int = stats.get("shoot_count", 0)
	var shoot_dmg: int = stats.get("shoot_damage_dealt", shoot_count * 10)
	var dmg_taken: int = stats.get("damage_taken", 0)
	
	if stats_label:
		stats_label.text = """📊 STATISTIK PERMAINAN:
• Serangan Tebasan: %d kali (Total Damage: %d HP)
• Serangan Menembak: %d kali (Total Damage: %d HP)
• Total Darah Karakter Berkurang: %d HP
• Slime Ditumpas: 15 / 15""" % [slash_count, slash_dmg, shoot_count, shoot_dmg, dmg_taken]

	if praise_label:
		praise_label.text = "🏆 SELAMAT & APRESIASI TERTINGGI!\\nAnda telah menuntaskan misi Lembah Salju, mengalahkan 15 slime, merebut kunci, dan membuka Peti Kartu Pengembang!"

	# 14. Animasi kartu saat sukses membuka peti
	var cards = [card1, card2, card3]
	for idx in range(cards.size()):
		var card = cards[idx]
		if card:
			card.scale = Vector2(0.1, 0.1)
			card.pivot_offset = card.size / 2.0
			card.modulate.a = 0.0
			var tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tween.tween_interval(idx * 0.25)
			tween.parallel().tween_property(card, "scale", Vector2.ONE, 0.6)
			tween.parallel().tween_property(card, "modulate:a", 1.0, 0.4)

func _on_restart_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
