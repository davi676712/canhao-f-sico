extends Control
# Tutorial: o Treinador Dunk (personagem original) explica cada fase e como progredir.
# Enter/Espaço/PRÓXIMO avança, seta esquerda/VOLTAR volta, Esc/PULAR vai direto para a escolha do planeta.

const UI = preload("res://scripts/ui.gd")
const PixelFont = preload("res://scripts/pixel_font.gd")
const ArcadeButton = preload("res://scripts/arcade_button.gd")

const GROUND_Y := 186.0
const BUBBLE := Rect2(78, 96, 298, 84)
const BOARD := Rect2(88, 14, 286, 76)
const CHARS_PER_SEC := 55.0

# board = qual ilustração aparece no quadro acima do balão de fala.
const PAGES := [
	{"board": "hoop", "title": "TUTORIAL",
	"text": "E AÍ, CAMPEÃO! SOU O TREINADOR ISMAEL!\nVOU TE ENSINAR A DOMINAR O CANHÃO FÍSICO.\nVAMOS NESSA?"},
	{"board": "hoop", "title": "OBJETIVO: FAZER A CESTA!",
	"text": "SEU OBJETIVO É SIMPLES: LANÇAR A BOLA\nPELO CANHÃO E FAZER A CESTA!\nCADA FASE TEM POUCAS TENTATIVAS, ENTÃO\nMIRE COM CALMA."},
	{"board": "planets",
	"text": "ANTES DE COMEÇAR, ESCOLHA O PLANETA:\nTERRA, LUA OU MARTE. A GRAVIDADE MUDA\nA TRAJETÓRIA: NA LUA A BOLA VOA MUITO\nMAIS LONGE!"},
	{"board": "controls",
	"text": "NO JOGO, USE OS REGULADORES DE\nVELOCIDADE E ÂNGULO E CLIQUE EM\nDISPARAR (OU APERTE ENTER).\nO BOTÃO PRÉVIA MOSTRA A PARÁBOLA!"},
	{"board": "free",
	"text": "FASES 1 E 2: SEM OBSTÁCULOS. TESTE\nVALORES E OBSERVE ALCANCE, ALTURA E\nTEMPO NO PAINEL. É O TREINO DO TIME!"},
	{"board": "comp",
	"text": "FASE 3: APARECEM OBSTÁCULOS E AS\nFÓRMULAS! CALCULE VX E VY COM A\nVELOCIDADE E O ÂNGULO ESCOLHIDOS E\nDIGITE NOS CAMPOS. ERRAR A CONTA NÃO\nGASTA TENTATIVA!"},
	{"board": "locked",
	"text": "FASES 4, 5 E 6: OS REGULADORES\nFICAM TRAVADOS! VOCÊ DESCOBRE OS\nVALORES USANDO AS FÓRMULAS. ACERTOU?\nO CANHÃO SE AJUSTA SOZINHO E ATIRA!"},
	{"board": "ang",
	"text": "FASE 4: ACHE O ÂNGULO. VOCÊ RECEBE\nV E VX. USE A = ARCCOS(VX/V).\nEX.: VX=10 E V=20 DÁ A=60°.\nCUIDADO COM OS 4 OBSTÁCULOS!"},
	{"board": "vel",
	"text": "FASE 5: ACHE A VELOCIDADE. VOCÊ RECEBE\nO ÂNGULO E VY. USE V = VY/SEN(A).\nEX.: VY=10 E A=30° DÁ V=20."},
	{"board": "both",
	"text": "FASE 6: ACHE V E O ÂNGULO. VOCÊ\nRECEBE VX E VY. USE V = RAIZ(VX²+VY²)\nE A = ARCTAN(VY/VX). EX.: VX=12 E\nVY=16 DÁ V=20 E A=53°. SÃO 5 OBSTÁCULOS!"},
	{"board": "score",
	"text": "ACERTOU? GANHA 100 PONTOS MAIS 50 POR\nTENTATIVA QUE SOBRAR! SE ACABAREM AS\nTENTATIVAS, É FIM DE JOGO. ZERE AS 6\nFASES E BATA O RECORDE!"},
	{"board": "hoop", "title": "BOA SORTE!",
	"text": "AGORA É COM VOCÊ! ESCOLHA O PLANETA\nE MOSTRE SEU TALENTO. BOA SORTE,\nCAMPEÃO!"},
]

