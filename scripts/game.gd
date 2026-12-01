extends Control
# Tela principal: simulação do lançamento oblíquo (visual arcade, 384x216).
#   x(t) = x0 + v0·cos(θ)·t
#   y(t) = y0 + v0·sen(θ)·t − g·t²/2

const UI = preload("res://scripts/ui.gd")
const PixelFont = preload("res://scripts/pixel_font.gd")
const ArcadeButton = preload("res://scripts/arcade_button.gd")
const ArcadeSlider = preload("res://scripts/arcade_slider.gd")
const ArcadeOverlay = preload("res://scripts/arcade_overlay.gd")
const ArcadeInput = preload("res://scripts/arcade_input.gd")

const S := 8.0 / 3.0                # pixels por metro
const GROUND_Y := 148.0
const PIVOT := Vector2(28, 140)
const BARREL_LEN := 16.0
const RIM_HALF := 11.0             # metade da abertura do aro (px)
const BOARD_H := 22.0
const PROJ_R := 3.0
const TIME_SCALE := 1.5
const PANEL_Y := 166.0
var shot_vx: float = 0.0
var shot_vy: float = 0.0

var level: Dictionary = {}
var attempts_left: int = 0
var flying: bool = false
var t: float = 0.0
var v0: float = 0.0
var ang: float = 0.0
var launch: Vector2 = Vector2.ZERO
var trail: PackedVector2Array = PackedVector2Array()
var last_trail: PackedVector2Array = PackedVector2Array()
var target_pos: Vector2 = Vector2.ZERO   # centro do aro
var prev_p: Vector2 = Vector2.ZERO
var net_t: float = 0.0
var obstacles: Array = []
var obstacle_cols: Array = []
var show_preview: bool = false
var overlay_action: String = ""
var status_text: String = ""
var time_alive: float = 0.0
var flash_t: float = 0.0
var target_flash: float = 0.0
var parts: Array = []
var pending: Dictionary = {}
var pending_t: float = 0.0

var sld_v
var sld_a
var btn_fire
var btn_prev
var btn_menu
var overlay
var in_vx
var in_vy
var mode: String = ""          # "", "comp", "ang", "vel" ou "both" (ver Global.LEVELS)
var locked: bool = false       # reguladores travados (fases finais)
var mask_v: bool = false       # velocidade ainda desconhecida (mostra "?")
var mask_a: bool = false       # ângulo ainda desconhecido (mostra "?")

func _ready() -> void:
	sld_v = ArcadeSlider.new()
	sld_v.setup(5.0, 50.0, 0.5, 20.0)
	sld_v.position = Vector2(66, 171)
	sld_v.size = Vector2(80, 12)
	add_child(sld_v)

	sld_a = ArcadeSlider.new()
	sld_a.setup(5.0, 85.0, 1.0, 45.0)
	sld_a.accent = Color("2ec4b6")
	sld_a.position = Vector2(66, 191)
	sld_a.size = Vector2(80, 12)
	add_child(sld_a)
	sld_v.mouse_filter = Control.MOUSE_FILTER_STOP
	sld_a.mouse_filter = Control.MOUSE_FILTER_STOP
	sld_v.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	sld_a.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	btn_fire = ArcadeButton.new()
	btn_fire.setup("DISPARAR", Vector2(300, 170), Vector2(80, 22), Color("d62828"), 1)
	btn_fire.sound = ""
	add_child(btn_fire)

	btn_menu = ArcadeButton.new()
	btn_menu.setup("MENU", Vector2(300, 196), Vector2(80, 16), Color("4a4a8a"), 1)
	add_child(btn_menu)

	btn_prev = ArcadeButton.new()
	btn_prev.setup("PRÉVIA: NÃO", Vector2(206, 199), Vector2(90, 13), Color("2a6fd6"), 1)
	add_child(btn_prev)

	# Campos onde o jogador digita Vx e Vy (a partir da fase 3).
	in_vx = ArcadeInput.new()
	in_vx.position = Vector2(104, 17)
	in_vx.size = Vector2(46, 12)
	add_child(in_vx)

	in_vy = ArcadeInput.new()
	in_vy.position = Vector2(104, 32)
	in_vy.size = Vector2(46, 12)
	add_child(in_vy)

	overlay = ArcadeOverlay.new()
	add_child(overlay)

	sld_v.value_changed.connect(_on_param_changed)
	sld_a.value_changed.connect(_on_param_changed)
	btn_fire.pressed.connect(_on_fire)
	btn_prev.pressed.connect(_on_preview)
	btn_menu.pressed.connect(_on_menu)
	overlay.confirmed.connect(_on_overlay_confirmed)
	in_vx.submitted.connect(func(): in_vy.grab_focus())
	in_vx.tabbed.connect(func(): in_vy.grab_focus())
	in_vy.submitted.connect(_on_fire)
	in_vy.tabbed.connect(func(): in_vx.grab_focus())

	_setup_level()

