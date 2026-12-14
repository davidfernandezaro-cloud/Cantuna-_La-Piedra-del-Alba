extends Node2D

@onready var panel: Panel = $InterfazDialogo/Panel
@onready var texto: Label = $InterfazDialogo/Panel/TextoDialogo
@onready var btn1: Button = $InterfazDialogo/Panel/BotonOpcion1
@onready var btn2: Button = $InterfazDialogo/Panel/BotonOpcion2
@onready var diablo_npc: Area2D = $NpcDiablo
@onready var suelo: ColorRect = $SueloAtrio
@onready var cielo_fondo: Node = get_node_or_null("CieloFondo")
@onready var jugador: CharacterBody2D = $Jugador
@onready var tilemap: TileMapLayer = $TileMapLayer
@onready var cofre_cantuna: Sprite2D = get_node_or_null("CofreCantuna")

const TEXTURA_DIABLO: Texture2D = preload("res://assets/devil_.png")
const TEXTURA_HUMANO: Texture2D = preload("res://assets/mPlayer_ [human].png")

const PATRON_CORAZON: Array[String] = [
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

enum Acto {
	INTRO_CINEMATICA,
	ACTO1_PLANOS,
	ACTO2_PACTO,
	ACTO2_OBREROS,
	ACTO2_OLEADAS,
	ACTO3_RELIQUIAS,
	ACTO4_ASCENSO,
	ACTO5_ALBA_SIGILO,
	ACTO5_ALBA_JEFE,
	ACTO6_PORTAL_CANTERA,
	FIN
}

var acto: Acto = Acto.INTRO_CINEMATICA
var ruta_elegida: String = ""

var textura_flecha: Texture2D
var fraile_npc: Area2D
var aviso_fraile: Label
var fachada_san_francisco: Node2D
var muro_ladrillos: Node2D
var flecha_guia: Node2D
var portal_cantera: Area2D

var contenedor_corazones: HBoxContainer
var tex_corazon_lleno: ImageTexture
var tex_corazon_latido: ImageTexture
var tex_corazon_vacio: ImageTexture
var frames_moneda: SpriteFrames
var icono_moneda_hud: AnimatedSprite2D
var monedas_label: Label
var acto_label: Label
var objetivo_label: Label
var barra_jefe: ProgressBar

var musica_activa: bool = true
var timer_musica: float = 0.0
var paso_musica: int = 0
const NOTAS_NOCHE: Array[float] = [293.66, 349.23, 392.00, 440.00, 523.25, 440.00, 392.00, 349.23, 293.66, 261.63, 293.66, 349.23, 392.00, 349.23, 293.66, 0.0]
const NOTAS_DIABLO: Array[float] = [146.83, 146.83, 220.00, 155.56, 146.83, 146.83, 233.08, 220.00, 146.83, 174.61, 220.00, 233.08, 220.00, 174.61, 155.56, 146.83]

var panel_creditos: Panel
var mostrando_creditos: bool = false

var paso_intro: int = 0
var timer_intro: float = 0.0
var pos_fraile_original: Vector2 = Vector2.ZERO
var pos_diablo_original: Vector2 = Vector2.ZERO

var planos_recogidos: int = 0
const TOTAL_PLANOS: int = 3

var piedras_escondidas: int = 0
const META_PIEDRAS: int = 6
var cargando_piedra: bool = false
var piedra_suelo: Area2D
var escondite_poncho: Area2D
var ladrillos_puestos: int = 0
var timer_obrero: float = 0.0

var bajas_oleada: int = 0
const META_BAJAS: int = 16
var subjefe_salio: bool = false
var timer_spawn: float = 2.4

var tiene_agua_bendita: bool = false
var piedra_grabada_lista: bool = false

var tiempo_alba: float = 50.0
var en_tienda: bool = false

func _ready() -> void:
	GameManager.vida = GameManager.vida_max
	GameManager.monedas = 0
	GameManager.dano_espada = 1
	GameManager.alcance_espada = 28.0
	GameManager.nivel_espada = 1
	GameManager.tiene_cincel = false

	var reproductor_propio: AudioStreamPlayer = AudioStreamPlayer.new()
	reproductor_propio.name = "MusicaPropia"
	reproductor_propio.stream = load("res://assets/musica_atrio.wav")
	reproductor_propio.volume_db = 2.0
	add_child(reproductor_propio)
	reproductor_propio.play()
	
	textura_flecha = load("res://assets/flecha.png") if ResourceLoader.exists("res://assets/flecha.png") else _crear_textura_flecha_pixel()
	if tilemap:
		tilemap.visible = true
	if suelo:
		suelo.visible = true

	_limpiar_fondo_blanco_cofre()

	panel.visible = false
	_estilizar_dialogo()
	diablo_npc.body_entered.connect(_al_tocar_diablo)
	btn1.pressed.connect(_al_pulsar_btn1)
	btn2.pressed.connect(_al_pulsar_btn2)

	_construir_fachada_san_francisco()
	_crear_hud()
	_crear_panel_creditos()
	_crear_flecha_guia()
	_crear_personajes_atrio()
	_crear_colisiones_desde_tilemap()
	_preparar_acto1()
	_actualizar_cielo_por_acto()
	_iniciar_cinematica_intro()

func _limpiar_fondo_blanco_cofre() -> void:
	if not cofre_cantuna or not cofre_cantuna.texture:
		return
	var img: Image = cofre_cantuna.texture.get_image()
	if not img:
		return
	img.convert(Image.FORMAT_RGBA8)
	var ancho: int = img.get_width()
	var alto: int = img.get_height()
	for y in range(alto):
		for x in range(ancho):
			var c: Color = img.get_pixel(x, y)
			var dif_color: float = max(abs(c.r - c.g), max(abs(c.g - c.b), abs(c.r - c.b)))
			if c.r > 0.72 and c.g > 0.72 and c.b > 0.72 and dif_color < 0.06:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	cofre_cantuna.texture = ImageTexture.create_from_image(img)
	cofre_cantuna.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cofre_cantuna.visible = false

# --- PIXEL ART PROCEDURAL: CORAZONES, MONEDAS, PERGAMINO Y AGUA BENDITA ---
func _generar_textura_corazon(lleno: bool, latido: bool = false) -> ImageTexture:
	var img: Image = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	var col_borde: Color = Color("#2b0909") if lleno else Color("#1f1f24")
	var col_rojo: Color = Color("#ff2a55") if lleno else Color("#3a3a44")
	var col_sombra: Color = Color("#b5173c") if lleno else Color("#282830")
	var col_brillo: Color = Color("#ffffff") if lleno else Color("#555562")

	for y in range(16):
		for x in range(16):
			var ch: String = PATRON_CORAZON[y][x]
			if ch == ".":
				continue
			var c: Color = col_rojo
			if ch == "W":
				c = col_brillo
			elif ch == "D":
				c = col_sombra
			img.set_pixel(x, y, c)

	var copia: Image = img.duplicate()
	for y in range(1, 15):
		for x in range(1, 15):
			if copia.get_pixel(x, y).a == 0.0:
				if (copia.get_pixel(x - 1, y).a > 0.0 or copia.get_pixel(x + 1, y).a > 0.0
				or copia.get_pixel(x, y - 1).a > 0.0 or copia.get_pixel(x, y + 1).a > 0.0):
					img.set_pixel(x, y, col_borde)

	if latido:
		img.resize(18, 18, Image.INTERPOLATE_NEAREST)
		img = img.get_region(Rect2i(1, 1, 16, 16))

	return ImageTexture.create_from_image(img)

func _generar_frames_moneda() -> SpriteFrames:
	var frames: SpriteFrames = SpriteFrames.new()
	frames.set_animation_speed("default", 9.0)
	frames.set_animation_loop("default", true)

	var anchos: Array[int] = [12, 10, 6, 2, 6, 10]
	var borde: Color = Color("#5c3a00")
	var oro_claro: Color = Color("#ffe66d")
	var oro_medio: Color = Color("#ffbe0b")
	var oro_sombra: Color = Color("#fb8500")

	for w in anchos:
		var img: Image = Image.create(16, 16, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		var x0: int = 8 - int(w / 2)
		var x1: int = x0 + w - 1

		for y in range(2, 14):
			for x in range(x0, x1 + 1):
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
					if w >= 6 and x == 8 and y >= 5 and y <= 10:
						img.set_pixel(x, y, oro_claro)

		frames.add_frame("default", ImageTexture.create_from_image(img))

	return frames

func _crear_textura_pergamino_pixel() -> ImageTexture:
	var patron: Array[String] = [
		"................",
		"...BBBBBBBBBB...",
		"..BLLLLLLLLLLB..",
		"..BSSSSSSSSSSB..",
		"...BPPPPPPPPB...",
		"...BPTTTTTTPB...",
		"...BPPPPPPPPB...",
		"...BPTTTTTTPB...",
		"...BPPPPPPPPB...",
		"...BPTTTTPPPB...",
		"...BPPPPPPPPB...",
		"..BLLLLLLLLLLB..",
		"..BSSSSSSSSSSB..",
		"...BBBBBBBBBB...",
		"................",
		"................"
	]
	var img: Image = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(16):
		for x in range(16):
			var ch: String = patron[y][x]
			if ch == ".":
				continue
			var c: Color = Color("#e9d8a6")
			if ch == "B":
				c = Color("#3d2516")
			elif ch == "L":
				c = Color("#fff3b0")
			elif ch == "S":
				c = Color("#ca9e67")
			elif ch == "T":
				c = Color("#7f5539")
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)

func _crear_textura_agua_bendita() -> ImageTexture:
	var patron: Array[String] = [
		"......BBBB......",
		".....BCCCCB.....",
		".....BCCCCB.....",
		"......BBBB......",
		".....BGGGGGB....",
		"....BGWWWWGGB...",
		"...BGWAAAAAGGB..",
		"...BGWAAAAAAGB..",
		"...BGAAAAAAAGB..",
		"...BGAAAAAAAGB..",
		"...BGAAAAAAAGB..",
		"....BGAAAAAGB...",
		".....BBBBBBB....",
		"................",
		"................",
		"................"
	]
	var img: Image = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(16):
		for x in range(16):
			var ch: String = patron[y][x]
			if ch == ".":
				continue
			var c: Color = Color("#4cc9f0")
			if ch == "B":
				c = Color("#1d3557")
			elif ch == "C":
				c = Color("#bc6c25")
			elif ch == "G":
				c = Color("#a8dadc")
			elif ch == "W":
				c = Color("#ffffff")
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)