var time: float = 0.0
var page: int = 0
var shown: float = 0.0
var ink: Color = Color("1c1c2a")
var btn_next
var btn_back
var btn_skip

func _ready() -> void:
	btn_skip = ArcadeButton.new()
	btn_skip.setup("PULAR", Vector2(6, 193), Vector2(70, 16), Color("a8472a"), 1)
	add_child(btn_skip)

	btn_back = ArcadeButton.new()
	btn_back.setup("VOLTAR", Vector2(82, 193), Vector2(62, 16), Color("4a4a8a"), 1)
	add_child(btn_back)

	btn_next = ArcadeButton.new()
	btn_next.setup("PRÓXIMO", Vector2(292, 193), Vector2(86, 16), Color("2e9e48"), 1)
	add_child(btn_next)

	btn_skip.pressed.connect(_finish)
	btn_back.pressed.connect(_back)
	btn_next.pressed.connect(_advance)
	_set_page(0)

func _set_page(i: int) -> void:
	page = clampi(i, 0, PAGES.size() - 1)
	shown = 0.0
	btn_back.disabled = page == 0
	btn_next.label = "COMEÇAR!" if page == PAGES.size() - 1 else "PRÓXIMO"
	btn_next.queue_redraw()

func _text_len() -> int:
	return (PAGES[page]["text"] as String).length()

# Primeiro completa a fala; depois passa para a próxima página.
func _advance() -> void:
	if int(shown) < _text_len():
		shown = float(_text_len())
	elif page < PAGES.size() - 1:
		_set_page(page + 1)
	else:
		_finish()

func _back() -> void:
	if page > 0:
		_set_page(page - 1)

