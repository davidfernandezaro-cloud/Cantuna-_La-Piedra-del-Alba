extends TextureRect

var tex_lleno_normal: ImageTexture
var tex_lleno_latido: ImageTexture
var tex_vacio: ImageTexture
var lleno: bool = true
var tiempo: float = 0.0

const PATRON: Array[String] = [
	"................",
	"................",
	"..RRR.....RRR...",
	".RWWWR...RRRRR..",
	"RWWRRRRRRRRRRRR.",
	"RWRRRRRRRRRRRRR.",
	"RRRRRRRRRRRRRRD.",
	"RRRRRRRRRRRRRRD.",
	".RRRRRRRRRRRRD..",
	"..RRRRRRRRRRD...",
	"...RRRRRRRRD....",
	"....RRRRRRD.....",
	".....RRRRD......",
	"......RRD.......",
	".......D........",
	"................"
]

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	custom_minimum_size = Vector2(16, 16)
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_lleno_normal = _generar_textura(false, false)
	tex_lleno_latido = _generar_textura(true, false)
	tex_vacio = _generar_textura(false, true)
	texture = tex_lleno_normal

func _process(delta: float) -> void:
	if not lleno:
		texture = tex_vacio
		return
	tiempo += delta * 3.5
	# Late brevemente cada cierto ciclo
	if sin(tiempo) > 0.75:
		texture = tex_lleno_latido
	else:
		texture = tex_lleno_normal

func establecer_estado(esta_lleno: bool) -> void:
	lleno = esta_lleno
	texture = tex_lleno_normal if lleno else tex_vacio

func _generar_textura(latido: bool, vacio: bool) -> ImageTexture:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	var col_borde := Color("#2b0909") if not vacio else Color("#1f1f24")
	var col_rojo := Color("#ff2a55") if not vacio else Color("#3a3a44")
	var col_sombra := Color("#b5173c") if not vacio else Color("#282830")
	var col_brillo := Color("#ffffff") if not vacio else Color("#555562")

	for y in range(16):
		for x in range(16):
			var ch: String = PATRON[y][x]
			if ch == ".":
				continue
			var c: Color = col_rojo
			if ch == "W":
				c = col_brillo
			elif ch == "D":
				c = col_sombra
			img.set_pixel(x, y, c)

	# Dibujar contorno negro de 1 píxel alrededor del corazón
	var copia := img.duplicate()
	for y in range(1, 15):
		for x in range(1, 15):
			if copia.get_pixel(x, y).a == 0.0:
				if (copia.get_pixel(x - 1, y).a > 0.0 or copia.get_pixel(x + 1, y).a > 0.0
				or copia.get_pixel(x, y - 1).a > 0.0 or copia.get_pixel(x, y + 1).a > 0.0):
					img.set_pixel(x, y, col_borde)

	if latido:
		# Escala sutil de latido (17x17 recortado al centro 16x16)
		img.resize(17, 17, Image.INTERPOLATE_NEAREST)
		img = img.get_region(Rect2i(0, 0, 16, 16))

	return ImageTexture.create_from_image(img)
