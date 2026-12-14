extends Area2D

@export var valor: int = 1

var sprite: AnimatedSprite2D
var altura_base: float = 0.0
var tiempo: float = 0.0

func _ready() -> void:
	altura_base = position.y
	body_entered.connect(_al_recoger)
	_construir_pixel_art_animado()

func _process(delta: float) -> void:
	tiempo += delta * 4.0
	position.y = altura_base + sin(tiempo) * 2.5

func _al_recoger(body: Node2D) -> void:
	if body.is_in_group("jugador"):
		if has_node("/root/GameManager"):
			var gm = get_node("/root/GameManager")
			if "monedas" in gm:
				gm.monedas += valor
		queue_free()

func _construir_pixel_art_animado() -> void:
	sprite = AnimatedSprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var frames := SpriteFrames.new()
	frames.set_animation_speed("default", 9.0)
	frames.set_animation_loop("default", true)

	# 6 anchos distintos para simular el giro 3D en pixel art 16x16
	var anchos: Array[int] = [10, 8, 4, 2, 4, 8]
	var borde := Color("#5c3a00")
	var oro_claro := Color("#ffe66d")
	var oro_medio := Color("#ffbe0b")
	var oro_sombra := Color("#fb8500")

	for w in anchos:
		var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		var x0: int = 8 - (w / 2)
		var x1: int = x0 + w - 1

		for y in range(2, 14):
			for x in range(x0, x1 + 1):
				# Redondear esquinas de la moneda
				if (y == 2 or y == 13) and (x == x0 or x == x1) and w > 4:
					continue
				if x == x0 or x == x1 or y == 2 or y == 13:
					img.set_pixel(x, y, borde)
				elif x == x0 + 1 and y < 11:
					img.set_pixel(x, y, oro_claro)
				elif x == x1 - 1 or y == 12:
					img.set_pixel(x, y, oro_sombra)
				else:
					img.set_pixel(x, y, oro_medio)
					# Ranura vertical brillante en el centro
					if w >= 6 and x == 8 and y >= 5 and y <= 10:
						img.set_pixel(x, y, oro_claro)

		frames.add_frame("default", ImageTexture.create_from_image(img))

	sprite.sprite_frames = frames
	add_child(sprite)
	sprite.play("default")