func _setup_level() -> void:
	level = Global.LEVELS[Global.level_index]
	attempts_left = level["att"]
	var d: float = level["d"]
	var th: float = level["th"]
	target_pos = Vector2(PIVOT.x + d * S, GROUND_Y - th * S)
	obstacles.clear()
	obstacle_cols.clear()
	for o in level["obs"]:
		var w: float = float(o[1]) * S
		var h: float = float(o[2]) * S
		obstacles.append(Rect2(PIVOT.x + float(o[0]) * S - w / 2.0, GROUND_Y - h, w, h))
		obstacle_cols.append(Color("a0522d"))
	trail = PackedVector2Array()
	last_trail = PackedVector2Array()
	parts.clear()
	flying = false
	pending = {}
	pending_t = 0.0
	overlay.visible = false
	btn_fire.disabled = false
	status_text = "FAÇA A CESTA A %d M DO CANHÃO!" % int(d)
	mode = level.get("mode", "")
	locked = mode == "ang" or mode == "vel" or mode == "both"
	mask_v = mode == "vel" or mode == "both"
	mask_a = mode == "ang" or mode == "both"
	sld_v.locked = locked
	sld_a.locked = locked
	if locked:
		# Mostra só o que o enunciado entrega; a incógnita fica em "?" e o regulador no início.
		var sol: Array = _sol()
		sld_v.value = sld_v.min_value if mask_v else float(sol[0])
		sld_a.value = sld_a.min_value if mask_a else float(sol[1])
		sld_v.queue_redraw()
		sld_a.queue_redraw()
	show_preview = false
	btn_prev.label = "PRÉVIA: NÃO"
	btn_prev.disabled = locked
	btn_prev.queue_redraw()
	in_vx.clear()
	in_vy.clear()
	in_vx.release_focus()
	in_vy.release_focus()
	_place_fields()
	match mode:
		"comp":
			status_text += "\nCALCULE VX E VY PARA DISPARAR"
		"ang":
			status_text += "\nTRAVADO! ACHE O ÂNGULO PELA FÓRMULA"
		"vel":
			status_text += "\nTRAVADO! ACHE A VELOCIDADE (V)"
		"both":
			status_text += "\nTRAVADO! ACHE V E O ÂNGULO"

	# Jogo salvo: retoma com as tentativas restantes e os reguladores da última tentativa.
	if Global.resume_attempts >= 0:
		attempts_left = clampi(Global.resume_attempts, 1, int(level["att"]))
		if not locked and Global.resume_v >= 0.0:
			sld_v.value = clampf(Global.resume_v, sld_v.min_value, sld_v.max_value)
			sld_a.value = clampf(Global.resume_a, sld_a.min_value, sld_a.max_value)
			sld_v.queue_redraw()
			sld_a.queue_redraw()
		status_text = "JOGO RETOMADO!\n" + status_text
		Global.resume_attempts = -1
		Global.resume_v = -1.0
		Global.resume_a = -1.0
	_save_progress()

# Grava o progresso (fase, tentativas restantes, pontos e reguladores) para o "JOGO SALVO".
func _save_progress() -> void:
	Global.save_game(attempts_left, sld_v.value, sld_a.value)

# Fases com campos para digitar (comp, ang, vel, both).
func _needs_input() -> bool:
	return mode != ""