# --- MUSICA PROCEDURAL TEMATICA ---

func _actualizar_musica(_delta: float) -> void:
	var m_jefe: AudioStreamPlayer = get_node_or_null("MusicaJefeAtrio")
	var m_normal: AudioStreamPlayer = get_node_or_null("MusicaPropia")
	if m_jefe:
		if m_normal and m_normal.playing:
			m_normal.stop()
		if musica_activa and not m_jefe.playing:
			m_jefe.play()
		elif not musica_activa and m_jefe.playing:
			m_jefe.stop()
	elif m_normal:
		if musica_activa and not m_normal.playing:
			m_normal.play()
		elif not musica_activa and m_normal.playing:
			m_normal.stop()

# --- PANEL DE CREDITOS FINALES ---
func _crear_panel_creditos() -> void:
	var capa_cred: CanvasLayer = CanvasLayer.new()
	capa_cred.layer = 10
	add_child(capa_cred)

	panel_creditos = Panel.new()
	panel_creditos.position = Vector2(95, 36)
	panel_creditos.size = Vector2(450, 290)
	panel_creditos.visible = false

	var estilo: StyleBoxFlat = StyleBoxFlat.new()
	estilo.bg_color = Color(0.05, 0.05, 0.09, 0.97)
	estilo.border_color = Color("#ffd166")
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(6)
	panel_creditos.add_theme_stylebox_override("panel", estilo)

	var titulo_cred: Label = Label.new()
	titulo_cred.text = "CRÉDITOS · CANTUÑA: LA PIEDRA DEL ALBA"
	titulo_cred.position = Vector2(16, 14)
	titulo_cred.size = Vector2(418, 22)
	titulo_cred.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo_cred.add_theme_font_size_override("font_size", 13)
	titulo_cred.add_theme_color_override("font_color", Color("#ffd166"))
	panel_creditos.add_child(titulo_cred)

	var cuerpo_cred: Label = Label.new()
	cuerpo_cred.position = Vector2(20, 44)
	cuerpo_cred.size = Vector2(410, 200)
	cuerpo_cred.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cuerpo_cred.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cuerpo_cred.add_theme_font_size_override("font_size", 10)
	cuerpo_cred.add_theme_color_override("font_color", Color("#f1faee"))
	cuerpo_cred.text = (
		"Adaptación libre de la Leyenda Tradicional Quiteña de Cantuña\n"
		+ "(Atrio de la Iglesia de San Francisco · Quito, Ecuador)\n\n"
		+ "Desarrollado para el PyWeekend · ESPOL\n"
		+ "(Escuela Superior Politécnica del Litoral)\n\n"
		+ "Diseño, Programación, Música Procedural y Arte Original:\n"
		+ "Equipo de Desarrollo · Facultad de Ingeniería en Electricidad y Computación\n\n"
		+ "Sprites Base con Licencia Creative Commons:\n"
		+ "Personajes y Tilesets Pixel Art · OpenGameArt / itch.io (CC0 / CC-BY)\n"
		+ "Motor Gráfico: Godot Engine 4"
	)
	panel_creditos.add_child(cuerpo_cred)

	var btn_cerrar_cred: Button = Button.new()
	btn_cerrar_cred.text = "Cerrar Créditos"
	btn_cerrar_cred.position = Vector2(150, 250)
	btn_cerrar_cred.size = Vector2(150, 26)
	btn_cerrar_cred.add_theme_font_size_override("font_size", 10)
	btn_cerrar_cred.pressed.connect(func() -> void:
		panel_creditos.visible = false
		mostrando_creditos = false
	)
	panel_creditos.add_child(btn_cerrar_cred)

	capa_cred.add_child(panel_creditos)

# --- CINEMATICA INICIAL ANIMADA ---
func _iniciar_cinematica_intro() -> void:
	acto = Acto.INTRO_CINEMATICA
	jugador.set_physics_process(false)
	jugador.set_process_unhandled_input(false)
	pos_fraile_original = fraile_npc.position
	pos_diablo_original = diablo_npc.position

	fraile_npc.position = Vector2(jugador.position.x - 36.0, 212.0)
	diablo_npc.visible = false
	diablo_npc.monitoring = false
	paso_intro = 0
	_ejecutar_paso_intro()

func _ejecutar_paso_intro() -> void:
	panel.visible = true
	btn1.visible = true
	btn2.visible = false
	btn1.text = "Seguir (Espacio)"

	match paso_intro:
		0:
			timer_intro = 5.0
			texto.text = "Fray Jodoco: '¡Cantuña, si no acabas el atrio antes del alba, vas directo a la cárcel!'"
			var tw: Tween = create_tween()
			tw.tween_property(fraile_npc, "position:y", 206.0, 0.14)
			tw.tween_property(fraile_npc, "position:y", 212.0, 0.14)
		1:
			timer_intro = 4.8
			texto.text = "Cantuña: '¡Imposible! Falta demasiada piedra... a este paso no llego ni de chiste.'"
			var tw_f: Tween = create_tween()
			tw_f.tween_property(fraile_npc, "position", pos_fraile_original, 0.8)
			var tw_j: Tween = create_tween()
			tw_j.tween_property(jugador, "position:x", jugador.position.x + 14.0, 0.5)
		2:
			timer_intro = 5.5
			diablo_npc.position = Vector2(jugador.position.x + 48.0, jugador.position.y - 4.0)
			diablo_npc.visible = true
			diablo_npc.modulate = Color(3.0, 0.4, 0.4, 0.0)
			var tw_d: Tween = create_tween()
			tw_d.tween_property(diablo_npc, "modulate", Color.WHITE, 0.45)
			reproducir_tono(165.0, 0.25, 0.28)
			texto.text = "Diablo: 'Yo te levanto esas piedras antes de que cante el gallo... pero me das tu alma.'"
		3:
			timer_intro = 4.8
			var tw_out: Tween = create_tween()
			tw_out.tween_property(diablo_npc, "modulate:a", 0.0, 0.35)
			tw_out.finished.connect(func() -> void:
				diablo_npc.visible = false
				diablo_npc.modulate = Color.WHITE
				diablo_npc.position = pos_diablo_original
			)
			texto.text = "Cantuña: '¡Ese diablo no sabe con quién se mete! Voy a esconder una piedra para ganarle.'"
			btn1.text = "¡Empezar!"
		_:
			_terminar_cinematica_intro()

