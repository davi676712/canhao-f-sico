extends Control
# Slider estilo arcade. Sinal: value_changed(value).

signal value_changed(value: float)

var min_value: float = 0.0
var max_value: float = 100.0
var step: float = 1.0
var value: float = 0.0
var accent: Color = Color("ff9f1c")
# Travado: não responde ao mouse e aparece apagado.
var locked: bool = false: set = _set_locked

var _drag: bool = false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_NONE

func _set_locked(v: bool) -> void:
	locked = v
	mouse_default_cursor_shape = Control.CURSOR_ARROW if v else Control.CURSOR_POINTING_HAND
	queue_redraw()

func setup(minv: float, maxv: float, stp: float, val: float) -> void:
	min_value = minv
	max_value = maxv
	step = stp
	value = val
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if locked:
		_drag = false
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_drag = event.pressed
		if event.pressed:
			_set_from_x(event.position.x)
		accept_event()
	elif event is InputEventMouseMotion and _drag:
		_set_from_x(event.position.x)
		accept_event()

func _set_from_x(x: float) -> void:
	var u: float = clampf((x - 4.0) / maxf(size.x - 8.0, 1.0), 0.0, 1.0)
	var v: float = snappedf(min_value + u * (max_value - min_value), step)
	v = clampf(v, min_value, max_value)
	if not is_equal_approx(v, value):
		value = v
		value_changed.emit(value)
		queue_redraw()

func _draw() -> void:
	var ty: float = floorf(size.y / 2.0) - 2.0
	draw_rect(Rect2(0, ty - 1, size.x, 6), Color("0b0b1a"))
	draw_rect(Rect2(1, ty, size.x - 2, 4), Color("2a2a55"))
	var u: float = 0.0
	if max_value > min_value:
		u = (value - min_value) / (max_value - min_value)
	var kx: float = floorf(4.0 + u * (size.x - 8.0))
	draw_rect(Rect2(1, ty, maxf(kx - 1.0, 0.0), 4), accent.darkened(0.55) if locked else accent)
	var kr := Rect2(kx - 3, 0, 7, size.y)
	draw_rect(kr, Color("0b0b1a"))
	draw_rect(kr.grow(-1), Color("6a6a88") if locked else Color("f1f1ff"))
	draw_rect(Rect2(kx - 2, 1, 5, 2), Color("ffffff"))
	draw_rect(Rect2(kx - 2, size.y - 3, 5, 2), Color("9a9ab8"))
