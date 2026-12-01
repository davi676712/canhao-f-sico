extends Control
# Janela sobreposta estilo arcade (mensagem + botão). Sinal: confirmed.

signal confirmed

const PixelFont = preload("res://scripts/pixel_font.gd")
const ArcadeButton = preload("res://scripts/arcade_button.gd")

var title: String = ""
var body: String = ""
var title_color: Color = Color("ffd54f")
var box: Rect2 = Rect2(52, 40, 280, 136)
var btn

func _init() -> void:
	size = Vector2(384, 216)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

func _ready() -> void:
	btn = ArcadeButton.new()
	btn.setup("OK", Vector2(box.get_center().x - 55.0, box.end.y - 28.0), Vector2(110, 20), Color("2e9e48"))
	btn.pressed.connect(_on_btn)
	add_child(btn)

func show_msg(t: String, b: String, button_text: String, tcolor: Color = Color("ffd54f"),
		new_box: Rect2 = Rect2(52, 40, 280, 136)) -> void:
	title = t
	body = b
	title_color = tcolor
	box = new_box
	btn.label = button_text
	btn.position = Vector2(box.get_center().x - 55.0, box.end.y - 28.0)
	visible = true
	queue_redraw()

func confirm() -> void:
	if visible:
		Sfx.play("blip")
		confirmed.emit()

func _on_btn() -> void:
	confirmed.emit()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.72))
	draw_rect(box.grow(2), Color("000000"))
	draw_rect(box, Color("14143a"))
	draw_rect(Rect2(box.position.x, box.position.y, box.size.x, 2), title_color)
	draw_rect(Rect2(box.position.x, box.end.y - 2, box.size.x, 2), title_color)
	draw_rect(Rect2(box.position.x, box.position.y, 2, box.size.y), title_color)
	draw_rect(Rect2(box.end.x - 2, box.position.y, 2, box.size.y), title_color)
	PixelFont.text(self, title, Vector2(box.get_center().x, box.position.y + 12.0), 2, title_color, 1)
	PixelFont.text(self, body, Vector2(box.get_center().x, box.position.y + 38.0), 1, Color.WHITE, 1)