# Solução [V, A] da fase travada, para o planeta escolhido.
func _sol() -> Array:
	return level["sol"][Global.gravity_name]

# Posição e visibilidade dos campos conforme o tipo de fase.
func _place_fields() -> void:
	in_vx.visible = mode != ""
	in_vy.visible = mode == "comp" or mode == "both"
	in_vx.size = Vector2(46, 12)
	in_vy.size = Vector2(46, 12)
	match mode:
		"comp":
			in_vx.position = Vector2(104, 17)
			in_vy.position = Vector2(104, 32)
		"ang":
			in_vx.position = Vector2(62, 41)
		"vel":
			in_vx.position = Vector2(20, 41)
		"both":
			in_vx.position = Vector2(104, 31)
			in_vy.position = Vector2(104, 46)

# Campos ativos, na ordem em que aparecem.
func _fields() -> Array:
	if mode == "comp" or mode == "both":
		return [in_vx, in_vy]
	return [in_vx]

# Respostas esperadas: [valor, tolerância, nome], na mesma ordem dos campos.
func _expected() -> Array:
	var tol_v: float = 0.3
	var tol_a: float = 1.0
	match mode:
		"comp":
			var c: Dictionary = calcular_componentes()
			return [[float(c["vx"]), Global.INPUT_TOLERANCE, "VX"], [float(c["vy"]), Global.INPUT_TOLERANCE, "VY"]]
		"ang":
			return [[float(_sol()[1]), tol_a, "ÂNGULO"]]
		"vel":
			return [[float(_sol()[0]), tol_v, "VELOCIDADE"]]
		"both":
			return [[float(_sol()[0]), tol_v, "V"], [float(_sol()[1]), tol_a, "ÂNGULO"]]
	return []

func _on_param_changed(_value: float) -> void:
	# Atualiza as fórmulas e a prévia sempre que um regulador mudar.
	# Mudou velocidade/ângulo: os valores digitados deixam de valer e precisam ser recalculados.
	if mode == "comp":
		in_vx.clear()
		in_vy.clear()
	queue_redraw()

# Confere os valores digitados. Retorna true se todos estiverem corretos.
func _validate_inputs() -> bool:
	var fields: Array = _fields()
	var esperado: Array = _expected()
	for f in fields:
		if f.is_blank():
			status_text = "PREENCHA OS CAMPOS DAS FÓRMULAS!"
			f.grab_focus()
			Sfx.play("miss")
			return false
	var wrong: PackedStringArray = PackedStringArray()
	for i in range(fields.size()):
		var e: Array = esperado[i]
		var ok: bool = absf(fields[i].get_number() - float(e[0])) <= float(e[1])
		fields[i].state = 2 if ok else 1
		if not ok:
			wrong.append(e[2])
	if wrong.is_empty():
		return true
	var dica: String = "EM GRAUS" if mode == "ang" else "1 CASA DECIMAL"
	status_text = "%s %s!\nREVEJA O CÁLCULO (%s)" % [
		" E ".join(wrong), "INCORRETOS" if wrong.size() > 1 else "INCORRETO", dica]
	Sfx.play("miss")
	return false

# Fases travadas: acertou a fórmula, então o canhão é regulado com a solução.
func _apply_solution() -> void:
	if not locked or not (mask_v or mask_a):
		return
	var sol: Array = _sol()
	sld_v.value = float(sol[0])
	sld_a.value = float(sol[1])
	sld_v.queue_redraw()
	sld_a.queue_redraw()
	mask_v = false
	mask_a = false
	btn_prev.disabled = false

func _input(event: InputEvent) -> void:
	# Clicar fora dos campos tira o foco do teclado (para Enter/Espaço voltarem a disparar).
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var f = get_viewport().gui_get_focus_owner()
		if f != null and (f == in_vx or f == in_vy):
			if not (f as Control).get_global_rect().has_point(event.position):
				(f as Control).release_focus()

func _on_preview() -> void:
	show_preview = not show_preview
	btn_prev.label = "PRÉVIA: SIM" if show_preview else "PRÉVIA: NÃO"
	btn_prev.queue_redraw()

