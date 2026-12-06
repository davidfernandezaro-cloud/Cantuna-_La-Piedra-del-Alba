extends ColorRect

func _ready() -> void:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var tonos := [
		Color("#686259"),
		Color("#5e5850"),
		Color("#726b61"),
		Color("#555049")
	]
	var mortero := Color("#36322d")
	var brillo := Color("#857d72")
	var sombra := Color("#46413b")

	img.fill(mortero)

	# 4 filas de adoquines intercalados de 16x16
	for fila in range(4):
		var y0 := fila * 16
		var offset_x := 8 if fila % 2 == 1 else 0
		for col in range(5):
			var x0 := (col * 16 + offset_x) - 8
			var color_piedra: Color = tonos[(fila * 3 + col * 7) % tonos.size()]
			for py in range(1, 15):
				for px in range(1, 15):
					var gx := posmod(x0 + px, 64)
					var gy := y0 + py
					var c := color_piedra
					if py == 1 or px == 1:
						c = brillo
					elif py == 14 or px == 14:
						c = sombra
					img.set_pixel(gx, gy, c)

	var tex := ImageTexture.create_from_image(img)
	var patio := TextureRect.new()
	patio.texture = tex
	patio.stretch_mode = TextureRect.STRETCH_TILE
	patio.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	patio.size = size
	add_child(patio)
