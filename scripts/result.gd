extends Control

const UI = preload("res://scripts/ui.gd")
const PixelFont = preload("res://scripts/pixel_font.gd")
const ArcadeButton = preload("res://scripts/arcade_button.gd")

var time: float = 0.0
var all_done: bool = false
var new_record: bool = false

func _ready() -> void:
	all_done = Global.levels_completed >= Global.total_levels()
	new_record = Global.commit_score()
	Sfx.play("win" if all_done else "over")

	var b_again := ArcadeButton.new()
	b_again.setup("JOGAR DE NOVO", Vector2(56, 176), Vector2(130, 22), Color("2e9e48"), 1)
	b_again.sound = "start"
	b_again.pressed.connect(_on_again)
	add_child(b_again)

	var b_menu := ArcadeButton.new()
	b_menu.setup("MENU INICIAL", Vector2(198, 176), Vector2(130, 22), Color("2a6fd6"), 1)
	b_menu.pressed.connect(_on_menu)
	add_child(b_menu)

func _process(delta: float) -> void:
	time += delta
	queue_redraw()

func _draw() -> void:
	UI.draw_background(self, 170.0, Global.gravity_name, time)
	var blink: bool = int(time * 2.0) % 2 == 0
	var title: String = "VOCÊ VENCEU!" if all_done else "FIM DE JOGO"
	var tcol: Color = Color("6dff8a") if all_done else Color("ff6b6b")
	PixelFont.text(self, title, Vector2(192, 18), 3, tcol, 1, Color("0b0b1a"))
	PixelFont.text(self, "PONTUAÇÃO", Vector2(192, 56), 1, Color("9be7ff"), 1)
	PixelFont.text(self, Global.score_str(Global.score), Vector2(192, 70), 4, Color("ffd54f"), 1, Color("a31515"))
	if new_record:
		if blink:
			PixelFont.text(self, "NOVO RECORDE!", Vector2(192, 104), 1, Color("ff6b6b"), 1)
	else:
		PixelFont.text(self, "RECORDE %s" % Global.score_str(Global.highscore), Vector2(192, 104), 1, Color.WHITE, 1)
	var resumo: String = "FASES CONCLUÍDAS: %d/%d\nACERTOS: %d EM %d DISPAROS\nGRAVIDADE: %s (%s M/S²)" % [
		Global.levels_completed, Global.total_levels(), Global.hits, Global.shots,
		Global.gravity_name, Global.fmt(Global.g, 2)]
	PixelFont.text(self, resumo, Vector2(192, 124), 1, Color.WHITE, 1)

func _on_again() -> void:
	Global.reset_progress()
	get_tree().change_scene_to_file("res://scenes/game.tscn")

func _on_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