func _on_fire() -> void:
	if flying or attempts_left <= 0 or overlay.visible or not pending.is_empty():
		return

	# Fase 3 em diante: só dispara se Vx e Vy digitados estiverem corretos.
	if _needs_input() and not _validate_inputs():
		return
	_apply_solution()
	in_vx.release_focus()
	in_vy.release_focus()

	# Os componentes são calculados diretamente pelos reguladores.
	var angulo_rad: float = deg_to_rad(sld_a.value)
	shot_vx = sld_v.value * cos(angulo_rad)
	shot_vy = sld_v.value * sin(angulo_rad)
	v0 = sld_v.value
	ang = angulo_rad

	# Posicionar a bola na ponta do canhão.
	launch = PIVOT + Vector2(cos(ang), -sin(ang)) * BARREL_LEN

	t = 0.0
	trail = PackedVector2Array([launch])
	prev_p = launch
	flying = true

	btn_fire.disabled = true
	status_text = "BOLA NO AR..."
	flash_t = 0.12

	Sfx.play("shot")
	_burst(launch, 8, [Color("d0d0d0"), Color("8a8a8a"), Color("ffcc33")], 35.0, 0.5)

func _pos_at(tt: float) -> Vector2:
	return Vector2(
		launch.x + shot_vx * tt * S,
		launch.y - (
			shot_vy * tt -
			0.5 * Global.g * tt * tt
		) * S
	)

func calcular_componentes() -> Dictionary:
	var angulo = deg_to_rad(sld_a.value)
	var velocidade = sld_v.value

	var vx = velocidade * cos(angulo)
	var vy = velocidade * sin(angulo)

	return {
		"vx": vx,
		"vy": vy
	}
	
func _process(delta: float) -> void:
	time_alive += delta
	flash_t = maxf(0.0, flash_t - delta)
	net_t = maxf(0.0, net_t - delta)

	if flying:
		var remaining: float = delta * TIME_SCALE
		while remaining > 0.0 and flying:
			var step: float = minf(0.01, remaining)
			remaining -= step
			t += step
			var p: Vector2 = _pos_at(t)
			trail.append(p)
			_check_collision(p)

	for i in range(parts.size() - 1, -1, -1):
		var q: Dictionary = parts[i]
		var v: Vector2 = q["v"]
		q["p"] = (q["p"] as Vector2) + v * delta
		v.y += 120.0 * delta
		q["v"] = v
		q["life"] = (q["life"] as float) - delta
		if (q["life"] as float) <= 0.0:
			parts.remove_at(i)

	if pending_t > 0.0:
		pending_t -= delta
		if pending_t <= 0.0:
			in_vx.release_focus()
			in_vy.release_focus()
			overlay.show_msg(pending["title"], pending["body"], pending["button"], pending["color"])
			overlay_action = pending["action"]
			pending = {}

	queue_redraw()

func _check_collision(p: Vector2) -> void:
	var fx: float = target_pos.x - RIM_HALF
	var bx: float = target_pos.x + RIM_HALF
	var ry: float = target_pos.y
	if p.distance_to(Vector2(fx, ry)) <= PROJ_R + 1.5 or p.distance_to(Vector2(bx, ry)) <= PROJ_R + 1.5:
		_end_shot(false, "BATEU NO ARO.", p, "rim")
		return
	var board := Rect2(bx + 1.0, ry - BOARD_H, 4.0, BOARD_H + 3.0)
	if board.grow(PROJ_R).has_point(p):
		_end_shot(false, "BATEU NA TABELA.", p, "rim")
		return
	if prev_p.y < ry and p.y >= ry and p.x > fx and p.x < bx:
		_end_shot(true, "", p)
		return
	prev_p = p
	for r in obstacles:
		var rect: Rect2 = r
		if rect.grow(PROJ_R).has_point(p):
			_end_shot(false, "A BOLA BATEU NUM OBSTÁCULO.", p, "rim")
			return
	if t > 0.05 and p.y >= GROUND_Y - PROJ_R:
		var dist: float = (p.x - PIVOT.x) / S
		var diff: float = dist - float(level["d"])
		var how: String = "PASSOU DA CESTA" if diff > 0.0 else "FICOU AQUÉM DA CESTA"
		_end_shot(false, "CAIU A %s M\n(%s POR %s M)." % [
			Global.fmt(dist), how, Global.fmt(absf(diff))], p)
		return
	if p.x > 420.0 or p.x < -40.0:
		_end_shot(false, "A BOLA SAIU DA TELA.", p)