func _terminar_cinematica_intro() -> void:
	panel.visible = false
	diablo_npc.visible = false
	diablo_npc.position = pos_diablo_original
	fraile_npc.position = pos_fraile_original
	jugador.set_physics_process(true)
	jugador.set_process_unhandled_input(true)
	acto = Acto.ACTO1_PLANOS
	reproducir_tono(440.0, 0.14, 0.22)
	actualizar_hud()
	_actualizar_cielo_por_acto()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_M:
			musica_activa = not musica_activa
			return

	if acto == Acto.INTRO_CINEMATICA:
		var avanza: bool = false
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_J, KEY_Z]:
				avanza = true
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			avanza = true
		if avanza:
			paso_intro += 1
			_ejecutar_paso_intro()
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_E, KEY_F] and not panel.visible:
			if is_instance_valid(portal_cantera) and jugador.global_position.distance_to(portal_cantera.global_position) < 38.0:
				get_tree().change_scene_to_file("res://scenes/cantera_pichincha.tscn")
				return
			if is_instance_valid(fraile_npc) and jugador.global_position.distance_to(fraile_npc.global_position) < 26.0:
				if acto == Acto.ACTO3_RELIQUIAS and tiene_agua_bendita and not piedra_grabada_lista:
					_completar_grabado_piedra()
				else:
					_abrir_tienda_fraile()

# --- ARTE Y AUDIO PROCEDURAL PROPIO ---
func _crear_textura_flecha_pixel() -> ImageTexture:
	var img: Image = Image.create(18, 7, false, Image.FORMAT_RGBA8)
	for x in range(0, 4):
		img.set_pixel(x, 1, Color("#e63946"))
		img.set_pixel(x, 2, Color("#f1faee"))
		img.set_pixel(x, 4, Color("#f1faee"))
		img.set_pixel(x, 5, Color("#e63946"))
	for x in range(2, 14):
		img.set_pixel(x, 3, Color("#8d5524"))
	for y in range(1, 6):
		img.set_pixel(14, y, Color("#cbd5e1"))
	for y in range(2, 5):
		img.set_pixel(15, y, Color("#cbd5e1"))
	img.set_pixel(16, 3, Color.WHITE)
	img.set_pixel(17, 3, Color.WHITE)
	return ImageTexture.create_from_image(img)

func reproducir_tono(frecuencia: float, duracion: float, volumen: float = 0.25) -> void:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	var gen: AudioStreamGenerator = AudioStreamGenerator.new()
	gen.mix_rate = 22050.0
	gen.buffer_length = duracion + 0.05
	player.stream = gen
	add_child(player)
	player.play()
	var playback: AudioStreamGeneratorPlayback = player.get_stream_playback()
	if playback:
		var frames: int = int(gen.mix_rate * duracion)
		for i in range(frames):
			var env: float = 1.0 - (float(i) / float(frames))
			var muestra: float = sin(TAU * frecuencia * float(i) / gen.mix_rate) * env * volumen
			playback.push_frame(Vector2(muestra, muestra))
	get_tree().create_timer(duracion + 0.1).timeout.connect(func() -> void:
		if is_instance_valid(player):
			player.queue_free()
	)

func _construir_fachada_san_francisco() -> void:
	fachada_san_francisco = Node2D.new()
	fachada_san_francisco.position = Vector2(930.0, 155.0)
	fachada_san_francisco.z_index = -1

	var cuerpo_central: ColorRect = ColorRect.new()
	cuerpo_central.size = Vector2(120, 75)
	cuerpo_central.position = Vector2(0, -75)
	cuerpo_central.color = Color("#4a3f35")
	fachada_san_francisco.add_child(cuerpo_central)

	for tx in [6.0, 92.0]:
		var torre: ColorRect = ColorRect.new()
		torre.size = Vector2(22, 115)
		torre.position = Vector2(tx, -115)
		torre.color = Color("#6b5b4b")
		fachada_san_francisco.add_child(torre)

		var cupula: Polygon2D = Polygon2D.new()
		cupula.polygon = PackedVector2Array([Vector2(tx, -115), Vector2(tx + 11, -132), Vector2(tx + 22, -115)])
		cupula.color = Color("#c89d66")
		fachada_san_francisco.add_child(cupula)

	var arco: ColorRect = ColorRect.new()
	arco.size = Vector2(26, 36)
	arco.position = Vector2(47, -36)
	arco.color = Color("#241e19")
	fachada_san_francisco.add_child(arco)

	var campana: ColorRect = ColorRect.new()
	campana.size = Vector2(10, 10)
	campana.position = Vector2(55, -92)
	campana.color = Color("#ffd166")
	fachada_san_francisco.add_child(campana)

	muro_ladrillos = Node2D.new()
	muro_ladrillos.position = Vector2(16, -6)
	fachada_san_francisco.add_child(muro_ladrillos)
	add_child(fachada_san_francisco)

func _actualizar_cielo_por_acto() -> void:
	if not cielo_fondo or not ("modulate" in cielo_fondo):
		return
	match acto:
		Acto.INTRO_CINEMATICA, Acto.ACTO1_PLANOS:
			cielo_fondo.modulate = Color(0.55, 0.60, 0.85)
		Acto.ACTO2_PACTO, Acto.ACTO2_OBREROS, Acto.ACTO2_OLEADAS:
			cielo_fondo.modulate = Color(0.42, 0.45, 0.72)
		Acto.ACTO3_RELIQUIAS:
			cielo_fondo.modulate = Color(0.68, 0.55, 0.82)
		Acto.ACTO4_ASCENSO:
			cielo_fondo.modulate = Color(0.95, 0.68, 0.58)
		Acto.ACTO5_ALBA_SIGILO, Acto.ACTO5_ALBA_JEFE:
			cielo_fondo.modulate = Color(1.05, 0.75, 0.55)
		Acto.ACTO6_PORTAL_CANTERA:
			cielo_fondo.modulate = Color(0.58, 0.25, 0.52)
		Acto.FIN:
			cielo_fondo.modulate = Color(1.15, 0.92, 0.68)

# --- COLISIONES Y ESCENARIO ---
func _crear_colisiones_desde_tilemap() -> void:
	if not tilemap:
		return
	var cuerpo: StaticBody2D = StaticBody2D.new()
	cuerpo.collision_layer = 1
	cuerpo.collision_mask = 1
	add_child(cuerpo)

	var tam: Vector2 = Vector2(tilemap.tile_set.tile_size) if tilemap.tile_set else Vector2(16, 16)
	for celda in tilemap.get_used_cells():
		var pos_global: Vector2 = tilemap.to_global(tilemap.map_to_local(celda))
		if pos_global.y < 145.0 and pos_global.x > 920.0:
			continue
		var col: CollisionShape2D = CollisionShape2D.new()
		var rect: RectangleShape2D = RectangleShape2D.new()
		rect.size = tam * tilemap.scale
		col.shape = rect
		col.global_position = pos_global
		cuerpo.add_child(col)

	jugador.global_position.y -= 10.0

func _crear_personajes_atrio() -> void:
	var suelo_y: float = 212.0
	fraile_npc = Area2D.new()
	fraile_npc.position = Vector2(jugador.position.x - 85, suelo_y)
	var spr_f: Sprite2D = Sprite2D.new()
	spr_f.texture = TEXTURA_HUMANO
	spr_f.region_enabled = true
	spr_f.region_rect = Rect2(0, 0, 32, 32)
	spr_f.modulate = Color(0.84, 0.74, 0.58)
	spr_f.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fraile_npc.add_child(spr_f)

	aviso_fraile = Label.new()
	aviso_fraile.text = "[E] Fray Jodoco"
	aviso_fraile.position = Vector2(-34, -26)
	aviso_fraile.add_theme_font_size_override("font_size", 8)
	aviso_fraile.add_theme_color_override("font_color", Color("#ffd166"))
	aviso_fraile.add_theme_color_override("font_outline_color", Color.BLACK)
	aviso_fraile.add_theme_constant_override("outline_size", 2)
	aviso_fraile.visible = false
	fraile_npc.add_child(aviso_fraile)

	add_child(fraile_npc)

func _preparar_acto1() -> void:
	diablo_npc.visible = false
	diablo_npc.monitoring = false

	var bx: float = jugador.global_position.x
	var by: float = jugador.global_position.y
	var pos_planos: Array[Vector2] = [
		Vector2(bx - 105, by - 22),
		Vector2(bx + 165, by - 16),
		Vector2(bx + 310, by - 28)
	]
	var tex_pergamino: ImageTexture = _crear_textura_pergamino_pixel()
	for p in pos_planos:
		var plano: Area2D = Area2D.new()
		plano.add_to_group("planos")
		plano.global_position = p
		plano.z_index = 12
		var spr: Sprite2D = Sprite2D.new()
		spr.texture = tex_pergamino
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.scale = Vector2(1.3, 1.3)
		plano.add_child(spr)
		var tw: Tween = create_tween().set_loops()
		tw.tween_property(spr, "position:y", -3.0, 0.55)
		tw.tween_property(spr, "position:y", 3.0, 0.55)
		add_child(plano)

	var pos_cajas: Array[Vector2] = [
		Vector2(bx + 70, 205), Vector2(bx + 255, 205),
		Vector2(bx + 430, 175), Vector2(bx + 555, 145),
		Vector2(bx + 680, 145)
	]
	for c in pos_cajas:
		_crear_caja(c)