func _finish() -> void:
	get_tree().change_scene_to_file("res://scenes/gravity.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		Sfx.play("blip")
		_advance()
	elif event.is_action_pressed("ui_left"):
		_back()
	elif event.is_action_pressed("ui_right"):
		_advance()
	elif event.is_action_pressed("ui_cancel"):
		_finish()

func _process(delta: float) -> void:
	time += delta
	shown += delta * CHARS_PER_SEC
	queue_redraw()

func _draw() -> void:
	UI.draw_background(self, GROUND_Y, "Terra", time)
	var data: Dictionary = PAGES[page]
	var full: String = data["text"]
	var talking: bool = int(shown) < full.length()

	PixelFont.text(self, "TUTORIAL", Vector2(8, 16), 1, Color("ffd54f"))
	PixelFont.text(self, "%d/%d" % [page + 1, PAGES.size()], Vector2(8, 28), 1, Color("9be7ff"))

	_draw_board(data["board"], data.get("title", ""))
	_draw_coach(talking)
	_draw_bubble(full.substr(0, int(shown)), not talking)

# ---------------------------------------------------------------- personagem

func _blk(r: Rect2, col: Color) -> void:
	draw_rect(r.grow(1), ink)
	draw_rect(r, col)

# Treinador Dunk: personagem original (camisa amarela, bermuda azul, bola debaixo do braço).
func _draw_coach(talking: bool) -> void:
	var ox: float = 8.0
	var oy: float = 82.0 + floorf(sin(time * 3.0) * 1.5)
	var skin := Color("ff8f5dff")
	var skin_d := Color("ff8f5dff")
	var yellow := Color("ffcc1a")
	var blue := Color("2a4fd6")
	var red := Color("d62828")
	var green:= Color("0f9000ff")
	var white:= Color("ffffffff")

	# pernas, meias e tênis
	_blk(Rect2(ox + 14, oy + 78, 10, 16), skin)
	_blk(Rect2(ox + 32, oy + 78, 10, 16), skin)
	_blk(Rect2(ox + 14, oy + 92, 10, 6), Color.WHITE)
	_blk(Rect2(ox + 32, oy + 92, 10, 6), Color.WHITE)
	_blk(Rect2(ox + 12, oy + 98, 14, 6), red)
	_blk(Rect2(ox + 30, oy + 98, 14, 6), red)
	# bermuda
	_blk(Rect2(ox + 11, oy + 62, 34, 18), blue)
	draw_rect(Rect2(ox + 27, oy + 71, 2, 9), ink)
	# camisa amarela com listras azuis e emblema de bola (sem marcas de time)
	_blk(Rect2(ox + 9, oy + 28, 38, 36), green)
	draw_rect(Rect2(ox + 9, oy + 28, 3, 36), red)
	draw_rect(Rect2(ox + 44, oy + 28, 3, 36), red)
	draw_rect(Rect2(ox + 21, oy + 28, 14, 3), white)
	UI.draw_ball(self, Vector2(ox + 28, oy + 46), 6.0, 0.0)
	# braço esquerdo segurando a bola
	_blk(Rect2(ox + 1, oy + 31, 8, 22), skin)
	draw_rect(Rect2(ox + 1, oy + 49, 8, 3), Color.WHITE)
	UI.draw_ball(self, Vector2(ox + 5, oy + 60), 6.0, time * 0.5)
	# braço direito apontando para o balão
	var shoulder := Vector2(ox + 46, oy + 35)
	var hand := Vector2(ox + 58, oy + 25)
	if talking:
		hand.y += floorf(sin(time * 12.0) * 2.0)
	draw_line(shoulder, hand, ink, 9.0)
	draw_line(shoulder, hand, skin, 7.0)
	draw_circle(hand, 4.5, ink)
	draw_circle(hand, 3.5, skin)
	# pescoço e cabeçax
	_blk(Rect2(ox + 24, oy + 24, 8, 6), skin_d)
	draw_circle(Vector2(ox + 28, oy + 14), 14.0, ink)
	draw_circle(Vector2(ox + 28, oy + 14), 13.0, skin)
	draw_rect(Rect2(ox + 18, oy + 1, 20, 6), Color("5b5854ff"))
	# barba cinza (desenhada antes dos olhos e da boca, que ficam por cima)
		# barba fina (cavanhaque curto)
		# barba cinza discreta: faixa fina no maxilar + bigode fino (sem cavanhaque)
	var beard := Color("9a9aa5")
	var beard_hi := Color("c4c4ce")
	# contorno externo da barba
	var beard_out := PackedVector2Array([
		Vector2(ox + 17, oy + 16), Vector2(ox + 39, oy + 16), Vector2(ox + 39, oy + 21),
		Vector2(ox + 36, oy + 25), Vector2(ox + 31, oy + 27), Vector2(ox + 25, oy + 27),
		Vector2(ox + 20, oy + 25), Vector2(ox + 17, oy + 21)])
	# "recorte" interno, pintado com a cor da pele: o que sobra do cinza é só uma faixa de ~3 pixels
	var beard_in := PackedVector2Array([
		Vector2(ox + 20, oy + 15), Vector2(ox + 36, oy + 15), Vector2(ox + 36, oy + 20),
		Vector2(ox + 33, oy + 24), Vector2(ox + 23, oy + 24), Vector2(ox + 20, oy + 20)])
	draw_colored_polygon(beard_out, beard)
	draw_colored_polygon(beard_in, skin)
	# fios mais claros
	draw_rect(Rect2(ox + 18, oy + 19, 1, 2), beard_hi)
	draw_rect(Rect2(ox + 38, oy + 19, 1, 2), beard_hi)
	draw_rect(Rect2(ox + 28, oy + 25, 1, 2), beard_hi)
	draw_rect(Rect2(ox + 22, oy + 15, 1, 2), beard_hi)
	draw_rect(Rect2(ox + 17, oy + 17, 1, 2), beard_hi)
	# bigode fino
	draw_rect(Rect2(ox + 18, oy + 15, 19, 2), beard)
	# rosto
	draw_rect(Rect2(ox + 20, oy + 10, 5, 4), Color.WHITE)
	draw_rect(Rect2(ox + 31, oy + 10, 5, 4), Color.WHITE)
	draw_rect(Rect2(ox + 22, oy + 11, 2, 3), ink)
	draw_rect(Rect2(ox + 33, oy + 11, 2, 3), ink)
	draw_rect(Rect2(ox + 19, oy + 8, 7, 1), Color("2b1b12"))
	draw_rect(Rect2(ox + 30, oy + 8, 7, 1), Color("2b1b12"))
	if talking and int(time * 10.0) % 2 == 0:
		draw_rect(Rect2(ox + 23, oy + 18, 10, 5), ink)
		draw_rect(Rect2(ox + 24, oy + 18, 8, 2), Color.WHITE)
	else:
		draw_rect(Rect2(ox + 23, oy + 19, 10, 1), ink)
		draw_rect(Rect2(ox + 22, oy + 18, 1, 1), ink)
		draw_rect(Rect2(ox + 33, oy + 18, 1, 1), ink)

# ---------------------------------------------------------------- balão de fala

func _draw_bubble(txt: String, done: bool) -> void:
	draw_rect(BUBBLE.grow(2), ink)
	draw_rect(BUBBLE, Color("f4f4ff"))
	draw_colored_polygon(PackedVector2Array([Vector2(81, 104), Vector2(62, 118), Vector2(81, 128)]), ink)
	draw_colored_polygon(PackedVector2Array([Vector2(79, 108), Vector2(67, 118), Vector2(79, 124)]), Color("f4f4ff"))
	PixelFont.text(self, txt, Vector2(BUBBLE.position.x + 8.0, BUBBLE.position.y + 8.0), 1, ink, 0, Color(0, 0, 0, 0))
	if done and int(time * 3.0) % 2 == 0:
		draw_colored_polygon(PackedVector2Array([Vector2(362, 168), Vector2(372, 168), Vector2(367, 174)]), Color("d62828"))

# ---------------------------------------------------------------- quadro ilustrado

func _t(o: Vector2, s: String, x: float, y: float, col: Color, align: int = 1, sc: int = 1) -> void:
	PixelFont.text(self, s, o + Vector2(x, y), sc, col, align)

func _draw_board(id: String, title: String) -> void:
	draw_rect(BOARD.grow(2), ink)
	draw_rect(BOARD, Color("10102a", 0.92))
	draw_rect(Rect2(BOARD.position, Vector2(BOARD.size.x, 2)), Color("4a4a8a"))
	var o: Vector2 = BOARD.position
	var yel := Color("ffd54f")
	var cy := Color("9be7ff")
	var gr := Color("6dff8a")
	match id:
		"hoop":
			UI.draw_cannon(self, o + Vector2(24, 60), deg_to_rad(40.0))
			UI.draw_hoop(self, o + Vector2(244, 38), 11.0, 22.0, o.y + 74.0, 0.0)
			var u: float = fposmod(time, 2.6) / 2.0
			if u <= 1.0:
				var bp := Vector2(lerpf(40.0, 244.0, u), lerpf(52.0, 38.0, u) - 4.0 * u * (1.0 - u) * 30.0)
				UI.draw_ball(self, o + bp, 3.0, time * 8.0)
			_t(o, title, 143, 4, yel)
		"planets":
			var names: Array = ["Terra", "Lua", "Marte"]
			for i in range(3):
				var px: float = 48.0 + float(i) * 95.0
				UI.draw_planet(self, names[i], o + Vector2(px, 28), 18.0)
				_t(o, (names[i] as String), px, 52, yel)
				_t(o, "G = %s M/S²" % Global.fmt(Global.GRAVITIES[names[i]], 2), px, 63, cy)
		"controls":
			_t(o, "VELOCIDADE", 8, 10, Color.WHITE, 0)
			draw_rect(Rect2(o.x + 88, o.y + 11, 110, 5), Color("2a2a55"))
			draw_rect(Rect2(o.x + 88, o.y + 11, 62, 5), Color("ff9f1c"))
			draw_rect(Rect2(o.x + 147, o.y + 8, 7, 11), Color("f1f1ff"))
			_t(o, "ÂNGULO", 8, 30, Color.WHITE, 0)
			draw_rect(Rect2(o.x + 88, o.y + 31, 110, 5), Color("2a2a55"))
			draw_rect(Rect2(o.x + 88, o.y + 31, 40, 5), Color("2ec4b6"))
			draw_rect(Rect2(o.x + 125, o.y + 28, 7, 11), Color("f1f1ff"))
			draw_rect(Rect2(o.x + 212, o.y + 8, 66, 30), ink)
			draw_rect(Rect2(o.x + 213, o.y + 9, 64, 28), Color("d62828"))
			_t(o, "DISPARAR", 245, 20, Color.WHITE)
			draw_rect(Rect2(o.x + 8, o.y + 50, 90, 16), Color("2a6fd6"))
			_t(o, "PRÉVIA: SIM", 53, 55, Color.WHITE)
			for k in range(15):
				var fx: float = 124.0 + float(k) * 10.0
				var uu: float = float(k) / 14.0
				var fy: float = 66.0 - 4.0 * uu * (1.0 - uu) * 40.0
				draw_rect(Rect2(o.x + fx, o.y + fy, 2, 2), Color(0.3, 1.0, 0.5, 0.85))
		"free":
			_t(o, "X = X0 + VX*T", 143, 8, cy)
			_t(o, "Y = Y0 + VY*T - G*T²/2", 143, 22, gr)
			_t(o, "ALCANCE, ALTURA E TEMPO APARECEM", 143, 44, Color.WHITE)
			_t(o, "NO PAINEL INFERIOR!", 143, 56, Color.WHITE)
		"comp":
			UI.draw_bricks(self, Rect2(o.x + 24, o.y + 24, 12, 46), Color("a0522d"))
			UI.draw_bricks(self, Rect2(o.x + 252, o.y + 34, 12, 36), Color("a0522d"))
			_t(o, "VX = V*COS(A)", 143, 6, cy)
			_t(o, "VY = V*SEN(A)", 143, 20, gr)
			_t(o, "EX.: V=20 E A=60°", 143, 38, Color.WHITE)
			_t(o, "VX=10,0   VY=17,3", 143, 52, yel)
		"locked":
			_t(o, "REGULADORES TRAVADOS!", 143, 5, Color("ff6b6b"))
			_t(o, "V = ?", 44, 26, yel, 1, 2)
			_t(o, "A = ?", 242, 26, Color("2ec4b6"), 1, 2)
			var lc: Vector2 = o + Vector2(143, 30)
			draw_arc(lc, 8.0, PI, TAU, 12, ink, 5.0)
			draw_arc(lc, 8.0, PI, TAU, 12, Color("c0c0d0"), 3.0)
			draw_rect(Rect2(lc.x - 14, lc.y, 28, 22), ink)
			draw_rect(Rect2(lc.x - 13, lc.y + 1, 26, 20), Color("ffcc1a"))
			draw_rect(Rect2(lc.x - 2, lc.y + 8, 4, 7), ink)
			_t(o, "USE AS FÓRMULAS PARA DESCOBRIR!", 143, 62, Color.WHITE)
		"ang":
			_t(o, "FASE 4: ACHE O ÂNGULO", 143, 5, yel)
			_t(o, "VX = V*COS(A)", 143, 19, cy)
			_t(o, "A = ARCCOS(VX/V)", 143, 33, gr)
			_t(o, "EX.: VX=10 E V=20", 143, 47, Color.WHITE)
			_t(o, "A = ARCCOS(10/20) = 60°", 143, 61, yel)
		"vel":
			_t(o, "FASE 5: ACHE A VELOCIDADE", 143, 5, yel)
			_t(o, "VY = V*SEN(A)", 143, 19, cy)
			_t(o, "V = VY/SEN(A)", 143, 33, gr)
			_t(o, "EX.: VY=10 E A=30°", 143, 47, Color.WHITE)
			_t(o, "V = 10/SEN(30) = 20", 143, 61, yel)
		"both":
			_t(o, "FASE 6: ACHE V E O ÂNGULO", 143, 5, yel)
			_t(o, "V = RAIZ(VX²+VY²)", 143, 19, cy)
			_t(o, "A = ARCTAN(VY/VX)", 143, 33, gr)
			_t(o, "EX.: VX=12 E VY=16", 143, 47, Color.WHITE)
			_t(o, "V = 20   A = 53°", 143, 61, yel)
		"score":
			_t(o, "ACERTOU = 100 PONTOS", 143, 8, yel)
			_t(o, "+ 50 POR TENTATIVA SOBRANDO", 143, 22, cy)
			_t(o, "TENT.", 100, 40, cy, 0)
			for i in range(5):
				draw_circle(o + Vector2(140.0 + float(i) * 8.0, 43.0), 2.5, Color("ff6b6b") if i < 3 else Color("3a3a5a"))
			_t(o, "6 FASES: ZERE TUDO E VENÇA!", 143, 60, gr)