func _end_shot(hit: bool, msg: String, impact: Vector2, snd: String = "miss") -> void:
	flying = false
	last_trail = trail
	Global.shots += 1
	attempts_left -= 1
	if hit:
		var pts: int = 100 + 50 * attempts_left
		Global.score += pts
		Global.hits += 1
		Global.levels_completed += 1
		net_t = 0.6
		Sfx.play("swish")
		_burst(target_pos, 40, [Color("ffd54f"), Color("ff8c1a"), Color("f4f4ff"), Color("2ec4b6")], 95.0, 0.9)
		status_text = "CESTA!"
		var is_last: bool = Global.level_index >= Global.total_levels() - 1
		if is_last:
			Global.clear_saved_game()
		else:
			# Já grava o início da próxima fase (com todas as tentativas dela).
			var next_lvl: int = Global.level_index + 1
			Global.save_game(int(Global.LEVELS[next_lvl]["att"]), sld_v.value, sld_a.value, next_lvl)
		var body: String = "+%d PONTOS" % pts
		if is_last:
			body += "\nTODAS AS FASES CONCLUÍDAS!"
		pending = {
			"title": "CESTA!", "body": body,
			"button": "VER RESULTADO" if is_last else "PRÓXIMA FASE",
			"action": "result" if is_last else "next",
			"color": Color("6dff8a")}
		pending_t = 0.9
	else:
		Sfx.play(snd)
		if snd == "rim":
			_burst(impact, 12, [Color("ffd54f"), Color("ff8c1a"), Color.WHITE], 50.0, 0.4)
		else:
			_burst(impact, 12, [Color("8b5a2b"), Color("c9a063"), Color("5c3a1a")], 45.0, 0.5)
		if attempts_left <= 0:
			Global.clear_saved_game()
			status_text = "SEM TENTATIVAS!"
			pending = {
				"title": "FIM DE TENTATIVAS", "body": msg,
				"button": "VER RESULTADO", "action": "result",
				"color": Color("ff6b6b")}
			pending_t = 0.8
		else:
			status_text = msg + "\nAJUSTE E TENTE DE NOVO"
			_save_progress()
			btn_fire.disabled = false

func _burst(pos: Vector2, count: int, cols: Array, speed: float, life: float) -> void:
	for i in range(count):
		var a: float = randf() * TAU
		var sp: float = randf_range(0.3, 1.0) * speed
		parts.append({
			"p": pos,
			"v": Vector2(cos(a), sin(a)) * sp,
			"life": life * randf_range(0.6, 1.0),
			"max": life,
			"c": cols[randi() % cols.size()]})

func _on_overlay_confirmed() -> void:
	if overlay_action == "next":
		Global.level_index += 1
		_setup_level()
	else:
		get_tree().change_scene_to_file("res://scenes/result.tscn")

func _on_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/menu.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		if overlay.visible:
			overlay.confirm()
		elif not btn_fire.disabled:
			_on_fire()