func _crear_caja(pos: Vector2) -> void:
	var caja: StaticBody2D = StaticBody2D.new()
	caja.add_to_group("cajas")
	caja.position = pos
	var box: ColorRect = ColorRect.new()
	box.size = Vector2(14, 14)
	box.position = Vector2(-7, -7)
	box.color = Color("#9c6635")
	caja.add_child(box)

	var col: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(14, 14)
	col.shape = rect
	caja.add_child(col)
	add_child(caja)

func romper_caja(caja: Node2D) -> void:
	if not is_instance_valid(caja):
		return
	var pos: Vector2 = caja.global_position
	caja.queue_free()
	reproducir_tono(190.0, 0.08, 0.2)
	_soltar_botin(pos)

func _soltar_botin(pos: Vector2) -> void:
	var item: Area2D = Area2D.new()
	item.position = pos
	item.z_index = 10
	var es_corazon: bool = (jugador.vida < jugador.vida_max) and (randf() < 0.65)

	if es_corazon:
		var spr_c: Sprite2D = Sprite2D.new()
		spr_c.texture = tex_corazon_lleno
		spr_c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr_c.scale = Vector2(0.85, 0.85)
		item.add_child(spr_c)
		var tw: Tween = create_tween().set_loops()
		tw.tween_property(spr_c, "scale", Vector2(1.05, 1.05), 0.28)
		tw.tween_property(spr_c, "scale", Vector2(0.85, 0.85), 0.28)
	else:
		var spr_m: AnimatedSprite2D = AnimatedSprite2D.new()
		spr_m.sprite_frames = frames_moneda
		spr_m.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr_m.scale = Vector2(1.15, 1.15)
		item.add_child(spr_m)
		spr_m.play("default")

	var col: CollisionShape2D = CollisionShape2D.new()
	var circ: CircleShape2D = CircleShape2D.new()
	circ.radius = 14.0
	col.shape = circ
	item.add_child(col)
	add_child(item)

	item.body_entered.connect(func(b: Node2D) -> void:
		if b == jugador:
			if es_corazon:
				jugador.vida = min(jugador.vida_max, jugador.vida + 1)
				reproducir_tono(520.0, 0.10, 0.2)
			else:
				jugador.monedas += 1
				reproducir_tono(660.0, 0.08, 0.2)
			actualizar_hud()
			item.queue_free()
	)

# --- HUD ---
func _crear_hud() -> void:
	var capa: CanvasLayer = CanvasLayer.new()
	add_child(capa)

	tex_corazon_lleno = _generar_textura_corazon(true, false)
	tex_corazon_latido = _generar_textura_corazon(true, true)
	tex_corazon_vacio = _generar_textura_corazon(false, false)
	frames_moneda = _generar_frames_moneda()

	contenedor_corazones = HBoxContainer.new()
	contenedor_corazones.position = Vector2(14, 10)
	contenedor_corazones.add_theme_constant_override("separation", 3)
	capa.add_child(contenedor_corazones)

	for i in range(jugador.vida_max):
		var c_rect: TextureRect = TextureRect.new()
		c_rect.texture = tex_corazon_lleno
		c_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		c_rect.custom_minimum_size = Vector2(16, 16)
		c_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		contenedor_corazones.add_child(c_rect)

	icono_moneda_hud = AnimatedSprite2D.new()
	icono_moneda_hud.sprite_frames = frames_moneda
	icono_moneda_hud.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icono_moneda_hud.position = Vector2(125, 18)
	icono_moneda_hud.scale = Vector2(1.3, 1.3)
	capa.add_child(icono_moneda_hud)
	icono_moneda_hud.play("default")

	monedas_label = Label.new()
	monedas_label.position = Vector2(139, 10)
	monedas_label.add_theme_font_size_override("font_size", 13)
	monedas_label.add_theme_color_override("font_color", Color("#ffd166"))
	monedas_label.add_theme_color_override("font_outline_color", Color.BLACK)
	monedas_label.add_theme_constant_override("outline_size", 3)
	capa.add_child(monedas_label)

	acto_label = Label.new()
	acto_label.position = Vector2(16, 30)
	acto_label.add_theme_font_size_override("font_size", 10)
	acto_label.add_theme_color_override("font_color", Color("#a8dadc"))
	acto_label.add_theme_color_override("font_outline_color", Color.BLACK)
	acto_label.add_theme_constant_override("outline_size", 2)
	capa.add_child(acto_label)

	objetivo_label = Label.new()
	objetivo_label.position = Vector2(16, 44)
	objetivo_label.add_theme_font_size_override("font_size", 11)
	objetivo_label.add_theme_color_override("font_color", Color("#ffd166"))
	objetivo_label.add_theme_color_override("font_outline_color", Color.BLACK)
	objetivo_label.add_theme_constant_override("outline_size", 2)
	capa.add_child(objetivo_label)

	barra_jefe = ProgressBar.new()
	barra_jefe.position = Vector2(180, 14)
	barra_jefe.size = Vector2(280, 14)
	barra_jefe.max_value = 100
	barra_jefe.value = 100
	barra_jefe.visible = false
	capa.add_child(barra_jefe)

	actualizar_hud()

func actualizar_hud() -> void:
	if is_instance_valid(contenedor_corazones):
		for i in range(contenedor_corazones.get_child_count()):
			var c_rect: TextureRect = contenedor_corazones.get_child(i) as TextureRect
			if c_rect:
				c_rect.texture = tex_corazon_lleno if i < jugador.vida else tex_corazon_vacio

	var equipo: String = " | Cincel" if jugador.tiene_cincel else ""
	if is_instance_valid(monedas_label):
		monedas_label.text = "x%d%s" % [jugador.monedas, equipo]

	match acto:
		Acto.INTRO_CINEMATICA:
			acto_label.text = "QUITO · Noche en el Atrio de San Francisco"
			objetivo_label.text = ""
		Acto.ACTO1_PLANOS:
			acto_label.text = "ACTO I · El Plazo de San Francisco"
			objetivo_label.text = "Recoge los pergaminos del atrio: %d/%d" % [planos_recogidos, TOTAL_PLANOS]
		Acto.ACTO2_PACTO:
			acto_label.text = "ACTO II · El Pacto a Medianoche"
			objetivo_label.text = "Acércate al Diablo junto a los braseros del atrio ➜"
		Acto.ACTO2_OBREROS:
			acto_label.text = "ACTO II · La Obra Infernal"
			var est: String = "¡Guárdala en el cofre!" if cargando_piedra else "Intercepta a los diablillos obreros"
			objetivo_label.text = "Monedas ocultas: %d/%d · %s" % [piedras_escondidas, META_PIEDRAS, est]
		Acto.ACTO2_OLEADAS:
			acto_label.text = "ACTO II · Defensa del Atrio"
			objetivo_label.text = "Repele a los demonios: %d/%d" % [bajas_oleada, META_BAJAS]
		Acto.ACTO3_RELIQUIAS:
			acto_label.text = "ACTO III · La Inscripción Sagrada"
			if not tiene_agua_bendita:
				objetivo_label.text = "Usa el Cincel para romper el muro agrietado y toma el Agua Bendita"
			elif not piedra_grabada_lista:
				objetivo_label.text = "Acércate a Fray Jodoco y presiona [E] para grabar la piedra"
		Acto.ACTO4_ASCENSO:
			acto_label.text = "ACTO IV · Ascenso a la Fachada"
			objetivo_label.text = "Sube las escaleras hacia la Iglesia de San Francisco ➜"
		Acto.ACTO5_ALBA_SIGILO:
			acto_label.text = "ACTO V · El Engaño de Cantuña"
			objetivo_label.text = "¡Resiste el ataque hasta el alba! %ds" % int(ceil(tiempo_alba))
		Acto.ACTO5_ALBA_JEFE:
			acto_label.text = "ACTO V · Duelo antes del Alba"
			objetivo_label.text = "Derrota al Diablo Mayor en el atrio"
		Acto.ACTO6_PORTAL_CANTERA:
			acto_label.text = "ACTO VI · La Huida al Pichincha"
			objetivo_label.text = "¡El Diablo huyó con tu contrato! Entra al Portal Volcánico [E] ➜"
		Acto.FIN:
			acto_label.text = "FIN DE LA NOCHE"
			objetivo_label.text = ""

