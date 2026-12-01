extends RefCounted
# Desenhos de cenário, canhão, alvo e planetas (pixel art feita com formas simples).

static func theme(planet: String) -> Dictionary:
	if planet == "Lua":
		return {
			"sky": [Color("02020a"), Color("05050f"), Color("070714")],
			"mount": Color("3a3a48"),
			"g1": Color("8a8a96"), "g2": Color("7c7c88"), "top": Color("b4b4c0"),
			"stars": true}
	if planet == "Marte":
		return {
			"sky": [Color("3a0f0f"), Color("5a1a12"), Color("8a2a16"), Color("b84a20"), Color("d9783a"), Color("f0a860")],
			"mount": Color("5a1c10"),
			"g1": Color("a33c1e"), "g2": Color("94341a"), "top": Color("d9683a"),
			"stars": false}
	return {
		"sky": [Color("1b1464"), Color("2a1b7a"), Color("4a2189"), Color("7b2a8f"), Color("b43a8a"), Color("e8556f"), Color("f58a4c"), Color("ffc15e")],
		"mount": Color("2a1456"),
		"g1": Color("2f7d3a"), "g2": Color("297034"), "top": Color("57c05f"),
		"stars": true}

static func draw_background(c: CanvasItem, gy: float, planet: String = "Terra", time: float = 0.0, bottom: float = 216.0) -> void:
	var th: Dictionary = theme(planet)
	var sky: Array = th["sky"]
	var bh: float = ceilf(gy / float(sky.size()))
	for i in range(sky.size()):
		c.draw_rect(Rect2(0, i * bh, 384, bh), sky[i])

	if th["stars"]:
		for i in range(40):
			var sx: int = (i * 83 + 17) % 384
			var sy: int = (i * 47 + 5) % int(gy * 0.5)
			if (int(time * 2.0) + i) % 7 != 0:
				c.draw_rect(Rect2(sx, sy, 1, 1), Color(1, 1, 1, 0.85))

	if planet == "Terra":
		c.draw_circle(Vector2(300, gy - 26), 15.0, Color("ffe08a"))
		for k in range(4):
			c.draw_rect(Rect2(285, gy - 22 + k * 4, 30, 1 + int(k / 2.0)), Color("f58a4c"))
	elif planet == "Lua":
		draw_planet(c, "Terra", Vector2(320, 34), 14.0)
	elif planet == "Marte":
		c.draw_circle(Vector2(300, gy - 40), 5.0, Color("ffe6c0"))

	var pts := PackedVector2Array([
		Vector2(0, gy), Vector2(0, gy - 14), Vector2(30, gy - 30), Vector2(52, gy - 18),
		Vector2(80, gy - 42), Vector2(110, gy - 22), Vector2(140, gy - 34), Vector2(170, gy - 16),
		Vector2(210, gy - 38), Vector2(250, gy - 20), Vector2(290, gy - 44), Vector2(330, gy - 24),
		Vector2(360, gy - 34), Vector2(384, gy - 18), Vector2(384, gy)])
	c.draw_colored_polygon(pts, th["mount"])

	var cols: Array = [th["g1"], th["g2"]]
	var y: float = gy
	var row: int = 0
	while y < bottom:
		for k in range(48):
			c.draw_rect(Rect2(k * 8, y, 8, 8), cols[(k + row) % 2])
		y += 8.0
		row += 1
	c.draw_rect(Rect2(0, gy, 384, 2), th["top"])

static func draw_cannon(c: CanvasItem, pivot: Vector2, ang: float, recoil: float = 0.0) -> void:
	var dir := Vector2(cos(ang), -sin(ang))
	var base: Vector2 = pivot - dir * recoil
	var tip: Vector2 = base + dir * 16.0
	c.draw_line(base, tip, Color("1c1c2a"), 8.0)
	c.draw_line(base, tip, Color("6b7280"), 6.0)
	c.draw_line(base + dir * 2.0, tip - dir * 2.0, Color("a0a8b8"), 2.0)
	c.draw_circle(tip, 4.5, Color("1c1c2a"))
	c.draw_circle(tip, 3.5, Color("4b5563"))
	c.draw_rect(Rect2(pivot.x - 10, pivot.y + 4, 20, 4), Color("1c1c2a"))
	c.draw_circle(pivot, 8.0, Color("1c1c2a"))
	c.draw_circle(pivot, 7.0, Color("8b5a2b"))
	c.draw_line(pivot + Vector2(-6, 0), pivot + Vector2(6, 0), Color("5c3a1a"), 1.0)
	c.draw_line(pivot + Vector2(0, -6), pivot + Vector2(0, 6), Color("5c3a1a"), 1.0)
	c.draw_circle(pivot, 2.0, Color("e0c070"))

static func draw_target(c: CanvasItem, pos: Vector2, r: float, flash: bool = false) -> void:
	var red: Color = Color("ff8a8a") if flash else Color("d62828")
	c.draw_circle(pos, r + 1.0, Color("1c1c2a"))
	c.draw_circle(pos, r, red)
	c.draw_circle(pos, r * 0.7, Color.WHITE)
	c.draw_circle(pos, r * 0.45, red)
	c.draw_circle(pos, r * 0.2, Color.WHITE)

