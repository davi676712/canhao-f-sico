extends Control

const UI = preload("res://scripts/ui.gd")
const PixelFont = preload("res://scripts/pixel_font.gd")
const ArcadeButton = preload("res://scripts/arcade_button.gd")
const ArcadeOverlay = preload("res://scripts/arcade_overlay.gd")

const GROUND_Y := 188.0

var time: float = 0.0
var help
var btn_play
var btn_help
var btn_quit
var btn_new
var btn_load
var btn_back
var sub: bool = false          # true = mostrando "NOVO JOGO / JOGO SALVO"
var saved: Dictionary = {}     # resumo do jogo salvo (vazio se não houver)

func _ready() -> void:
	Global.set_planet("Terra")

	btn_play = ArcadeButton.new()
	btn_play.setup("JOGAR", Vector2(137, 100), Vector2(110, 18), Color("2e9e48"), 1)
	btn_play.sound = "coin"
	btn_play.pressed.connect(_on_play)
	add_child(btn_play)

	btn_help = ArcadeButton.new()
	btn_help.setup("COMO JOGAR", Vector2(137, 124), Vector2(110, 18), Color("2a6fd6"), 1)
	btn_help.pressed.connect(_on_help)
	add_child(btn_help)

	btn_quit = ArcadeButton.new()
	btn_quit.setup("SAIR", Vector2(137, 148), Vector2(110, 18), Color("a8472a"), 1)
	btn_quit.pressed.connect(_on_quit)
	add_child(btn_quit)

	# Opções que aparecem ao clicar em JOGAR (ocupam o lugar dos botões do menu).
	btn_new = ArcadeButton.new()
	btn_new.setup("NOVO JOGO", Vector2(137, 100), Vector2(110, 18), Color("2e9e48"), 1)
	btn_new.sound = "start"
	btn_new.pressed.connect(_on_new_game)
	add_child(btn_new)

	btn_load = ArcadeButton.new()
	btn_load.setup("JOGO SALVO", Vector2(137, 124), Vector2(110, 18), Color("2a6fd6"), 1)
	btn_load.sound = "start"
	btn_load.pressed.connect(_on_load_game)
	add_child(btn_load)

	btn_back = ArcadeButton.new()
	btn_back.setup("VOLTAR", Vector2(137, 148), Vector2(110, 18), Color("a8472a"), 1)
	btn_back.pressed.connect(_on_back)
	add_child(btn_back)
	_show_sub(false)

	help = ArcadeOverlay.new()
	add_child(help)
	help.confirmed.connect(_on_help_close)

func _process(delta: float) -> void:
	time += delta
	queue_redraw()

func _draw() -> void:
	UI.draw_background(self, GROUND_Y, "Terra", time)

	# demonstração automática: bola atravessando a tela e acertando o alvo
	var cyc: float = fposmod(time, 4.0)
	var travel: float = 2.6
	if cyc < travel:
		var u: float = cyc / travel
		for i in range(10):
			var uu: float = maxf(0.0, u - float(i) * 0.012)
			draw_rect(Rect2(_arc(uu) - Vector2(1, 1), Vector2(2, 2)), Color(1, 1, 1, 0.5 - float(i) * 0.05))
		UI.draw_ball(self, _arc(u), 3.0, time * 8.0)
	elif cyc < travel + 0.6:
		var p: float = (cyc - travel) / 0.6
		draw_arc(Vector2(340, 148), 4.0 + p * 16.0, 0.0, TAU, 16, Color("ffd54f"), 2.0)

	UI.draw_cannon(self, Vector2(40, 180), deg_to_rad(40.0))
	var swing: float = 0.0
	if cyc >= travel and cyc < travel + 0.6:
		swing = sin(time * 40.0) * (1.0 - (cyc - travel) / 0.6)
	UI.draw_hoop(self, Vector2(340, 140), 11.0, 22.0, GROUND_Y, swing)

	PixelFont.text(self, "CANHÃO FÍSICO", Vector2(192, 24), 4, Color("ffd54f"), 1, Color("a31515"))
	PixelFont.text(self, "LANÇAMENTO OBLÍQUO: ACERTE A CESTA!", Vector2(192, 64), 1, Color("9be7ff"), 1)
	if sub:
		if saved.is_empty():
			PixelFont.text(self, "NENHUM JOGO SALVO", Vector2(192, 84), 1, Color("ff6b6b"), 1)
		else:
			PixelFont.text(self, "SALVO: FASE %d/%d - %s - %s PTS" % [
				int(saved["fase"]) + 1, Global.total_levels(), str(saved["planeta"]),
				Global.score_str(int(saved["pontos"]))], Vector2(192, 84), 1, Color("6dff8a"), 1)
	elif int(time * 2.0) % 2 == 0:
		PixelFont.text(self, "PRESS START", Vector2(192, 84), 1, Color("ff6b6b"), 1)
	PixelFont.text(self, "RECORDE %s" % Global.score_str(Global.highscore), Vector2(192, 174), 1, Color.WHITE, 1)
	PixelFont.text(self, "DAVI DE VARGAS E MATHEUS SCHMEIER", Vector2(192, 203), 1, Color("c8c8ff"), 1)

func _arc(u: float) -> Vector2:
	return Vector2(lerpf(56.0, 340.0, u), lerpf(172.0, 140.0, u) - 4.0 * u * (1.0 - u) * 70.0)

func _unhandled_input(event: InputEvent) -> void:
	if help.visible:
		return
	if sub:
		if event.is_action_pressed("ui_cancel"):
			_on_back()
	elif event.is_action_pressed("ui_accept"):
		Sfx.play("coin")
		_on_play()

# Alterna entre o menu principal e as opções "NOVO JOGO / JOGO SALVO".
func _show_sub(on: bool) -> void:
	sub = on
	btn_play.visible = not on
	btn_help.visible = not on
	btn_quit.visible = not on
	btn_new.visible = on
	btn_load.visible = on
	btn_back.visible = on
	if on:
		saved = Global.peek_saved_game()
		btn_load.disabled = saved.is_empty()

func _on_play() -> void:
	_show_sub(true)

func _on_back() -> void:
	_show_sub(false)

# NOVO JOGO: começa do zero (tutorial, escolha do planeta e fase 1).
func _on_new_game() -> void:
	Global.reset_progress()
	get_tree().change_scene_to_file("res://scenes/tutorial.tscn")

# JOGO SALVO: volta direto para a fase/tentativa onde parou.
func _on_load_game() -> void:
	if Global.load_game():
		get_tree().change_scene_to_file("res://scenes/game.tscn")
	else:
		_show_sub(true)

func _on_help() -> void:
	help.show_msg("COMO JOGAR",
		"1. ESCOLHA A GRAVIDADE\n2. AJUSTE VELOCIDADE E ÂNGULO\n3. CLIQUE EM DISPARAR\n4. FAÇA A CESTA COM POUCAS TENTATIVAS\n\nDICA: ATIVE A PRÉVIA PARA VER A PARÁBOLA",
		"ENTENDI", Color("9be7ff"), Rect2(44, 22, 296, 172))

func _on_help_close() -> void:
	help.visible = false

func _on_quit() -> void:
	get_tree().quit()
