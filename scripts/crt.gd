extends CanvasLayer
# Autoload: desenha linhas de varredura (scanlines) e uma leve vinheta sobre tudo.

func _ready() -> void:
	layer = 100
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size = Vector2(384, 216)
	c.draw.connect(_on_draw.bind(c))
	add_child(c)

func _on_draw(c: Control) -> void:
	for y in range(0, 216, 2):
		c.draw_rect(Rect2(0, y, 384, 1), Color(0, 0, 0, 0.13))
	c.draw_rect(Rect2(0, 0, 384, 2), Color(0, 0, 0, 0.35))
	c.draw_rect(Rect2(0, 214, 384, 2), Color(0, 0, 0, 0.35))
	c.draw_rect(Rect2(0, 0, 2, 216), Color(0, 0, 0, 0.35))
	c.draw_rect(Rect2(382, 0, 2, 216), Color(0, 0, 0, 0.35))