static func draw_hoop(c: CanvasItem, rim: Vector2, half: float, board_h: float, ground_y: float, swing: float = 0.0) -> void:
	var fx: float = rim.x - half
	var bx: float = rim.x + half
	# poste e base
	c.draw_rect(Rect2(bx + 1.0, rim.y + 2.0, 4, ground_y - rim.y - 2.0), Color("1c1c2a"))
	c.draw_rect(Rect2(bx + 2.0, rim.y + 2.0, 2, ground_y - rim.y - 2.0), Color("9aa0b5"))
	c.draw_rect(Rect2(bx - 3.0, ground_y - 3.0, 12, 3), Color("1c1c2a"))
	# tabela
	c.draw_rect(Rect2(bx, rim.y - board_h - 1.0, 6, board_h + 5.0), Color("1c1c2a"))
	c.draw_rect(Rect2(bx + 1.0, rim.y - board_h, 4, board_h + 3.0), Color("f4f4ff"))
	c.draw_rect(Rect2(bx + 1.0, rim.y - board_h, 4, 3), Color("d62828"))
	# rede
	var bot: float = rim.y + 11.0
	var sw: float = swing * 3.0
	for i in range(5):
		var u: float = float(i) / 4.0
		var top_p := Vector2(lerpf(fx + 1.0, bx - 1.0, u), rim.y + 1.0)
		var bot_p := Vector2(lerpf(rim.x - half * 0.55, rim.x + half * 0.55, u) + sw, bot)
		c.draw_line(top_p, bot_p, Color(1, 1, 1, 0.85), 1.0)
	for k in range(2):
		var f: float = 0.4 + float(k) * 0.4
		var l_top := Vector2(fx + 1.0, rim.y + 1.0)
		var l_bot := Vector2(rim.x - half * 0.55 + sw, bot)
		var r_top := Vector2(bx - 1.0, rim.y + 1.0)
		var r_bot := Vector2(rim.x + half * 0.55 + sw, bot)
		c.draw_line(l_top.lerp(l_bot, f), r_top.lerp(r_bot, f), Color(1, 1, 1, 0.6), 1.0)
	# aro
	c.draw_rect(Rect2(fx, rim.y - 1.0, bx - fx, 2), Color("ff7b2f"))
	c.draw_circle(Vector2(fx, rim.y), 1.8, Color("d9531e"))
	c.draw_circle(Vector2(bx, rim.y), 1.8, Color("d9531e"))

static func draw_ball(c: CanvasItem, pos: Vector2, r: float, rot: float = 0.0) -> void:
	c.draw_circle(pos, r + 1.0, Color("1c1c2a"))
	c.draw_circle(pos, r, Color("ff8c1a"))
	var d1 := Vector2(cos(rot), sin(rot)) * r
	var d2 := Vector2(-sin(rot), cos(rot)) * r
	c.draw_line(pos - d1, pos + d1, Color("3a1a05"), 1.0)
	c.draw_line(pos - d2, pos + d2, Color("3a1a05"), 1.0)

static func draw_bricks(c: CanvasItem, r: Rect2, col: Color) -> void:
	c.draw_rect(r, col)
	var dark: Color = col.darkened(0.4)
	var y: float = r.position.y + 4.0
	var row: int = 0
	while y < r.end.y:
		c.draw_rect(Rect2(r.position.x, y, r.size.x, 1), dark)
		var x: float = r.position.x + (4.0 if row % 2 == 0 else 8.0)
		while x < r.end.x:
			c.draw_rect(Rect2(x, y - 4.0, 1, 4), dark)
			x += 8.0
		y += 4.0
		row += 1
	c.draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 1), col.lightened(0.4))
	c.draw_rect(r, Color("1c1c2a"), false, 1.0)

static func draw_planet(c: CanvasItem, planet: String, center: Vector2, r: float) -> void:
	var k: float = r / 24.0
	var base: Color
	var spots: Array = []
	var spot_col: Color
	if planet == "Lua":
		base = Color("b8b8c4")
		spot_col = Color("8e8e9c")
		spots = [[-8, -5, 5], [8, 6, 6], [-2, 12, 3]]
	elif planet == "Marte":
		base = Color("c1440e")
		spot_col = Color("8f2d0a")
		spots = [[-6, -8, 6], [10, 2, 5], [-10, 8, 4]]
	else:
		base = Color("1e5aa8")
		spot_col = Color("3fa34d")
		spots = [[-8, -6, 8], [9, 4, 7], [-3, 10, 5]]
	c.draw_circle(center, r + 1.5, Color("0b0b1a"))
	c.draw_circle(center, r, base)
	for s in spots:
		c.draw_circle(center + Vector2(float(s[0]), float(s[1])) * k, float(s[2]) * k, spot_col)
	if planet == "Marte":
		c.draw_circle(center + Vector2(0, -20) * k, 4.0 * k, Color("f2e8e0"))
	if planet == "Terra":
		c.draw_rect(Rect2(center.x - 12 * k, center.y - 12 * k, 8 * k, 2 * k), Color(1, 1, 1, 0.8))
	c.draw_circle(center + Vector2(-9, -10) * k, 3.0 * k, Color(1, 1, 1, 0.25))