func _crear_flecha_guia() -> void:
	flecha_guia = Node2D.new()
	var cuerpo: ColorRect = ColorRect.new()
	cuerpo.size = Vector2(12, 5)
	cuerpo.position = Vector2(-8, -2.5)
	cuerpo.color = Color("#ffd166")
	flecha_guia.add_child(cuerpo)
	var punta: Polygon2D = Polygon2D.new()
	punta.polygon = PackedVector2Array([Vector2(4, -6), Vector2(13, 0), Vector2(4, 6)])
	punta.color = Color("#ff9f1c")
	flecha_guia.add_child(punta)
	add_child(flecha_guia)

func _actualizar_flecha_guia() -> void:
	if not is_instance_valid(flecha_guia):
		return
	var objetivo: Vector2 = Vector2.ZERO
	var visible_flecha: bool = true

	match acto:
		Acto.ACTO1_PLANOS:
			var planos: Array[Node] = get_tree().get_nodes_in_group("planos")
			objetivo = planos[0].global_position if planos.size() > 0 else diablo_npc.global_position
		Acto.ACTO2_PACTO:
			objetivo = diablo_npc.global_position
		Acto.ACTO2_OBREROS:
			if cargando_piedra and is_instance_valid(escondite_poncho):
				objetivo = escondite_poncho.global_position
			elif is_instance_valid(piedra_suelo):
				objetivo = piedra_suelo.global_position
			else:
				visible_flecha = false
		Acto.ACTO3_RELIQUIAS:
			var rels: Array[Node] = get_tree().get_nodes_in_group("reliquias")
			if not tiene_agua_bendita and rels.size() > 0:
				objetivo = rels[0].global_position
			else:
				objetivo = fraile_npc.global_position
		Acto.ACTO4_ASCENSO:
			objetivo = Vector2(945.0, 145.0)
		Acto.ACTO6_PORTAL_CANTERA:
			if is_instance_valid(portal_cantera):
				objetivo = portal_cantera.global_position
			else:
				visible_flecha = false
		_:
			visible_flecha = false

	flecha_guia.visible = visible_flecha
	if visible_flecha:
		var dir: Vector2 = (objetivo - jugador.global_position).normalized()
		var pulso: float = sin(Time.get_ticks_msec() * 0.008) * 3.0
		flecha_guia.global_position = jugador.global_position + Vector2(0, -18) + dir * (20.0 + pulso)
		flecha_guia.rotation = dir.angle()

func _estilizar_dialogo() -> void:
	var estilo: StyleBoxFlat = StyleBoxFlat.new()
	estilo.bg_color = Color(0.06, 0.06, 0.09, 0.95)
	estilo.border_color = Color("#c8a96e")
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(4)
	panel.add_theme_stylebox_override("panel", estilo)

	panel.position = Vector2(150, 264)
	panel.size = Vector2(340, 78)
	texto.position = Vector2(10, 6)
	texto.size = Vector2(320, 38)
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.add_theme_font_size_override("font_size", 10)
	texto.add_theme_color_override("font_color", Color.WHITE)

	btn1.position = Vector2(10, 46)
	btn1.size = Vector2(155, 22)
	btn1.add_theme_font_size_override("font_size", 9)

	btn2.position = Vector2(175, 46)
	btn2.size = Vector2(155, 22)
	btn2.add_theme_font_size_override("font_size", 9)

# --- BUCLE PRINCIPAL ---
func _process(delta: float) -> void:
	_actualizar_musica(delta)

	if is_instance_valid(contenedor_corazones):
		var latiendo: bool = sin(Time.get_ticks_msec() * 0.006) > 0.72
		for i in range(contenedor_corazones.get_child_count()):
			var c_rect: TextureRect = contenedor_corazones.get_child(i) as TextureRect
			if c_rect and i < jugador.vida:
				c_rect.texture = tex_corazon_latido if latiendo else tex_corazon_lleno

	if is_instance_valid(fraile_npc):
		fraile_npc.get_child(0).flip_h = jugador.global_position.x < fraile_npc.global_position.x

	if acto == Acto.INTRO_CINEMATICA:
		flecha_guia.visible = false
		timer_intro -= delta
		if timer_intro <= 0.0:
			paso_intro += 1
			_ejecutar_paso_intro()
		return

	_actualizar_flecha_guia()
	_mover_flechas(delta)

	if is_instance_valid(fraile_npc):
		var cerca_fraile: bool = jugador.global_position.distance_to(fraile_npc.global_position) < 26.0
		if aviso_fraile:
			if acto == Acto.ACTO3_RELIQUIAS and tiene_agua_bendita and not piedra_grabada_lista:
				aviso_fraile.text = "[E] Grabar piedra"
			else:
				aviso_fraile.text = "[E] Fray Jodoco"
			aviso_fraile.visible = cerca_fraile and not panel.visible
		if en_tienda and not cerca_fraile:
			_cerrar_tienda()

	match acto:
		Acto.ACTO1_PLANOS:
			for p in get_tree().get_nodes_in_group("planos"):
				if is_instance_valid(p) and jugador.global_position.distance_to(p.global_position) < 20.0:
					p.queue_free()
					planos_recogidos += 1
					jugador.monedas += 1
					reproducir_tono(580.0, 0.09, 0.2)
					actualizar_hud()
					if planos_recogidos >= TOTAL_PLANOS:
						acto = Acto.ACTO2_PACTO
						diablo_npc.position.y = 208.0
						diablo_npc.visible = true
						diablo_npc.monitoring = true
						_crear_referencia_pacto_diablo(diablo_npc.position)
						_actualizar_cielo_por_acto()
						actualizar_hud()

		Acto.ACTO2_OBREROS:
			timer_obrero -= delta
			if timer_obrero <= 0.0 and ladrillos_puestos < 24:
				timer_obrero = 2.3
				_invocar_diablillo_obrero()

			if is_instance_valid(piedra_suelo) and not cargando_piedra:
				if jugador.global_position.distance_to(piedra_suelo.global_position) < 20.0:
					cargando_piedra = true
					piedra_suelo.queue_free()
					reproducir_tono(480.0, 0.08, 0.2)
					actualizar_hud()

			if cargando_piedra and is_instance_valid(escondite_poncho):
				if jugador.global_position.distance_to(escondite_poncho.global_position) < 26.0:
					cargando_piedra = false
					piedras_escondidas += 1
					jugador.monedas += 2
					reproducir_tono(640.0, 0.12, 0.22)
					if piedras_escondidas >= META_PIEDRAS:
						escondite_poncho.queue_free()
						if cofre_cantuna:
							cofre_cantuna.visible = false
						_limpiar_enemigos_y_balas()
						_iniciar_acto3_reliquias()
					else:
						_generar_piedra_suelo()
						actualizar_hud()

		Acto.ACTO2_OLEADAS:
			if bajas_oleada >= 10 and not subjefe_salio:
				subjefe_salio = true
				_invocar_demonio(Vector2(jugador.global_position.x + 170, jugador.global_position.y - 10), "subjefe", false)

			timer_spawn -= delta
			if timer_spawn <= 0.0 and get_tree().get_nodes_in_group("enemigos").size() < 3:
				timer_spawn = 2.5
				var lado: float = -1.0 if randf() < 0.5 else 1.0
				var rol: String = "tirador" if randf() < 0.6 else "normal"
				var altura: float = -34.0 if rol == "tirador" else -8.0
				_invocar_demonio(Vector2(jugador.global_position.x + lado * 175.0, jugador.global_position.y + altura), rol, false)

		Acto.ACTO3_RELIQUIAS:
			timer_spawn -= delta
			if timer_spawn <= 0.0 and get_tree().get_nodes_in_group("enemigos").size() < 2:
				timer_spawn = 4.2
				_invocar_demonio(Vector2(jugador.global_position.x + 175.0, jugador.global_position.y - 32.0), "tirador", false)

			for r in get_tree().get_nodes_in_group("reliquias"):
				if is_instance_valid(r) and jugador.global_position.distance_to(r.global_position) < 20.0:
					r.queue_free()
					tiene_agua_bendita = true
					reproducir_tono(740.0, 0.16, 0.25)
					actualizar_hud()

		Acto.ACTO4_ASCENSO:
			if jugador.global_position.x >= 930.0:
				_limpiar_enemigos_y_balas()
				if ruta_elegida == "sigilo":
					_iniciar_acto5_alba_sigilo()
				else:
					_iniciar_acto5_jefe()

		Acto.ACTO5_ALBA_SIGILO:
			tiempo_alba -= delta
			actualizar_hud()
			if tiempo_alba <= 0.0:
				_limpiar_enemigos_y_balas()
				reproducir_tono(523.25, 0.45, 0.30)
				_abrir_portal_cantera_continuar("¡El Diablo vio la inscripción sagrada y huyó hacia la Cantera del Pichincha llevándose el contrato! Persíguelo por el portal.")

