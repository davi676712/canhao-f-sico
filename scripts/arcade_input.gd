extends Control
# Campo de texto numérico estilo arcade. Clique para digitar (dígitos e vírgula/ponto).
# Sinais: submitted (Enter), tabbed (Tab).

signal submitted
signal tabbed
signal edited

const PixelFont = preload("res://scripts/pixel_font.gd")
const MAX_LEN := 5

# 0 = normal, 1 = erro (vermelho), 2 = correto (verde)
var state: int = 0
var value_text: String = ""

func _ready() -> void:
	focus_mode = Control.FOCUS_CLICK
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_IBEAM

func _notification(what: int) -> void:
	if what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT:
		queue_redraw()

func _process(_delta: float) -> void:
	if has_focus():
		queue_redraw()

func clear() -> void:
	value_text = ""
	state = 0
	queue_redraw()

func is_blank() -> bool:
	return value_text == ""

func get_number() -> float:
	return value_text.replace(",", ".").to_float()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		grab_focus()
		accept_event()
		return
	if not (event is InputEventKey) or not event.pressed:
		return
	var k: InputEventKey = event
	accept_event()
	if k.keycode == KEY_BACKSPACE:
		if value_text.length() > 0:
			value_text = value_text.substr(0, value_text.length() - 1)
			state = 0
			edited.emit()
	elif k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER:
		submitted.emit()
	elif k.keycode == KEY_TAB:
		tabbed.emit()
	elif k.keycode == KEY_ESCAPE:
		release_focus()
	elif k.unicode > 0 and value_text.length() < MAX_LEN:
		var ch: String = char(k.unicode)
		if "0123456789".contains(ch):
			value_text += ch
			state = 0
			edited.emit()
		elif (ch == "," or ch == ".") and value_text != "" and not value_text.contains(","):
			value_text += ","
			state = 0
			edited.emit()
	queue_redraw()

func _draw() -> void:
	var border: Color = Color("4a4a8a")
	if state == 1:
		border = Color("ff6b6b")
	elif state == 2:
		border = Color("6dff8a")
	elif has_focus():
		border = Color("ffd54f")
	draw_rect(Rect2(Vector2.ZERO, size), Color("0b0b1a"))
	draw_rect(Rect2(Vector2.ZERO, size), border, false, 1.0)
	var col: Color = Color.WHITE
	if state == 1:
		col = Color("ff9a9a")
	elif state == 2:
		col = Color("6dff8a")
	var shown: String = value_text
	if has_focus() and int(Time.get_ticks_msec() / 400.0) % 2 == 0:
		shown += "_"
	PixelFont.text(self, shown, Vector2(3, floorf((size.y - 7.0) / 2.0)), 1, col, 0, Color(0, 0, 0, 0))
