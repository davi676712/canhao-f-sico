extends Control

const UI = preload("res://scripts/ui.gd")
const PixelFont = preload("res://scripts/pixel_font.gd")
const ArcadeButton = preload("res://scripts/arcade_button.gd")

const PLANETS := ["Terra", "Lua", "Marte"]

var time: float = 0.0
var cards: Array = []

func _ready() -> void:
	for i in range(PLANETS.size()):
		var pname: String = PLANETS[i]
		var gval: float = Global.GRAVITIES[pname]
		var b := ArcadeButton.new()
		b.setup("%s\nG = %s M/S²" % [pname, Global.fmt(gval, 2)], Vector2(16 + i * 126, 66), Vector2(100, 96), Color("34346b"), 1)
		b.text_bottom = true
		b.selected = (pname == Global.gravity_name)
		b.decor = func(btn, r: Rect2): UI.draw_planet(btn, pname, Vector2(r.size.x / 2.0, 36.0), 24.0)
		b.pressed.connect(_on_card.bind(pname))
		add_child(b)
		cards.append(b)

	var b_back := ArcadeButton.new()
	b_back.setup("VOLTAR", Vector2(16, 188), Vector2(90, 20), Color("a8472a"), 1)
	b_back.pressed.connect(_on_back)
	add_child(b_back)

	var b_start := ArcadeButton.new()
	b_start.setup("INICIAR JOGO", Vector2(262, 188), Vector2(106, 20), Color("2e9e48"), 1)
	b_start.sound = "start"
	b_start.pressed.connect(_on_start)
	add_child(b_start)

func _process(delta: float) -> void:
	time += delta
	queue_redraw()

func _draw() -> void:
	UI.draw_background(self, 190.0, "Terra", time)
	PixelFont.text(self, "ESCOLHA O PLANETA", Vector2(192, 16), 3, Color("ffd54f"), 1, Color("a31515"))
	PixelFont.text(self, "A GRAVIDADE MUDA A TRAJETÓRIA", Vector2(192, 46), 1, Color.WHITE, 1)
	PixelFont.text(self, "SELECIONADO: %s" % Global.gravity_name, Vector2(192, 172), 1, Color("9be7ff"), 1)

func _on_card(pname: String) -> void:
	Global.set_planet(pname)
	for i in range(cards.size()):
		cards[i].selected = (PLANETS[i] == pname)

func _on_back() -> void:
	get_tree().change_scene_to_file("res://scenes/menu.tscn")

func _on_start() -> void:
	Global.reset_progress()
	get_tree().change_scene_to_file("res://scenes/game.tscn")