func _crear_referencia_pacto_diablo(pos: Vector2) -> void:
	if get_node_or_null("ReferenciaPacto"):
		return
	var circulo_pacto: Node2D = Node2D.new()
	circulo_pacto.name = "ReferenciaPacto"
	circulo_pacto.position = Vector2(pos.x, 212.0)
	circulo_pacto.z_index = 0 # Detras del Diablo para nunca taparlo

	# 1. Sello runico pixel art en el suelo bajo sus pies
	var img_sello: Image = Image.create(32, 8, false, Image.FORMAT_RGBA8)
	img_sello.fill(Color(0, 0, 0, 0))
	for x in range(4, 28):
		img_sello.set_pixel(x, 5, Color(0.10, 0.05, 0.14, 0.70))
		img_sello.set_pixel(x, 6, Color(0.10, 0.05, 0.14, 0.50))
		if x % 3 != 0:
			img_sello.set_pixel(x, 4, Color("#9d0208"))
		if x % 6 == 0:
			img_sello.set_pixel(x, 3, Color("#ffba08"))

	var spr_sello: Sprite2D = Sprite2D.new()
	spr_sello.texture = ImageTexture.create_from_image(img_sello)
	spr_sello.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr_sello.position = Vector2(0, 6)
	circulo_pacto.add_child(spr_sello)

	# 2. Dos braseros coloniales de piedra en pixel art 16x16 a los lados
	var tex_brasero: ImageTexture = _crear_textura_brasero_pixel()
	for bx in [-28.0, 28.0]:
		var spr_b: Sprite2D = Sprite2D.new()
		spr_b.texture = tex_brasero
		spr_b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr_b.position = Vector2(bx, 1)
		circulo_pacto.add_child(spr_b)

		var tw: Tween = create_tween().set_loops()
		tw.tween_property(spr_b, "modulate", Color(1.25, 1.15, 1.0), 0.22)
		tw.tween_property(spr_b, "modulate", Color(0.95, 0.90, 0.90), 0.22)

	add_child(circulo_pacto)

func _crear_textura_brasero_pixel() -> ImageTexture:
	var patron: Array[String] = [
		".......YY.......",
		"......YOOY......",
		".....YORROY.....",
		"....YOORROOY....",
		"....BORRRROB....",
		"...BMMMMMMMMB...",
		"....BMMMMMMB....",
		".....BSSSSB.....",
		"......BSSB......",
		"......BSSB......",
		".....BSSSSB.....",
		"....BPPPPPPB....",
		"...BPPPPPPPPB...",
		"...BBBBBBBBBB...",
		"................",
		"................"
	]
	var img: Image = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(16):
		for x in range(16):
			var ch: String = patron[y][x]
			if ch == ".":
				continue
			var c: Color = Color("#6c757d")
			if ch == "B":
				c = Color("#1b1b22") # Contorno oscuro
			elif ch == "Y":
				c = Color("#fff3b0") # Punta llama amarilla
			elif ch == "O":
				c = Color("#ff9f1c") # Fuego naranja
			elif ch == "R":
				c = Color("#e63946") # Brasa roja
			elif ch == "M":
				c = Color("#343a40") # Cuenco de hierro
			elif ch == "S":
				c = Color("#495057") # Columna de piedra
			elif ch == "P":
				c = Color("#8d99ae") # Base tallada
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)

# --- DIALOGOS Y TRANSICIONES DE ACTO ---
func _al_tocar_diablo(body: Node2D) -> void:
	if body != jugador or acto != Acto.ACTO2_PACTO or panel.visible:
		return
	panel.visible = true
	texto.text = "Diablo: 'Dame tu alma y termino San Francisco antes del alba.'"
	btn1.text = "Aceptar trato (Engañarlo)"
	btn2.text = "Rechazar y pelear"
	btn1.visible = true
	btn2.visible = true

func _al_pulsar_btn1() -> void:
	if acto == Acto.INTRO_CINEMATICA:
		paso_intro += 1
		_ejecutar_paso_intro()
		return

	if en_tienda:
		if jugador.monedas >= 4:
			jugador.monedas -= 4
			jugador.nivel_espada += 1
			jugador.dano_espada += 1
			jugador.alcance_espada += 6.0
			reproducir_tono(680.0, 0.14, 0.22)
		_cerrar_tienda()
		return

	if acto == Acto.FIN:
		GameManager.vida = GameManager.vida_max
		GameManager.monedas = 0
		GameManager.dano_espada = 1
		GameManager.alcance_espada = 28.0
		GameManager.nivel_espada = 1
		GameManager.tiene_cincel = false
		get_tree().reload_current_scene()
		return

	if acto == Acto.ACTO2_PACTO:
		ruta_elegida = "sigilo"
		_iniciar_ruta_obreros()

func _al_pulsar_btn2() -> void:
	if acto == Acto.FIN:
		mostrando_creditos = true
		panel_creditos.visible = true
		return

	if en_tienda:
		if jugador.monedas >= 3 and jugador.vida < jugador.vida_max:
			jugador.monedas -= 3
			jugador.vida = min(jugador.vida_max, jugador.vida + 2)
			reproducir_tono(540.0, 0.14, 0.22)
		_cerrar_tienda()
		return

	if acto == Acto.ACTO2_PACTO:
		ruta_elegida = "combate"
		acto = Acto.ACTO2_OLEADAS
		panel.visible = false
		diablo_npc.visible = false
		diablo_npc.monitoring = false
		_actualizar_cielo_por_acto()
		actualizar_hud()

func _abrir_tienda_fraile() -> void:
	en_tienda = true
	panel.visible = true
	texto.text = "Fray Jodoco (Monedas: %d): 'Que Dios guíe tu mano, Cantuña.'" % jugador.monedas
	btn1.text = "+1 Daño Espada (4 mon.)"
	btn2.text = "+2 Corazones (3 mon.)"
	btn1.visible = true
	btn2.visible = true

func _cerrar_tienda() -> void:
	actualizar_hud()
	panel.visible = false
	en_tienda = false

# --- ACTO 2A: OBREROS DE SAN FRANCISCO ---
func _iniciar_ruta_obreros() -> void:
	acto = Acto.ACTO2_OBREROS
	panel.visible = false
	diablo_npc.visible = false
	diablo_npc.monitoring = false
	_actualizar_cielo_por_acto()

	escondite_poncho = Area2D.new()
	if cofre_cantuna:
		cofre_cantuna.visible = true
		escondite_poncho.position = cofre_cantuna.position
	else:
		escondite_poncho.position = Vector2(fraile_npc.position.x, 212.0)
		var e_rect: ColorRect = ColorRect.new()
		e_rect.size = Vector2(26, 18)
		e_rect.position = Vector2(-13, -9)
		e_rect.color = Color(0.25, 0.85, 0.45, 0.45)
		escondite_poncho.add_child(e_rect)
	add_child(escondite_poncho)

	_generar_piedra_suelo()
	actualizar_hud()

func _generar_piedra_suelo(pos_custom: Vector2 = Vector2.ZERO) -> void:
	if is_instance_valid(piedra_suelo):
		piedra_suelo.queue_free()
	var bx: float = fraile_npc.position.x
	var sitios: Array[Vector2] = [Vector2(bx + 140, 212.0), Vector2(bx + 235, 212.0), Vector2(bx + 95, 212.0), Vector2(bx + 285, 212.0)]
	piedra_suelo = Area2D.new()
	piedra_suelo.position = pos_custom if pos_custom != Vector2.ZERO else sitios[piedras_escondidas % sitios.size()]
	var spr_m: AnimatedSprite2D = AnimatedSprite2D.new()
	spr_m.sprite_frames = frames_moneda
	spr_m.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr_m.scale = Vector2(1.15, 1.15)
	piedra_suelo.add_child(spr_m)
	spr_m.play("default")
	add_child(piedra_suelo)

func _invocar_diablillo_obrero() -> void:
	var idx: int = ladrillos_puestos
	ladrillos_puestos += 1
	var fila: int = int(idx / 6)
	var col: int = idx % 6
	var destino: Vector2 = Vector2(946.0 + col * 14.0, 149.0 - fila * 10.0)

	var obrero: DiablilloObrero = DiablilloObrero.new()
	obrero.add_to_group("enemigos")
	obrero.position = Vector2(fraile_npc.position.x + 25.0, 210.0)
	obrero.configurar(TEXTURA_DIABLO, frames_moneda, destino, col, fila, self)
	add_child(obrero)