func _draw() -> void:
	UI.draw_background(self, GROUND_Y, Global.gravity_name, time_alive, PANEL_Y + 2.0)

	for i in range(obstacles.size()):
		UI.draw_bricks(self, obstacles[i], obstacle_cols[i])

	UI.draw_hoop(self, target_pos, RIM_HALF, BOARD_H, GROUND_Y, sin(time_alive * 40.0) * net_t)

	# trajetória do disparo anterior
	for i in range(0, last_trail.size(), 8):
		var gp: Vector2 = last_trail[i].floor()
		draw_rect(Rect2(gp.x, gp.y, 1, 1), Color(1, 1, 1, 0.45))

	# Prévia teórica da trajetória, atualizada pelos reguladores.
	if show_preview and not flying:
		var ang_preview: float = deg_to_rad(sld_a.value)
		var vx_preview: float = sld_v.value * cos(ang_preview)
		var vy_preview: float = sld_v.value * sin(ang_preview)
		var l0: Vector2 = PIVOT + Vector2(cos(ang_preview), -sin(ang_preview)) * BARREL_LEN
		var tt: float = 0.0
		while tt < 60.0:
			var pp := Vector2(
				l0.x + vx_preview * tt * S,
				l0.y - (vy_preview * tt - 0.5 * Global.g * tt * tt) * S)
			if pp.y > GROUND_Y or pp.x > 400.0:
				break
			var fp: Vector2 = pp.floor()
			draw_rect(Rect2(fp.x, fp.y, 2, 2), Color(0.3, 1.0, 0.5, 0.85))
			tt += 0.1

	# trajetória atual
	for i in range(0, trail.size(), 3):
		var tp: Vector2 = trail[i].floor()
		draw_rect(Rect2(tp.x, tp.y, 2, 2), Color("ffd54f") if (i / 3) % 2 == 0 else Color("ff9f1c"))

	var recoil: float = 4.0 * (flash_t / 0.12)
	var cannon_angle: float = ang if flying else deg_to_rad(sld_a.value)
	UI.draw_cannon(self, PIVOT, cannon_angle, recoil)

	if flash_t > 0.0 and trail.size() > 0:
		var tip: Vector2 = launch
		var fr: float = 2.0 + 6.0 * (flash_t / 0.12)
		draw_circle(tip, fr, Color("ff9f1c"))
		draw_circle(tip, fr * 0.55, Color("fff3b0"))

	if flying and trail.size() > 0:
		var bp: Vector2 = trail[trail.size() - 1]
		UI.draw_ball(self, bp, PROJ_R, t * 10.0)

	for q in parts:
		var d: Dictionary = q
		var col: Color = d["c"]
		col.a = clampf((d["life"] as float) / (d["max"] as float), 0.0, 1.0)
		var pp2: Vector2 = (d["p"] as Vector2).floor()
		draw_rect(Rect2(pp2.x, pp2.y, 2, 2), col)

	# Mensagem de objetivo/status alinhada à direita para não disputar espaço com o painel.
	PixelFont.text(self, status_text, Vector2(378, 20), 1, Color("ffd54f"), 2)

	# barra superior (HUD)
	draw_rect(Rect2(0, 0, 384, 13), Color("10102a"))
	draw_rect(Rect2(0, 13, 384, 1), Color("4a4a8a"))
	PixelFont.text(self, "FASE %d/%d" % [Global.level_index + 1, Global.total_levels()], Vector2(4, 4), 1, Color("ffd54f"))
	PixelFont.text(self, "PONTOS %s" % Global.score_str(Global.score), Vector2(62, 4), 1, Color.WHITE)
	PixelFont.text(self, "TENT.", Vector2(150, 4), 1, Color("9be7ff"))
	var total_att: int = level["att"] if level.has("att") else 0
	for i in range(total_att):
		var ball: Color = Color("ff6b6b") if i < attempts_left else Color("3a3a5a")
		draw_circle(Vector2(188 + i * 8, 7), 2.5, ball)
	PixelFont.text(self, "%s %s M/S²" % [Global.gravity_name, Global.fmt(Global.g, 2)], Vector2(380, 4), 1, Color("9be7ff"), 2)

	# painel de controles
	draw_rect(Rect2(0, PANEL_Y, 384, 50), Color("10102a"))
	draw_rect(Rect2(0, PANEL_Y, 384, 2), Color("4a4a8a"))
	var angulo_formula: float = deg_to_rad(sld_a.value)
	var vx_calc: float = sld_v.value * cos(angulo_formula)
	var vy_calc: float = sld_v.value * sin(angulo_formula)
	var g: float = maxf(Global.g, 0.001)
	var tf: float = maxf(0.0, 2.0 * vy_calc / g)
	var rng: float = vx_calc * tf
	var hmax: float = pow(vy_calc, 2.0) / (2.0 * g)

	# Fórmulas à esquerda: atualizadas automaticamente pelos reguladores.
	# O lado direito fica livre para a mensagem amarela do objetivo/status.
	if _needs_input():
		_draw_formula_panel()
	elif show_preview and not flying:
		draw_rect(Rect2(2, 27, 142, 29), Color("10102a", 0.92))
		draw_rect(Rect2(2, 27, 142, 1), Color("4a4a8a"))
		PixelFont.text(self, "VX=%.1f*COS(%d)=%.1f" % [sld_v.value, int(sld_a.value), vx_calc], Vector2(4, 33), 1, Color("9be7ff"))
		PixelFont.text(self, "VY=%.1f*SEN(%d)=%.1f" % [sld_v.value, int(sld_a.value), vy_calc], Vector2(4, 45), 1, Color("6dff8a"))

	# Painel inferior: resultados calculados com os reguladores.
	PixelFont.text(self, "VELOCIDADE", Vector2(4, 173), 1, Color.WHITE)
	PixelFont.text(self, "ÂNGULO", Vector2(4, 193), 1, Color.WHITE)
	var v_txt: String = "?" if mask_v else Global.fmt(sld_v.value)
	var a_txt: String = "?" if mask_a else str(int(sld_a.value))
	PixelFont.text(self, "%s M/S" % v_txt, Vector2(152, 173), 1, Color("ffd54f"))
	PixelFont.text(self, "%s°" % a_txt, Vector2(152, 193), 1, Color("2ec4b6"))
	var unknown: bool = mask_v or mask_a
	PixelFont.text(self, "ALCANCE %s M" % ("?" if unknown else Global.fmt_auto(rng)), Vector2(206, 171), 1, Color("9be7ff"))
	PixelFont.text(self, "ALTURA %s M" % ("?" if unknown else Global.fmt_auto(hmax)), Vector2(206, 181), 1, Color("9be7ff"))
	PixelFont.text(self, "TEMPO %s S" % ("?" if unknown else Global.fmt_auto(tf)), Vector2(206, 191), 1, Color("9be7ff"))

