extends Control
# Botão estilo arcade (chanfrado, texto em fonte de bits). Sinal: pressed.

signal pressed

const PixelFont = preload("res://scripts/pixel_font.gd")

var label: String = ""
var color: Color = Color("e63946")
var font_scale: int = 1
var sound: String = "blip"
var text_bottom: bool = false
var decor: Callable = Callable()
var disabled: bool = false: set = _set_disabled
var selected: bool = false: set = _set_selected

var _hover: bool = false
var _down: bool = false

func _set_disabled(v: bool) -> void:
	disabled = v
	_down = false
	queue_redraw()

func _set_selected(v: bool) -> void:
	selected = v
	queue_redraw()

func setup(text: String, pos: Vector2, sz: Vector2, col: Color, sc: int = 1) -> void:
	label = text
	position = pos
	size = sz
	custom_minimum_size = sz
	color = col
	font_scale = sc

func _ready() -> void:
	mouse_entered.connect(_on_enter)
	mouse_exited.connect(_on_exit)

func _on_enter() -> void:
	_hover = true
	queue_redraw()

func _on_exit() -> void:
	_hover = false
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if disabled:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_down = true
		else:
			var was_down: bool = _down
			_down = false
			if was_down and Rect2(Vector2.ZERO, size).has_point(event.position):
				if sound != "":
					Sfx.play(sound)
				pressed.emit()
		queue_redraw()

func _draw() -> void:
	var base: Color = color
	if disabled:
		base = Color("4a4a60")
	elif _down:
		base = color.darkened(0.25)
	elif _hover or selected:
		base = color.lightened(0.18)
	var w: float = size.x
	var h: float = size.y
	draw_rect(Rect2(0, 0, w, h), Color("0b0b1a"))
	draw_rect(Rect2(1, 1, w - 2, h - 2), base)
	if not _down:
		var hi: Color = base.lightened(0.5)
		var lo: Color = base.darkened(0.5)
		draw_rect(Rect2(1, 1, w - 2, 1), hi)
		draw_rect(Rect2(1, 1, 1, h - 2), hi)
		draw_rect(Rect2(1, h - 2, w - 2, 1), lo)
		draw_rect(Rect2(w - 2, 1, 1, h - 2), lo)
	if decor.is_valid():
		decor.call(self, Rect2(0, 0, w, h))
	if selected:
		var yel: Color = Color("ffd54f")
		draw_rect(Rect2(0, 0, w, 2), yel)
		draw_rect(Rect2(0, h - 2, w, 2), yel)
		draw_rect(Rect2(0, 0, 2, h), yel)
		draw_rect(Rect2(w - 2, 0, 2, h), yel)
	var lines: PackedStringArray = label.split("\n")
	var block_h: int = 7 * font_scale + (lines.size() - 1) * 9 * font_scale
	var ty: float
	if text_bottom:
		ty = h - 6.0 - float(block_h)
	else:
		ty = floorf((h - float(block_h)) / 2.0)
	if _down:
		ty += 1.0
	var tc: Color = Color("8a8aa0") if disabled else Color.WHITE
	PixelFont.text(self, label, Vector2(w / 2.0, ty), font_scale, tc, 1)