func colocar_ladrillo_en_fachada(col: int, fila: int) -> void:
	if is_instance_valid(muro_ladrillos):
		var ladrillo: ColorRect = ColorRect.new()
		ladrillo.size = Vector2(13, 9)
		ladrillo.position = Vector2(col * 14, -fila * 10)
		ladrillo.color = Color("#d4a373")
		muro_ladrillos.add_child(ladrillo)

func soltar_piedra_desde_obrero(pos: Vector2) -> void:
	if not cargando_piedra:
		_generar_piedra_suelo(Vector2(pos.x, 212.0))

# --- ACTO 3: EL CINCEL Y LA INSCRIPCION SAGRADA ---
func _iniciar_acto3_reliquias() -> void:
	acto = Acto.ACTO3_RELIQUIAS
	jugador.tiene_cincel = true
	_actualizar_cielo_por_acto()

	var pos_muro: Vector2 = Vector2(jugador.global_position.x + 220.0, 185.0)
	var muro: StaticBody2D = StaticBody2D.new()
	muro.add_to_group("muros_agrietados")
	muro.position = pos_muro

	var bloque: ColorRect = ColorRect.new()
	bloque.size = Vector2(18, 34)
	bloque.position = Vector2(-9, -17)
	bloque.color = Color("#7f5539")
	muro.add_child(bloque)

	var grieta: ColorRect = ColorRect.new()
	grieta.size = Vector2(4, 24)
	grieta.position = Vector2(-2, -12)
	grieta.color = Color("#ffd166")
	muro.add_child(grieta)

	var col: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(18, 34)
	col.shape = rect
	muro.add_child(col)
	add_child(muro)

	var agua: Area2D = Area2D.new()
	agua.add_to_group("reliquias")
	agua.position = pos_muro + Vector2(36.0, 2.0)
	agua.z_index = 12

	var spr_agua: Sprite2D = Sprite2D.new()
	spr_agua.texture = _crear_textura_agua_bendita()
	spr_agua.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr_agua.scale = Vector2(1.3, 1.3)
	agua.add_child(spr_agua)

	var tw: Tween = create_tween().set_loops()
	tw.tween_property(spr_agua, "position:y", -3.0, 0.5)
	tw.tween_property(spr_agua, "position:y", 3.0, 0.5)
	add_child(agua)

	panel.visible = true
	texto.text = "Mateo te entrega el Cincel de Albañil. ¡Rompe el muro agrietado y trae el Agua Bendita!"
	btn1.text = "Entendido"
	btn1.visible = true
	btn2.visible = false
	btn1.pressed.connect(func() -> void: panel.visible = false, CONNECT_ONE_SHOT)
	actualizar_hud()

func romper_muro_agrietado(muro: Node2D) -> void:
	if is_instance_valid(muro):
		reproducir_tono(150.0, 0.14, 0.28)
		muro.queue_free()

func _completar_grabado_piedra() -> void:
	piedra_grabada_lista = true
	_limpiar_enemigos_y_balas()
	acto = Acto.ACTO4_ASCENSO
	_actualizar_cielo_por_acto()
	reproducir_tono(620.0, 0.25, 0.28)

	_invocar_demonio(Vector2(660.0, 145.0), "tirador", false)
	_invocar_demonio(Vector2(820.0, 120.0), "tirador", false)

	panel.visible = true
	texto.text = "Fray Jodoco graba la piedra: 'Quien la coloque reconocerá que Dios es mayor.' ¡Sube a San Francisco!"
	btn1.text = "¡Al templo!"
	btn1.visible = true
	btn2.visible = false
	btn1.pressed.connect(func() -> void: panel.visible = false, CONNECT_ONE_SHOT)
	actualizar_hud()

# --- ACTO 5: CLIMAX DEL ALBA Y CONTINUACION A LA CANTERA ---
func _iniciar_acto5_alba_sigilo() -> void:
	acto = Acto.ACTO5_ALBA_SIGILO
	tiempo_alba = 50.0
	_actualizar_cielo_por_acto()
	_invocar_demonio(Vector2(jugador.global_position.x + 75.0, jugador.global_position.y - 25.0), "jefe", true)
	actualizar_hud()


	var m_normal: AudioStreamPlayer = get_node_or_null("MusicaPropia")
	if m_normal:
		m_normal.stop()
	var stream_jefe: AudioStream = null
	for ruta in ["res://assets/musica_jefe_atrio.mp3", "res://assets/musica_jefe_atrio.ogg", "res://assets/musica_jefe_atrio.wav"]:
		if ResourceLoader.exists(ruta):
			stream_jefe = load(ruta)
			break
	if stream_jefe and not has_node("MusicaJefeAtrio"):
		var rep_jefe: AudioStreamPlayer = AudioStreamPlayer.new()
		rep_jefe.name = "MusicaJefeAtrio"
		rep_jefe.stream = stream_jefe
		rep_jefe.volume_db = 2.0
		add_child(rep_jefe)
		rep_jefe.play()
		
func _iniciar_acto5_jefe() -> void:
	acto = Acto.ACTO5_ALBA_JEFE
	barra_jefe.visible = true
	_actualizar_cielo_por_acto()
	_invocar_demonio(Vector2(jugador.global_position.x + 75.0, jugador.global_position.y - 20.0), "jefe", false)
	actualizar_hud()



func _abrir_portal_cantera_continuar(msg: String) -> void:
	acto = Acto.ACTO6_PORTAL_CANTERA
	barra_jefe.visible = false
	_actualizar_cielo_por_acto()
	actualizar_hud()

	if not is_instance_valid(portal_cantera):
		portal_cantera = Area2D.new()
		portal_cantera.position = jugador.global_position + Vector2(64.0, -6.0)
		portal_cantera.z_index = 8

		var aura_ext: ColorRect = ColorRect.new()
		aura_ext.size = Vector2(26, 38)
		aura_ext.position = Vector2(-13, -19)
		aura_ext.color = Color("#7209b7")
		portal_cantera.add_child(aura_ext)

		var nucleo: ColorRect = ColorRect.new()
		nucleo.size = Vector2(14, 26)
		nucleo.position = Vector2(-7, -13)
		nucleo.color = Color("#ff2a55")
		portal_cantera.add_child(nucleo)

		var lbl_p: Label = Label.new()
		lbl_p.text = "[E] Cantera Pichincha"
		lbl_p.position = Vector2(-46, -34)
		lbl_p.add_theme_font_size_override("font_size", 8)
		lbl_p.add_theme_color_override("font_color", Color("#ffd166"))
		lbl_p.add_theme_color_override("font_outline_color", Color.BLACK)
		lbl_p.add_theme_constant_override("outline_size", 2)
		portal_cantera.add_child(lbl_p)

		var col: CollisionShape2D = CollisionShape2D.new()
		var rect: RectangleShape2D = RectangleShape2D.new()
		rect.size = Vector2(28, 40)
		col.shape = rect
		portal_cantera.add_child(col)

		var tw: Tween = create_tween().set_loops()
		tw.tween_property(nucleo, "scale", Vector2(1.2, 1.05), 0.4)
		tw.tween_property(nucleo, "scale", Vector2(0.85, 0.95), 0.4)

		add_child(portal_cantera)

	panel.visible = true
	texto.text = msg
	btn1.text = "¡Seguir al Diablo!"
	btn1.visible = true
	btn2.visible = false
	btn1.pressed.connect(func() -> void:
		panel.visible = false
	, CONNECT_ONE_SHOT)

func _invocar_demonio(pos: Vector2, rol: String, inmortal_alba: bool) -> void:
	var demonio: EnemigoDemonio = EnemigoDemonio.new()
	demonio.add_to_group("enemigos")
	demonio.global_position = pos
	demonio.configurar(TEXTURA_DIABLO, rol, inmortal_alba, self)
	add_child(demonio)

	# Garantiza que en cuanto el demonio muera y salga del arbol, sume al contador SI O SI
	demonio.tree_exiting.connect(func() -> void:
		if acto == Acto.ACTO2_OLEADAS and not inmortal_alba:
			if demonio.vida <= 0 or demonio.muerto:
				_sumar_baja_segura(rol == "subjefe", demonio.global_position)
	)
	