# Painel com as fórmulas de Vx e Vy. Os campos de digitação são nós filhos (ficam por cima).
func _draw_formula_panel() -> void:
	var cyan := Color("9be7ff")
	var green := Color("6dff8a")
	var yellow := Color("ffd54f")
	var box_h: float = 31.0
	var lines: Array = []   # [texto, y, cor]
	match mode:
		"comp":
			var va: String = Global.fmt(sld_v.value)
			var an: int = int(sld_a.value)
			lines = [["VX=%s*COS(%d)=" % [va, an], 20, cyan], ["VY=%s*SEN(%d)=" % [va, an], 35, green]]
		"ang":
			var sol: Array = _sol()
			var vx: float = float(sol[0]) * cos(deg_to_rad(float(sol[1])))
			box_h = 41.0
			lines = [["VX=V*COS(A)", 19, cyan],
				["%s=%s*COS(A)" % [Global.fmt(vx), Global.fmt(float(sol[0]))], 29, Color.WHITE],
				["ANGULO A=", 44, yellow]]
		"vel":
			var sol2: Array = _sol()
			var vy: float = float(sol2[0]) * sin(deg_to_rad(float(sol2[1])))
			box_h = 41.0
			lines = [["VY=V*SEN(A)", 19, green],
				["%s=V*SEN(%d)" % [Global.fmt(vy), int(sol2[1])], 29, Color.WHITE],
				["V=", 44, yellow]]
		"both":
			var sol3: Array = _sol()
			var vx3: float = float(sol3[0]) * cos(deg_to_rad(float(sol3[1])))
			var vy3: float = float(sol3[0]) * sin(deg_to_rad(float(sol3[1])))
			box_h = 47.0
			lines = [["VX=%s  VY=%s" % [Global.fmt(vx3), Global.fmt(vy3)], 19, Color.WHITE],
				["V=RAIZ(VX²+VY²)=", 34, yellow],
				["A=ARCTAN(VY/VX)=", 49, yellow]]
	draw_rect(Rect2(2, 15, 154, box_h), Color("10102a", 0.92))
	draw_rect(Rect2(2, 15, 154, 1), Color("4a4a8a"))
	for l in lines:
		PixelFont.text(self, l[0], Vector2(5, float(l[1])), 1, l[2])