func _sumar_baja_segura(era_subjefe: bool, pos: Vector2) -> void:
	if acto != Acto.ACTO2_OLEADAS:
		return
	_soltar_botin(pos)
	bajas_oleada += 4 if era_subjefe else 1
	actualizar_hud()
	if bajas_oleada >= META_BAJAS:
		_limpiar_enemigos_y_balas()
		_iniciar_acto3_reliquias()

func disparar_flecha_desde(origen: Vector2, dir: Vector2, velocidad: float = 175.0) -> void:
	var flecha: Area2D = Area2D.new()
	flecha.add_to_group("balas")
	flecha.global_position = origen
	flecha.rotation = dir.angle()
	flecha.set_meta("vel", dir * velocidad)
	flecha.set_meta("vida", 2.6)

	var spr: Sprite2D = Sprite2D.new()
	spr.texture = textura_flecha
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	flecha.add_child(spr)
	add_child(flecha)

func _mover_flechas(delta: float) -> void:
	for f in get_tree().get_nodes_in_group("balas"):
		if not is_instance_valid(f):
			continue
		var vel: Vector2 = f.get_meta("vel")
		var vida_f: float = f.get_meta("vida") - delta
		f.global_position += vel * delta
		f.set_meta("vida", vida_f)

		if is_instance_valid(jugador) and f.global_position.distance_to(jugador.global_position) < 12.0:
			jugador.recibir_dano(1)
			f.queue_free()
		elif vida_f <= 0.0:
			f.queue_free()

func registrar_baja(era_jefe: bool, _era_subjefe: bool, _pos: Vector2) -> void:
	if era_jefe:
		_limpiar_enemigos_y_balas()
		reproducir_tono(523.25, 0.45, 0.30)
		_abrir_portal_cantera_continuar("¡El Diablo Mayor escapó herido hacia la Cantera del Pichincha! Cruza el portal para destruir el contrato.")


func _limpiar_enemigos_y_balas() -> void:
	for e in get_tree().get_nodes_in_group("enemigos"):
		if is_instance_valid(e):
			e.queue_free()
	for b in get_tree().get_nodes_in_group("balas"):
		if is_instance_valid(b):
			b.queue_free()

func game_over() -> void:
	if acto == Acto.FIN:
		return
	_limpiar_enemigos_y_balas()
	acto = Acto.FIN
	barra_jefe.visible = false
	panel.visible = true
	texto.text = "Te quedaste sin corazones antes del amanecer."
	btn1.text = "Reintentar"
	btn1.visible = true
	btn2.text = "Ver Créditos"
	btn2.visible = true
	actualizar_hud()

# ==============================================================================
# CLASES INTERNAS TIPADAS
# ==============================================================================

class DiablilloObrero extends Area2D:
	var dest: Vector2 = Vector2.ZERO
	var col_idx: int = 0
	var fila_idx: int = 0
	var juego: Node = null
	var anim_t: float = 0.0
	var spr: Sprite2D

	func configurar(tex: Texture2D, tex_moneda: SpriteFrames, p_dest: Vector2, p_col: int, p_fila: int, p_juego: Node) -> void:
		dest = p_dest
		col_idx = p_col
		fila_idx = p_fila
		juego = p_juego

		spr = Sprite2D.new()
		spr.texture = tex
		spr.hframes = 8
		spr.vframes = 6
		spr.scale = Vector2(0.88, 0.88)
		spr.modulate = Color(0.85, 0.95, 1.0)
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(spr)

		var moneda_spr: AnimatedSprite2D = AnimatedSprite2D.new()
		moneda_spr.sprite_frames = tex_moneda
		moneda_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		moneda_spr.position = Vector2(0, -15)
		moneda_spr.scale = Vector2(0.95, 0.95)
		add_child(moneda_spr)
		moneda_spr.play("default")

	func _process(delta: float) -> void:
		anim_t += delta
		var dir: Vector2 = (dest - position).normalized()
		position += dir * 66.0 * delta
		spr.flip_h = dir.x < 0
		spr.frame = int(anim_t * 10.0) % 4
		if position.distance_to(dest) < 6.0:
			if is_instance_valid(juego):
				juego.colocar_ladrillo_en_fachada(col_idx, fila_idx)
			queue_free()

	func recibir_dano(_cant: int, _empuje: Vector2) -> void:
		if is_instance_valid(juego):
			juego.soltar_piedra_desde_obrero(global_position)
		queue_free()

class EnemigoDemonio extends Area2D:
	var vida: int = 3
	var vel: float = 44.0
	var rol: String = "normal"
	var inmortal: bool = false
	var muerto: bool = false
	var juego: Node = null
	var anim_t: float = 0.0
	var cd_fuego: float = 1.7
	var spr: Sprite2D

	func configurar(tex: Texture2D, p_rol: String, p_inmortal: bool, p_juego: Node) -> void:
		rol = p_rol
		inmortal = p_inmortal
		juego = p_juego
		vida = 100 if rol == "jefe" else (10 if rol == "subjefe" else 3)
		vel = 42.0 if rol == "jefe" else (36.0 if rol == "tirador" else 46.0)

		collision_layer = 2
		collision_mask = 1

		var col: CollisionShape2D = CollisionShape2D.new()
		var circ: CircleShape2D = CircleShape2D.new()
		circ.radius = 20.0 if rol == "jefe" else (15.0 if rol == "subjefe" else 12.0)
		col.shape = circ
		add_child(col)

		spr = Sprite2D.new()
		spr.texture = tex
		spr.hframes = 8
		spr.vframes = 6
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if rol == "jefe":
			spr.scale = Vector2(2.4, 2.4)
			spr.modulate = Color(1.0, 0.32, 0.32)
		elif rol == "subjefe":
			spr.scale = Vector2(1.6, 1.6)
			spr.modulate = Color(0.95, 0.55, 1.0)
		elif rol == "tirador":
			spr.modulate = Color(1.0, 0.65, 0.2)
		add_child(spr)

	func _process(delta: float) -> void:
		if muerto:
			return
		anim_t += delta
		var jug: Node2D = get_tree().get_first_node_in_group("jugador")
		if not jug:
			return
		var dist: float = global_position.distance_to(jug.global_position)
		var dir: Vector2 = (jug.global_position - global_position).normalized()
		spr.flip_h = dir.x < 0
		spr.frame = int(anim_t * 8.0) % 4

		if rol == "jefe":
			var furia: bool = (vida <= 50) or inmortal
			var vuelo: Vector2 = dir * (vel * (1.35 if furia else 1.0)) + Vector2(-dir.y, dir.x) * sin(anim_t * 3.2) * 44.0
			position += vuelo * delta
			cd_fuego -= delta
			if cd_fuego <= 0.0 and is_instance_valid(juego):
				cd_fuego = 1.25 if furia else 1.75
				juego.disparar_flecha_desde(global_position, dir, 185.0)
				if furia:
					juego.disparar_flecha_desde(global_position, dir.rotated(0.28), 185.0)
					juego.disparar_flecha_desde(global_position, dir.rotated(-0.28), 185.0)
		elif rol == "tirador":
			# Volador: mantiene altura alcanzable con salto simple para poder golpearlo facil
			var altura_objetivo: float = jug.global_position.y - 24.0 + sin(anim_t * 3.5) * 10.0
			position.y = move_toward(position.y, altura_objetivo, 45.0 * delta)
			if dist > 115.0:
				position.x += sign(dir.x) * vel * delta
			elif dist < 70.0:
				position.x -= sign(dir.x) * (vel * 0.7) * delta
			cd_fuego -= delta
			if cd_fuego <= 0.0 and is_instance_valid(juego):
				cd_fuego = 2.0
				juego.disparar_flecha_desde(global_position, dir, 175.0)
		else:
			# Melee terrestre: avanza directo hacia Cantuna
			position += dir * vel * delta

		if dist < (22.0 if rol == "jefe" else 14.0):
			jug.recibir_dano(1)

	func recibir_dano(cant: int, empuje: Vector2 = Vector2.ZERO) -> void:
		if muerto:
			return
		position += empuje * (0.2 if rol == "jefe" else 1.0)
		modulate = Color(3, 3, 3)
		get_tree().create_timer(0.08).timeout.connect(func() -> void:
			if is_instance_valid(self) and not muerto:
				modulate = Color.WHITE
		)
		if inmortal:
			return
		vida -= cant
		if rol == "jefe" and is_instance_valid(juego):
			juego.barra_jefe.value = vida
		if vida <= 0:
			muerto = true
			remove_from_group("enemigos")
			var controlador: Node = juego if is_instance_valid(juego) else get_tree().current_scene
			if is_instance_valid(controlador) and controlador.has_method("registrar_baja"):
				controlador.registrar_baja(rol == "jefe", rol == "subjefe", global_position)
			queue_free()
