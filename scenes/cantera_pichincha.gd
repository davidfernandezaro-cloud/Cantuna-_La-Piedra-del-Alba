extends Node2D

@onready var tilemap: TileMapLayer = get_node_or_null("TileMapLayer")
@onready var jugador: CharacterBody2D = get_node_or_null("Jugador")

const ESCENA_CAPATAZ: PackedScene = preload("res://scenes/diablo_capataz.tscn")

var contenedor_corazones: HBoxContainer
var tex_corazon_lleno: ImageTexture
var tex_corazon_latido: ImageTexture
var tex_corazon_vacio: ImageTexture
var frames_moneda: SpriteFrames
var icono_moneda_hud: AnimatedSprite2D
var monedas_label: Label
var zona_label: Label
var objetivo_label: Label
var barra_jefe: ProgressBar

var cielo_rect: ColorRect
var niebla_mod: CanvasModulate

var sellos_rotos: int = 0
const TOTAL_SELLOS: int = 3
var escudo_altar: ColorRect
var altar_nodo: Area2D
var vida_altar: int = 10
var jefe_invocado: bool = false
var jefe_derrotado: bool = false
var altar_destruido: bool = false

var murcielagos: Array[Node2D] = []
var llamas: Array[ColorRect] = []
var grietas_lava: Array[ColorRect] = []
var estalactitas: Array[Area2D] = []
var plataformas_moviles: Array[Dictionary] = []

var panel_memoria: Panel
var texto_memoria: Label
var timer_memoria: float = 0.0

var punto_respawn: Vector2 = Vector2.ZERO
var tiene_checkpoint: bool = false

var musica_activa: bool = true
var timer_musica: float = 0.0
var paso_musica: int = 0
const NOTAS_BOSQUE: Array[float] = [130.81, 155.56, 146.83, 130.81, 116.54, 130.81, 146.83, 0.0]
const NOTAS_JEFE: Array[float] = [110.00, 110.00, 164.81, 116.54, 110.00, 110.00, 174.61, 164.81]

var panel_final: Panel
var texto_final: Label
var btn_principal_final: Button
var panel_creditos: Panel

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

func _ready() -> void:
	if jugador:
		punto_respawn = jugador.global_position
		if jugador.camara:
			jugador.camara.limit_right = 5600

	_reemplazar_bloques_y_alargar_mapa()
	_crear_ambiente_bosque_maldito()
	_crear_colisiones_desde_tilemap()
	_crear_plataformas_moviles()
	_crear_grietas_de_lava()
	_crear_estalactitas_techo()
	_crear_altares_de_memoria()
	_crear_cofres_y_reliquia()
	_crear_checkpoints_cruz()
	_crear_tres_sellos_runicos()
	_generar_murcielagos_bosque()
	_ubicar_muchos_diablos_en_cantera()
	_crear_altar_del_contrato()
	_crear_hud_cantera()
	_crear_panel_memoria()
	_crear_ui_victoria_y_creditos()


	var stream_propio: AudioStream = null
	for ruta in ["res://assets/musica_cantera.mp3", "res://assets/musica_cantera.ogg", "res://assets/musica_cantera.wav"]:
		if ResourceLoader.exists(ruta):
			stream_propio = load(ruta)
			break
	if stream_propio:
		var reproductor_propio: AudioStreamPlayer = AudioStreamPlayer.new()
		reproductor_propio.name = "MusicaPropia"
		reproductor_propio.stream = stream_propio
		reproductor_propio.volume_db = 2.0
		add_child(reproductor_propio)
		reproductor_propio.play()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_M:
			musica_activa = not musica_activa
		elif event.keycode == KEY_Q:
			_usar_oro_en_diablos()

# --- [Q]: RECLUTAR 1 SECUAZ POR 20 ORO (O DISTRAER CON 5 SI YA TIENES SECUAZ) ---
func _usar_oro_en_diablos() -> void:
	if not jugador or altar_destruido:
		return

	var ya_tiene_aliado: bool = false
	for a in get_tree().get_nodes_in_group("aliados"):
		if is_instance_valid(a) and not a.muerto:
			ya_tiene_aliado = true
			break

	# Si no tiene secuaz aliado, intenta comprar 1 Diablo Capataz cercano por 20 monedas
	if not ya_tiene_aliado:
		var candidato: Node2D = null
		var menor_dist: float = 180.0
		for e in get_tree().get_nodes_in_group("enemigos"):
			if is_instance_valid(e) and e.has_method("convertir_en_aliado"):
				if not e.muerto and not e.es_jefe and not e.es_aliado:
					var d: float = e.global_position.distance_to(jugador.global_position)
					if d < menor_dist:
						menor_dist = d
						candidato = e as Node2D

		if candidato:
			if jugador.monedas >= 20:
				jugador.monedas -= 20
				candidato.convertir_en_aliado()
				reproducir_tono(660.0, 0.22, 0.28)
				if jugador.has_method("_mostrar_texto_flotante"):
					jugador._mostrar_texto_flotante(candidato.global_position + Vector2(0, -24), "¡SECUAZ RECLUTADO! (-20)", Color("#4cc9f0"))
				return
			else:
				reproducir_tono(150.0, 0.1, 0.2)
				if jugador.has_method("_mostrar_texto_flotante"):
					jugador._mostrar_texto_flotante(jugador.global_position + Vector2(0, -18), "Faltan monedas para secuaz (20)", Color("#adb5bd"))
				return

	# Si ya tiene 1 secuaz activo, [Q] tira 5 monedas para distraer a otros diablos
	if jugador.monedas < 5:
		reproducir_tono(150.0, 0.1, 0.2)
		if jugador.has_method("_mostrar_texto_flotante"):
			jugador._mostrar_texto_flotante(jugador.global_position + Vector2(0, -18), "Ya tienes 1 secuaz (5 oro distrae)", Color("#adb5bd"))
		return

	var atraidos: int = 0
	var punto_oro: Vector2 = jugador.global_position + Vector2(jugador.ultima_dir.x * 28.0, 6.0)
	for e in get_tree().get_nodes_in_group("enemigos"):
		if is_instance_valid(e) and e.has_method("distraer_con_oro") and not e.muerto and not e.es_aliado:
			if e.global_position.distance_to(jugador.global_position) <= 280.0:
				atraidos += 1
				e.distraer_con_oro(punto_oro, 5.0)
				var moneda_encima: AnimatedSprite2D = AnimatedSprite2D.new()
				moneda_encima.sprite_frames = frames_moneda
				moneda_encima.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				moneda_encima.position = Vector2(0, -24)
				e.add_child(moneda_encima)
				moneda_encima.play("default")
				get_tree().create_timer(5.0).timeout.connect(func() -> void:
					if is_instance_valid(moneda_encima):
						moneda_encima.queue_free()
				)

	if atraidos == 0:
		if jugador.has_method("_mostrar_texto_flotante"):
			jugador._mostrar_texto_flotante(jugador.global_position + Vector2(0, -18), "No hay diablos cerca", Color("#adb5bd"))
		return

	jugador.monedas -= 5
	reproducir_tono(740.0, 0.18, 0.25)
	if jugador.has_method("_mostrar_texto_flotante"):
		jugador._mostrar_texto_flotante(jugador.global_position + Vector2(0, -22), "¡ORO AL SUELO! (-5)", Color("#ffd166"))

	for i in range(5):
		var m_spr: AnimatedSprite2D = AnimatedSprite2D.new()
		m_spr.sprite_frames = frames_moneda
		m_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		m_spr.position = punto_oro + Vector2(randf_range(-18, 18), randf_range(-3, 2))
		m_spr.z_index = 9
		add_child(m_spr)
		m_spr.play("default")
		get_tree().create_timer(5.0).timeout.connect(func() -> void:
			if is_instance_valid(m_spr):
				m_spr.queue_free()
		)

func _actualizar_musica(_delta: float) -> void:
	var m_jefe: AudioStreamPlayer = get_node_or_null("MusicaJefeCantera")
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

func reproducir_tono(frecuencia: float, duracion: float, volumen: float = 0.22) -> void:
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

# --- MAPA GIGANTE DE MUSGO MALDITO ---
func _reemplazar_bloques_y_alargar_mapa() -> void:
	if not tilemap:
		return

	var img: Image = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	var col_roca_osc: Color = Color("#1e1829")
	var col_roca_med: Color = Color("#2c233d")
	var col_grieta: Color = Color("#120e1a")
	var col_musgo_top: Color = Color("#6a1b4d")
	var col_musgo_brillo: Color = Color("#9d2b6b")
	var col_espora: Color = Color("#ff4d6d")

	img.fill(col_roca_med)
	for y in range(4, 16):
		for x in range(16):
			if (x + y * 3) % 5 == 0:
				img.set_pixel(x, y, col_roca_osc)
			if x == 0 or y == 15:
				img.set_pixel(x, y, col_grieta)
	for x in range(16):
		var largo_musgo: int = 3 + ((x * 7) % 4)
		for y in range(largo_musgo):
			img.set_pixel(x, y, col_musgo_brillo if y == 0 else col_musgo_top)
		if x % 5 == 2:
			img.set_pixel(x, 1, col_espora)

	var tex_musgo: ImageTexture = ImageTexture.create_from_image(img)
	var nuevo_ts: TileSet = TileSet.new()
	nuevo_ts.tile_size = Vector2i(16, 16)
	var atlas: TileSetAtlasSource = TileSetAtlasSource.new()
	atlas.texture = tex_musgo
	atlas.texture_region_size = Vector2i(16, 16)
	atlas.create_tile(Vector2i(0, 0))
	nuevo_ts.add_source(atlas, 0)

	var celdas_previas: Array[Vector2i] = tilemap.get_used_cells()
	tilemap.tile_set = nuevo_ts
	tilemap.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tilemap.clear()

	for c in celdas_previas:
		tilemap.set_cell(c, 0, Vector2i(0, 0))

	for x in range(-8, 340):
		tilemap.set_cell(Vector2i(x, 4), 0, Vector2i(0, 0))
		tilemap.set_cell(Vector2i(x, 5), 0, Vector2i(0, 0))

	for x in range(6, 13):
		tilemap.set_cell(Vector2i(x, 1), 0, Vector2i(0, 0))
	for x in range(18, 25):
		tilemap.set_cell(Vector2i(x, 0), 0, Vector2i(0, 0))
	for x in range(36, 52):
		tilemap.set_cell(Vector2i(x, 3), 0, Vector2i(0, 0))
	for x in range(41, 47):
		tilemap.set_cell(Vector2i(x, 2), 0, Vector2i(0, 0))
	for x in range(64, 73):
		tilemap.set_cell(Vector2i(x, 1), 0, Vector2i(0, 0))
	for x in range(79, 88):
		tilemap.set_cell(Vector2i(x, -1), 0, Vector2i(0, 0))

	for x in range(106, 115):
		tilemap.set_cell(Vector2i(x, 0), 0, Vector2i(0, 0))
	for x in range(126, 140):
		tilemap.set_cell(Vector2i(x, 3), 0, Vector2i(0, 0))
	for x in range(154, 163):
		tilemap.set_cell(Vector2i(x, 1), 0, Vector2i(0, 0))
	for x in range(170, 179):
		tilemap.set_cell(Vector2i(x, -1), 0, Vector2i(0, 0))
	for x in range(190, 204):
		tilemap.set_cell(Vector2i(x, 2), 0, Vector2i(0, 0))

	for x in range(218, 227):
		tilemap.set_cell(Vector2i(x, 1), 0, Vector2i(0, 0))
	for x in range(242, 251):
		tilemap.set_cell(Vector2i(x, 0), 0, Vector2i(0, 0))
	for x in range(266, 276):
		tilemap.set_cell(Vector2i(x, -1), 0, Vector2i(0, 0))
	for x in range(288, 302):
		tilemap.set_cell(Vector2i(x, 2), 0, Vector2i(0, 0))

	for x in range(312, 338):
		tilemap.set_cell(Vector2i(x, 3), 0, Vector2i(0, 0))
	for x in range(328, 338):
		tilemap.set_cell(Vector2i(x, 2), 0, Vector2i(0, 0))

	for y in range(-8, 6):
		tilemap.set_cell(Vector2i(-9, y), 0, Vector2i(0, 0))
		tilemap.set_cell(Vector2i(339, y), 0, Vector2i(0, 0))

# --- PLATAFORMAS MOVILES DINAMICAS ---
func _crear_plataformas_moviles() -> void:
	var configs: Array[Array] = [
		[Vector2(450, 12), Vector2(85, 0), 1.6],
		[Vector2(1500, 16), Vector2(0, -48), 1.8],
		[Vector2(2280, 10), Vector2(105, 0), 1.7],
		[Vector2(3680, 14), Vector2(95, 0), 1.9],
		[Vector2(4550, 18), Vector2(0, -52), 1.8]
	]

	for cfg in configs:
		var cuerpo: AnimatableBody2D = AnimatableBody2D.new()
		cuerpo.position = cfg[0]
		cuerpo.collision_layer = 1
		cuerpo.collision_mask = 1

		var base: ColorRect = ColorRect.new()
		base.size = Vector2(46, 10)
		base.position = Vector2(-23, -5)
		base.color = Color("#2c233d")
		cuerpo.add_child(base)

		var borde: ColorRect = ColorRect.new()
		borde.size = Vector2(46, 3)
		borde.position = Vector2(-23, -5)
		borde.color = Color("#9d2b6b")
		cuerpo.add_child(borde)

		var col: CollisionShape2D = CollisionShape2D.new()
		var rect: RectangleShape2D = RectangleShape2D.new()
		rect.size = Vector2(46, 10)
		col.shape = rect
		cuerpo.add_child(col)

		add_child(cuerpo)
		plataformas_moviles.append({
			"nodo": cuerpo,
			"inicio": cfg[0],
			"delta_pos": cfg[1],
			"vel": cfg[2],
			"fase": randf() * TAU
		})

# --- AMBIENTE BOSQUE MALDITO ---
func _crear_ambiente_bosque_maldito() -> void:
	var fondo_capa: CanvasLayer = CanvasLayer.new()
	fondo_capa.layer = -10
	add_child(fondo_capa)

	cielo_rect = ColorRect.new()
	cielo_rect.size = Vector2(640, 360)
	cielo_rect.color = Color("#0b0712")
	fondo_capa.add_child(cielo_rect)

	var volcan: Polygon2D = Polygon2D.new()
	volcan.polygon = PackedVector2Array([
		Vector2(0, 360), Vector2(0, 210), Vector2(180, 120),
		Vector2(245, 95), Vector2(280, 102), Vector2(315, 94),
		Vector2(490, 185), Vector2(640, 150), Vector2(640, 360)
	])
	volcan.color = Color("#140d21")
	fondo_capa.add_child(volcan)

	var luna: Polygon2D = Polygon2D.new()
	var pts: PackedVector2Array = PackedVector2Array()
	for a in range(20):
		var ang: float = a * TAU / 20.0
		pts.append(Vector2(505, 62) + Vector2(cos(ang), sin(ang)) * 24.0)
	luna.polygon = pts
	luna.color = Color(0.65, 0.12, 0.20, 0.6)
	fondo_capa.add_child(luna)

	for i in range(32):
		var ax: float = -80.0 + float(i) * 175.0
		var arbol: Node2D = Node2D.new()
		arbol.position = Vector2(ax, 54)
		arbol.z_index = -3

		var tronco: ColorRect = ColorRect.new()
		tronco.size = Vector2(11, 105)
		tronco.position = Vector2(-5.5, -105)
		tronco.color = Color("#191226")
		arbol.add_child(tronco)

		var rama1: ColorRect = ColorRect.new()
		rama1.size = Vector2(30, 4)
		rama1.position = Vector2(-26, -78)
		rama1.rotation = -0.35
		rama1.color = Color("#191226")
		arbol.add_child(rama1)

		var rama2: ColorRect = ColorRect.new()
		rama2.size = Vector2(28, 4)
		rama2.position = Vector2(2, -62)
		rama2.rotation = 0.32
		rama2.color = Color("#191226")
		arbol.add_child(rama2)
		add_child(arbol)

	for idx in range(24):
		var cx: float = 110.0 + float(idx) * 225.0
		var caido: Node2D = Node2D.new()
		caido.position = Vector2(cx, 54)
		caido.z_index = -2

		var tocon: ColorRect = ColorRect.new()
		tocon.size = Vector2(12, 18)
		tocon.position = Vector2(-6, -18)
		tocon.color = Color("#241936")
		caido.add_child(tocon)

		var tronco_caido: ColorRect = ColorRect.new()
		tronco_caido.size = Vector2(72, 10)
		tronco_caido.position = Vector2(4, -14)
		tronco_caido.rotation = 0.14 if idx % 2 == 0 else -0.10
		tronco_caido.color = Color("#211733")
		caido.add_child(tronco_caido)

		var rama_seca: ColorRect = ColorRect.new()
		rama_seca.size = Vector2(22, 3)
		rama_seca.position = Vector2(34, -22)
		rama_seca.rotation = -0.55
		rama_seca.color = Color("#2b1e42")
		caido.add_child(rama_seca)

		var musgo_tronco: ColorRect = ColorRect.new()
		musgo_tronco.size = Vector2(28, 3)
		musgo_tronco.position = Vector2(18, -14)
		musgo_tronco.rotation = tronco_caido.rotation
		musgo_tronco.color = Color("#6a1b4d")
		caido.add_child(musgo_tronco)
		add_child(caido)

	for i in range(24):
		var tx: float = 70.0 + float(i) * 225.0
		var poste: ColorRect = ColorRect.new()
		poste.size = Vector2(4, 18)
		poste.position = Vector2(tx, 36)
		poste.z_index = -1
		poste.color = Color("#4a3525")
		add_child(poste)

		var llama: ColorRect = ColorRect.new()
		llama.size = Vector2(6, 7)
		llama.position = Vector2(tx - 1, 29)
		llama.z_index = -1
		llama.color = Color("#ff5400")
		add_child(llama)
		llamas.append(llama)

	niebla_mod = CanvasModulate.new()
	niebla_mod.color = Color(0.84, 0.76, 0.94)
	add_child(niebla_mod)

# --- 4 ALTARES DE MEMORIA ---
func _crear_altares_de_memoria() -> void:
	var memorias: Array[Dictionary] = [
		{
			"pos": Vector2(560, 34),
			"texto": "Memoria I: 'Al ver que el plazo vencía, Cantuña aceptó la ayuda de las sombras sin saber el precio real.'"
		},
		{
			"pos": Vector2(1620, 34),
			"texto": "Memoria II: 'Miles de diablillos levantaron las piedras de San Francisco con velocidad sobrehumana antes del alba.'"
		},
		{
			"pos": Vector2(2680, 34),
			"texto": "Memoria III: 'Desesperado, Cantuña ocultó la última piedra bajo su poncho y grabó en ella el nombre de Dios.'"
		},
		{
			"pos": Vector2(3960, 34),
			"texto": "Memoria IV: 'Ningún demonio pudo tocar la piedra sagrada; así el pacto quedó incompleto al sonar las campanas.'"
		}
	]

	for m in memorias:
		var altar_m: Area2D = Area2D.new()
		altar_m.position = m["pos"]
		altar_m.z_index = 4
		altar_m.set_meta("leido", false)
		altar_m.set_meta("relato", m["texto"])

		var piedra: ColorRect = ColorRect.new()
		piedra.size = Vector2(14, 20)
		piedra.position = Vector2(-7, -10)
		piedra.color = Color("#4a4e69")
		altar_m.add_child(piedra)

		var pergamino: ColorRect = ColorRect.new()
		pergamino.size = Vector2(10, 8)
		pergamino.position = Vector2(-5, -20)
		pergamino.color = Color("#ffd166")
		altar_m.add_child(pergamino)

		var tw: Tween = create_tween().set_loops()
		tw.tween_property(pergamino, "position:y", -23.0, 0.5)
		tw.tween_property(pergamino, "position:y", -18.0, 0.5)

		var col: CollisionShape2D = CollisionShape2D.new()
		var rect: RectangleShape2D = RectangleShape2D.new()
		rect.size = Vector2(24, 30)
		col.shape = rect
		altar_m.add_child(col)

		altar_m.body_entered.connect(func(b: Node2D) -> void:
			if b == jugador and not altar_m.get_meta("leido"):
				altar_m.set_meta("leido", true)
				pergamino.color = Color("#9a8c98")
				jugador.vida = min(jugador.vida_max, jugador.vida + 1)
				reproducir_tono(587.33, 0.2, 0.22)
				_mostrar_relato_memoria(altar_m.get_meta("relato"))
				if jugador.has_method("_mostrar_texto_flotante"):
					jugador._mostrar_texto_flotante(altar_m.global_position + Vector2(0, -24), "MEMORIA (+1 ♥)", Color("#ffd166"))
		)
		add_child(altar_m)

func _crear_panel_memoria() -> void:
	var capa: CanvasLayer = CanvasLayer.new()
	capa.layer = 8
	add_child(capa)

	panel_memoria = Panel.new()
	panel_memoria.position = Vector2(130, 286)
	panel_memoria.size = Vector2(380, 56)
	panel_memoria.visible = false
	var est: StyleBoxFlat = StyleBoxFlat.new()
	est.bg_color = Color(0.08, 0.06, 0.14, 0.92)
	est.border_color = Color("#c8a96e")
	est.set_border_width_all(1)
	est.set_corner_radius_all(4)
	panel_memoria.add_theme_stylebox_override("panel", est)

	texto_memoria = Label.new()
	texto_memoria.position = Vector2(10, 6)
	texto_memoria.size = Vector2(360, 44)
	texto_memoria.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto_memoria.add_theme_font_size_override("font_size", 9)
	texto_memoria.add_theme_color_override("font_color", Color("#f1faee"))
	panel_memoria.add_child(texto_memoria)
	capa.add_child(panel_memoria)

func _mostrar_relato_memoria(relato: String) -> void:
	if is_instance_valid(panel_memoria) and is_instance_valid(texto_memoria):
		texto_memoria.text = relato
		panel_memoria.visible = true
		timer_memoria = 6.5

# --- 3 SELLOS RUNICOS ---
func _crear_tres_sellos_runicos() -> void:
	var pos_sellos: Array[Vector2] = [
		Vector2(1335, -30),
		Vector2(2785, -30),
		Vector2(4335, -30)
	]

	for sp in pos_sellos:
		var totem: Area2D = Area2D.new()
		totem.add_to_group("enemigos")
		totem.position = sp

		var pilar: ColorRect = ColorRect.new()
		pilar.size = Vector2(16, 26)
		pilar.position = Vector2(-8, -13)
		pilar.color = Color("#241b35")
		totem.add_child(pilar)

		var cristal: ColorRect = ColorRect.new()
		cristal.size = Vector2(10, 12)
		cristal.position = Vector2(-5, -26)
		cristal.color = Color("#9d4edd")
		totem.add_child(cristal)

		var runa: ColorRect = ColorRect.new()
		runa.size = Vector2(8, 3)
		runa.position = Vector2(-4, -4)
		runa.color = Color("#ff2a55")
		totem.add_child(runa)

		var tw: Tween = create_tween().set_loops()
		tw.tween_property(cristal, "position:y", -30.0, 0.45)
		tw.tween_property(cristal, "position:y", -24.0, 0.45)

		var col: CollisionShape2D = CollisionShape2D.new()
		var rect: RectangleShape2D = RectangleShape2D.new()
		rect.size = Vector2(22, 38)
		col.shape = rect
		totem.add_child(col)

		var scr: GDScript = GDScript.new()
		scr.source_code = """extends Area2D
var nivel: Node
var vida: int = 4
func recibir_dano(cant: int, _empuje: Vector2 = Vector2.ZERO) -> void:
	if cant <= 0:
		return
	vida -= cant
	modulate = Color(3.0, 0.6, 1.5)
	get_tree().create_timer(0.08).timeout.connect(func() -> void:
		if is_instance_valid(self):
			modulate = Color.WHITE
	)
	if vida <= 0:
		if nivel and nivel.has_method("registrar_sello_roto"):
			nivel.registrar_sello_roto(global_position)
		queue_free()
"""
		scr.reload()
		totem.set_script(scr)
		totem.set("nivel", self)
		add_child(totem)

func registrar_sello_roto(pos: Vector2) -> void:
	sellos_rotos += 1
	reproducir_tono(587.33, 0.25, 0.28)
	if jugador and jugador.has_method("sacudir_camara"):
		jugador.sacudir_camara(0.25, 3.5)
		jugador._generar_chispas(pos, Color("#c77dff"), 16)
		jugador._mostrar_texto_flotante(pos + Vector2(0, -18), "SELLO %d/%d ROTO" % [sellos_rotos, TOTAL_SELLOS], Color("#e0aaff"))

	if sellos_rotos >= TOTAL_SELLOS:
		if is_instance_valid(escudo_altar):
			escudo_altar.queue_free()
		if is_instance_valid(objetivo_label):
			objetivo_label.text = "¡Escudo caído! Avanza al Santuario y derrota a Lucifer ➜"
	else:
		if is_instance_valid(objetivo_label):
			objetivo_label.text = "Destruye los 3 Sellos Rúnicos: %d/%d" % [sellos_rotos, TOTAL_SELLOS]

# --- CHECKPOINTS DE CRUZ DE PIEDRA ---
func _crear_checkpoints_cruz() -> void:
	var sitios_cruz: Array[Vector2] = [
		Vector2(1480, 34),
		Vector2(2920, 34),
		Vector2(4480, 34),
		Vector2(4920, 34)
	]
	for pos_c in sitios_cruz:
		var cruz_area: Area2D = Area2D.new()
		cruz_area.position = pos_c
		cruz_area.z_index = 3
		cruz_area.set_meta("activada", false)

		var base: ColorRect = ColorRect.new()
		base.size = Vector2(14, 6)
		base.position = Vector2(-7, 10)
		base.color = Color("#495057")
		cruz_area.add_child(base)

		var poste_v: ColorRect = ColorRect.new()
		poste_v.size = Vector2(6, 22)
		poste_v.position = Vector2(-3, -12)
		poste_v.color = Color("#6c757d")
		cruz_area.add_child(poste_v)

		var travesano: ColorRect = ColorRect.new()
		travesano.size = Vector2(16, 5)
		travesano.position = Vector2(-8, -6)
		travesano.color = Color("#6c757d")
		cruz_area.add_child(travesano)

		var llama_cruz: ColorRect = ColorRect.new()
		llama_cruz.size = Vector2(6, 6)
		llama_cruz.position = Vector2(-3, -19)
		llama_cruz.color = Color("#4cc9f0")
		llama_cruz.visible = false
		cruz_area.add_child(llama_cruz)

		var col: CollisionShape2D = CollisionShape2D.new()
		var rect: RectangleShape2D = RectangleShape2D.new()
		rect.size = Vector2(24, 34)
		col.shape = rect
		cruz_area.add_child(col)

		cruz_area.body_entered.connect(func(b: Node2D) -> void:
			if b == jugador and not cruz_area.get_meta("activada"):
				cruz_area.set_meta("activada", true)
				llama_cruz.visible = true
				punto_respawn = pos_c + Vector2(0, -10)
				tiene_checkpoint = true
				jugador.vida = min(jugador.vida_max, jugador.vida + 1)
				reproducir_tono(660.0, 0.18, 0.25)
				if jugador.has_method("_mostrar_texto_flotante"):
					jugador._mostrar_texto_flotante(pos_c + Vector2(0, -24), "CRUZ DE FE (+1 ♥)", Color("#4cc9f0"))
		)
		add_child(cruz_area)

# --- GRIETAS DE LAVA Y ESTALACTITAS ---
func _crear_grietas_de_lava() -> void:
	var posiciones_lava: Array[float] = [
		310.0, 820.0, 1520.0, 2120.0, 2650.0, 3250.0, 3820.0, 4420.0
	]
	for lx in posiciones_lava:
		var lava_area: Area2D = Area2D.new()
		lava_area.position = Vector2(lx, 54)
		lava_area.z_index = 2

		var brillo: ColorRect = ColorRect.new()
		brillo.size = Vector2(44, 6)
		brillo.position = Vector2(-22, -4)
		brillo.color = Color("#ff3b1f")
		lava_area.add_child(brillo)
		grietas_lava.append(brillo)

		var nucleo: ColorRect = ColorRect.new()
		nucleo.size = Vector2(32, 2)
		nucleo.position = Vector2(-16, -3)
		nucleo.color = Color("#ffd166")
		lava_area.add_child(nucleo)

		var col: CollisionShape2D = CollisionShape2D.new()
		var rect: RectangleShape2D = RectangleShape2D.new()
		rect.size = Vector2(40, 8)
		col.shape = rect
		lava_area.add_child(col)

		lava_area.body_entered.connect(func(b: Node2D) -> void:
			if b == jugador and jugador.has_method("recibir_dano"):
				jugador.recibir_dano(1)
				jugador.velocity.y = -240.0
		)
		add_child(lava_area)

func _crear_estalactitas_techo() -> void:
	var pos_est: Array[float] = [680.0, 1250.0, 1920.0, 2480.0, 3120.0, 3620.0, 4180.0]
	for ex in pos_est:
		var est_area: Area2D = Area2D.new()
		est_area.position = Vector2(ex, -72)
		est_area.z_index = 4
		est_area.set_meta("cayendo", false)
		est_area.set_meta("vel_y", 0.0)
		est_area.set_meta("origen_y", -72.0)

		var pico: Polygon2D = Polygon2D.new()
		pico.polygon = PackedVector2Array([Vector2(-6, 0), Vector2(6, 0), Vector2(0, 18)])
		pico.color = Color("#4a154b")
		est_area.add_child(pico)

		var col: CollisionShape2D = CollisionShape2D.new()
		var rect: RectangleShape2D = RectangleShape2D.new()
		rect.size = Vector2(10, 16)
		col.position = Vector2(0, 8)
		col.shape = rect
		est_area.add_child(col)

		est_area.body_entered.connect(func(b: Node2D) -> void:
			if b == jugador and jugador.has_method("recibir_dano"):
				jugador.recibir_dano(1)
				est_area.position.y = est_area.get_meta("origen_y")
				est_area.set_meta("cayendo", false)
				est_area.set_meta("vel_y", 0.0)
		)
		add_child(est_area)
		estalactitas.append(est_area)

# --- COFRES Y RELIQUIA ---
func _crear_cofres_y_reliquia() -> void:
	var cofres_cfg: Array[Dictionary] = [
		{"pos": Vector2(145, 4), "trampa": false},
		{"pos": Vector2(340, -12), "trampa": false},
		{"pos": Vector2(1100, 36), "trampa": true},
		{"pos": Vector2(2080, 20), "trampa": false},
		{"pos": Vector2(3150, 20), "trampa": true},
		{"pos": Vector2(4680, 20), "trampa": false}
	]
	for cfg in cofres_cfg:
		var caja: StaticBody2D = StaticBody2D.new()
		caja.add_to_group("cajas")
		caja.position = cfg["pos"]
		caja.set_meta("es_trampa", cfg["trampa"])

		var base: ColorRect = ColorRect.new()
		base.size = Vector2(14, 12)
		base.position = Vector2(-7, -6)
		base.color = Color("#8d5524")
		caja.add_child(base)

		var borde_oro: ColorRect = ColorRect.new()
		borde_oro.size = Vector2(14, 3)
		borde_oro.position = Vector2(-7, -2)
		borde_oro.color = Color("#e63946") if cfg["trampa"] else Color("#ffd166")
		caja.add_child(borde_oro)

		var col: CollisionShape2D = CollisionShape2D.new()
		var rect: RectangleShape2D = RectangleShape2D.new()
		rect.size = Vector2(14, 12)
		col.shape = rect
		caja.add_child(col)
		add_child(caja)

	var reliquia: Area2D = Area2D.new()
	reliquia.position = Vector2(1765, -12)
	reliquia.z_index = 10

	var cruz_v: ColorRect = ColorRect.new()
	cruz_v.size = Vector2(4, 14)
	cruz_v.position = Vector2(-2, -7)
	cruz_v.color = Color("#ffd166")
	reliquia.add_child(cruz_v)

	var cruz_h: ColorRect = ColorRect.new()
	cruz_h.size = Vector2(10, 4)
	cruz_h.position = Vector2(-5, -4)
	cruz_h.color = Color("#ffd166")
	reliquia.add_child(cruz_h)

	var tw: Tween = create_tween().set_loops()
	tw.tween_property(reliquia, "position:y", -16.0, 0.5)
	tw.tween_property(reliquia, "position:y", -10.0, 0.5)

	var col_r: CollisionShape2D = CollisionShape2D.new()
	var circ: CircleShape2D = CircleShape2D.new()
	circ.radius = 12.0
	col_r.shape = circ
	reliquia.add_child(col_r)

	reliquia.body_entered.connect(func(b: Node2D) -> void:
		if b == jugador:
			jugador.tiene_reliquia = true
			reproducir_tono(780.0, 0.22, 0.25)
			if jugador.has_method("_mostrar_texto_flotante"):
				jugador._mostrar_texto_flotante(jugador.global_position + Vector2(0, -24), "¡ESPADA BENDECIDA (+1 DAÑO)!", Color("#ffd166"))
			reliquia.queue_free()
	)
	add_child(reliquia)

func romper_caja(caja: Node2D) -> void:
	if not is_instance_valid(caja):
		return
	var pos: Vector2 = caja.global_position
	var era_trampa: bool = caja.has_meta("es_trampa") and caja.get_meta("es_trampa")
	caja.queue_free()

	if era_trampa:
		reproducir_tono(130.0, 0.16, 0.25)
		if jugador and jugador.has_method("_mostrar_texto_flotante"):
			jugador._mostrar_texto_flotante(pos + Vector2(0, -14), "¡COFRE TRAMPA!", Color("#ff4d6d"))
		_generar_murcielago_individual(pos + Vector2(35, -35), true)
		return

	reproducir_tono(210.0, 0.08, 0.2)
	soltar_recompensa_enemigo(pos)

func soltar_recompensa_enemigo(pos: Vector2) -> void:
	var item: Area2D = Area2D.new()
	item.position = pos
	item.z_index = 10
	var es_corazon: bool = jugador and (jugador.vida < jugador.vida_max) and (randf() < 0.65)

	if es_corazon:
		var spr_c: Sprite2D = Sprite2D.new()
		spr_c.texture = tex_corazon_lleno
		spr_c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		item.add_child(spr_c)
	else:
		var spr_m: AnimatedSprite2D = AnimatedSprite2D.new()
		spr_m.sprite_frames = frames_moneda
		spr_m.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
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
				reproducir_tono(540.0, 0.12, 0.2)
			else:
				jugador.monedas += 2
				reproducir_tono(680.0, 0.10, 0.2)
			item.queue_free()
	)

# --- MURCIELAGOS Y DIABLOS CAPATACES ---
func _generar_murcielagos_bosque() -> void:
	for i in range(30):
		var pos_b: Vector2 = Vector2(-80 + i * 185, -45 + (i % 3) * 18)
		_generar_murcielago_individual(pos_b, i % 4 == 1)

func _generar_murcielago_individual(pos: Vector2, cazador: bool) -> void:
	var img: Image = Image.create(12, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var col_ala: Color = Color("#2e1f45")
	var col_ojo: Color = Color("#ff2a55")
	for x in [0, 1, 2, 3, 8, 9, 10, 11]:
		img.set_pixel(x, 2, col_ala)
		img.set_pixel(x, 3, col_ala)
	for x in range(4, 8):
		for y in range(2, 6):
			img.set_pixel(x, y, col_ala)
	img.set_pixel(5, 3, col_ojo)
	img.set_pixel(6, 3, col_ojo)
	var tex_bat: ImageTexture = ImageTexture.create_from_image(img)

	var bat: Sprite2D = Sprite2D.new()
	bat.texture = tex_bat
	bat.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bat.position = pos
	bat.set_meta("fase", randf() * TAU)
	bat.set_meta("vel", 26.0 + randf() * 14.0)
	bat.set_meta("cazador", cazador)
	if cazador:
		bat.modulate = Color(1.3, 0.6, 0.8)
	add_child(bat)
	murcielagos.append(bat)

func _ubicar_muchos_diablos_en_cantera() -> void:
	var viejo: Node = get_node_or_null("DiabloCapataz")
	if viejo:
		viejo.queue_free()

	var posiciones: Array[Vector2] = [
		Vector2(260, 10), Vector2(640, 10), Vector2(960, 10),
		Vector2(1330, -40), Vector2(1680, 10), Vector2(2040, 10),
		Vector2(2420, 10), Vector2(2780, -40), Vector2(3150, 10),
		Vector2(3520, 10), Vector2(3920, 10), Vector2(4330, -40),
		Vector2(4650, 10), Vector2(4880, 10)
	]
	for pos in posiciones:
		var capataz: Node2D = ESCENA_CAPATAZ.instantiate() as Node2D
		capataz.position = pos
		add_child(capataz)

# --- ALTAR INFERNAL Y JEFE FINAL LUCIFER ---
func _crear_altar_del_contrato() -> void:
	altar_nodo = Area2D.new()
	altar_nodo.add_to_group("enemigos")
	altar_nodo.position = Vector2(5330, 18)

	var pedestal: ColorRect = ColorRect.new()
	pedestal.size = Vector2(26, 28)
	pedestal.position = Vector2(-13, -14)
	pedestal.color = Color("#2b2338")
	altar_nodo.add_child(pedestal)

	var runa: ColorRect = ColorRect.new()
	runa.size = Vector2(18, 4)
	runa.position = Vector2(-9, -2)
	runa.color = Color("#ff2a55")
	altar_nodo.add_child(runa)

	var contrato: ColorRect = ColorRect.new()
	contrato.size = Vector2(14, 16)
	contrato.position = Vector2(-7, -34)
	contrato.color = Color("#ffd166")
	altar_nodo.add_child(contrato)

	var sello: ColorRect = ColorRect.new()
	sello.size = Vector2(4, 4)
	sello.position = Vector2(-2, -26)
	sello.color = Color("#d90429")
	altar_nodo.add_child(sello)

	escudo_altar = ColorRect.new()
	escudo_altar.size = Vector2(36, 48)
	escudo_altar.position = Vector2(-18, -38)
	escudo_altar.color = Color(0.62, 0.30, 0.86, 0.42)
	altar_nodo.add_child(escudo_altar)

	var tw: Tween = create_tween().set_loops()
	tw.tween_property(contrato, "position:y", -38.0, 0.5)
	tw.tween_property(contrato, "position:y", -32.0, 0.5)

	var col: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(30, 44)
	col.shape = rect
	altar_nodo.add_child(col)

	var script_altar: GDScript = GDScript.new()
	script_altar.source_code = """extends Area2D
var nivel: Node
func recibir_dano(cant: int, _empuje: Vector2 = Vector2.ZERO) -> void:
	if nivel and nivel.has_method("danar_altar"):
		nivel.danar_altar(cant)
"""
	script_altar.reload()
	altar_nodo.set_script(script_altar)
	altar_nodo.set("nivel", self)
	add_child(altar_nodo)

func _invocar_jefe_guardian_cantera() -> void:
	jefe_invocado = true

	var jefe: CharacterBody2D = ESCENA_CAPATAZ.instantiate() as CharacterBody2D
	jefe.position = Vector2(5180, -10)
	jefe.scale = Vector2(1.65, 1.65)
	jefe.modulate = Color(1.35, 0.55, 0.55)
	add_child(jefe)
	jefe.vida = 26
	jefe.dano_ataque = 2
	jefe.es_jefe = true

	reproducir_tono(110.0, 0.45, 0.35)
	if jugador and jugador.has_method("sacudir_camara"):
		jugador.sacudir_camara(0.35, 4.0)
		jugador._generar_chispas(jefe.position, Color("#ff2a55"), 20)

	if is_instance_valid(barra_jefe):
		barra_jefe.max_value = 26
		barra_jefe.value = 26
		barra_jefe.visible = true
		var m_normal: AudioStreamPlayer = get_node_or_null("MusicaPropia")
		if m_normal:
			m_normal.stop()
		var stream_jefe: AudioStream = null
		for ruta in ["res://assets/musica_jefe_cantera.mp3", "res://assets/musica_jefe_cantera.ogg", "res://assets/musica_jefe_cantera.wav"]:
			if ResourceLoader.exists(ruta):
				stream_jefe = load(ruta)
				break
		if stream_jefe and not has_node("MusicaJefeCantera"):
			var rep_jefe: AudioStreamPlayer = AudioStreamPlayer.new()
			rep_jefe.name = "MusicaJefeCantera"
			rep_jefe.stream = stream_jefe
			rep_jefe.volume_db = 2.5
			add_child(rep_jefe)
			rep_jefe.play()

	if is_instance_valid(zona_label):
		zona_label.text = "JEFE FINAL · Lucifer, Señor de la Cantera"
	if is_instance_valid(objetivo_label):
		objetivo_label.text = "¡Derrota a Lucifer y destruye el Contrato del Diablo!"

	var timer_jefe: Timer = Timer.new()
	timer_jefe.wait_time = 0.15
	timer_jefe.autostart = true
	add_child(timer_jefe)
	timer_jefe.timeout.connect(func() -> void:
		if not is_instance_valid(jefe) or jefe.muerto:
			jefe_derrotado = true
			if is_instance_valid(barra_jefe):
				barra_jefe.visible = false
			if is_instance_valid(objetivo_label) and not altar_destruido:
				objetivo_label.text = "¡Lucifer cayó! Golpea el Altar para quemar el Contrato ➜"
			timer_jefe.queue_free()
		elif is_instance_valid(barra_jefe):
			barra_jefe.value = max(0, jefe.vida)
	)

func danar_altar(cant: int) -> void:
	if altar_destruido or cant <= 0:
		return

	if sellos_rotos < TOTAL_SELLOS:
		reproducir_tono(140.0, 0.12, 0.25)
		if jugador and jugador.has_method("_mostrar_texto_flotante"):
			jugador._mostrar_texto_flotante(altar_nodo.global_position + Vector2(0, -35), "BLOQUEADO (%d/3 SELLOS)" % sellos_rotos, Color("#c77dff"))
		return

	if not jefe_derrotado:
		reproducir_tono(140.0, 0.12, 0.25)
		if jugador and jugador.has_method("_mostrar_texto_flotante"):
			jugador._mostrar_texto_flotante(altar_nodo.global_position + Vector2(0, -35), "¡DERROTA A LUCIFER PRIMERO!", Color("#ff4d6d"))
		return

	vida_altar -= cant
	reproducir_tono(180.0, 0.09, 0.25)
	if is_instance_valid(altar_nodo):
		altar_nodo.modulate = Color(3.0, 0.5, 0.5)
		get_tree().create_timer(0.1).timeout.connect(func() -> void:
			if is_instance_valid(altar_nodo):
				altar_nodo.modulate = Color.WHITE
		)

	if vida_altar <= 0:
		_destruir_contrato_y_ganar()

func _destruir_contrato_y_ganar() -> void:
	altar_destruido = true
	var pos_altar: Vector2 = altar_nodo.global_position if is_instance_valid(altar_nodo) else jugador.global_position
	if is_instance_valid(altar_nodo):
		altar_nodo.queue_free()
	if is_instance_valid(barra_jefe):
		barra_jefe.visible = false

	if jugador and jugador.has_method("sacudir_camara"):
		jugador.sacudir_camara(0.45, 4.5)
		jugador._generar_chispas(pos_altar, Color("#ffd166"), 24)
		jugador._generar_chispas(pos_altar, Color("#ff4d6d"), 20)

	for e in get_tree().get_nodes_in_group("enemigos"):
		if is_instance_valid(e):
			e.queue_free()

	if is_instance_valid(cielo_rect):
		var tw_cielo: Tween = create_tween()
		tw_cielo.tween_property(cielo_rect, "color", Color("#f4a261"), 1.6)
	if is_instance_valid(niebla_mod):
		var tw_luz: Tween = create_tween()
		tw_luz.tween_property(niebla_mod, "color", Color(1.15, 1.05, 0.92), 1.6)

	for c in range(3):
		get_tree().create_timer(float(c) * 0.55).timeout.connect(func() -> void:
			reproducir_tono(523.25 if c == 2 else 392.00, 0.45, 0.30)
		)

	if is_instance_valid(objetivo_label):
		objetivo_label.text = "¡AMANECER EN QUITO! El Contrato ha sido destruido."

	get_tree().create_timer(1.2).timeout.connect(func() -> void:
		if is_instance_valid(panel_final):
			panel_final.visible = true
			btn_principal_final.text = "Jugar de nuevo"
			texto_final.text = "¡Has vencido a Lucifer y destruido el Contrato del Diablo en la Cantera del Pichincha! Las campanas de San Francisco suenan al amanecer."
	)

func _physics_process(delta: float) -> void:
	for pm in plataformas_moviles:
		var nodo: AnimatableBody2D = pm["nodo"]
		if is_instance_valid(nodo):
			pm["fase"] += delta * pm["vel"]
			var factor: float = (sin(pm["fase"]) + 1.0) * 0.5
			nodo.position = pm["inicio"] + pm["delta_pos"] * factor

func _process(delta: float) -> void:
	_actualizar_musica(delta)
	var t: float = Time.get_ticks_msec() * 0.008

	if timer_memoria > 0.0:
		timer_memoria -= delta
		if timer_memoria <= 0.0 and is_instance_valid(panel_memoria):
			panel_memoria.visible = false

	if jugador and not jefe_invocado and is_instance_valid(zona_label):
		if jugador.global_position.x < 1750.0:
			zona_label.text = "ACTO FINAL · Laderas del Pichincha · [Q] Reclutar secuaz (20)"
		elif jugador.global_position.x < 3450.0:
			zona_label.text = "ACTO FINAL · Bosque de Piedra Volcánica · [Q] Reclutar secuaz (20)"
		else:
			zona_label.text = "ACTO FINAL · Cantera del Diablo · [Q] Reclutar secuaz (20)"

	if jugador and not jefe_invocado and jugador.global_position.x >= 4980.0:
		_invocar_jefe_guardian_cantera()

	for est in estalactitas:
		if not is_instance_valid(est):
			continue
		if not est.get_meta("cayendo"):
			if jugador and abs(jugador.global_position.x - est.global_position.x) < 42.0:
				est.set_meta("cayendo", true)
		else:
			var vy: float = est.get_meta("vel_y") + 420.0 * delta
			est.set_meta("vel_y", vy)
			est.position.y += vy * delta
			if est.position.y > 60.0:
				est.position.y = est.get_meta("origen_y")
				est.set_meta("cayendo", false)
				est.set_meta("vel_y", 0.0)

	for bat in murcielagos:
		if not is_instance_valid(bat):
			continue
		var fase: float = bat.get_meta("fase") + delta * 6.0
		var vel: float = bat.get_meta("vel")
		bat.set_meta("fase", fase)
		bat.position.x -= vel * delta
		bat.position.y += sin(fase) * 18.0 * delta
		bat.scale.y = 0.65 + abs(sin(fase * 2.2)) * 0.55

		if bat.get_meta("cazador") and jugador and not altar_destruido:
			var dx: float = abs(jugador.global_position.x - bat.global_position.x)
			if dx < 75.0:
				bat.modulate = Color(2.5, 0.3, 0.4) if int(t * 4) % 2 == 0 else Color(1.3, 0.6, 0.8)
				if dx < 50.0 and bat.position.y < 32.0:
					bat.position.y += 38.0 * delta
			else:
				bat.modulate = Color(1.3, 0.6, 0.8)

			if bat.global_position.distance_to(jugador.global_position) < 14.0:
				jugador.recibir_dano(1)

		if bat.position.x < -160.0:
			bat.position.x = 5420.0
			bat.position.y = -35.0

	for i in range(llamas.size()):
		var ll: ColorRect = llamas[i]
		if is_instance_valid(ll):
			ll.scale.y = 0.8 + abs(sin(t + float(i))) * 0.45

	for i in range(grietas_lava.size()):
		var gl: ColorRect = grietas_lava[i]
		if is_instance_valid(gl):
			gl.modulate.a = 0.75 + abs(sin(t * 1.5 + float(i))) * 0.25

	if jugador and is_instance_valid(contenedor_corazones):
		var latiendo: bool = sin(Time.get_ticks_msec() * 0.006) > 0.72
		for i in range(contenedor_corazones.get_child_count()):
			var c_rect: TextureRect = contenedor_corazones.get_child(i) as TextureRect
			if c_rect:
				if i < jugador.vida:
					c_rect.texture = tex_corazon_latido if latiendo else tex_corazon_lleno
				else:
					c_rect.texture = tex_corazon_vacio
		if is_instance_valid(monedas_label):
			var rel_txt: String = " | Reliquia" if jugador.tiene_reliquia else ""
			monedas_label.text = "x%d%s" % [jugador.monedas, rel_txt]

		if jugador.vida <= 0 and not altar_destruido and not panel_final.visible:
			panel_final.visible = true
			btn_principal_final.text = "Revivir en Cruz" if tiene_checkpoint else "Reintentar Bosque"
			texto_final.text = "Caíste en el Bosque Maldito. " + ("Puedes revivir en la última Cruz de Piedra encendida." if tiene_checkpoint else "Usa [Q] cerca de un Capataz (20 oro) para reclutarlo.")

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
		var col: CollisionShape2D = CollisionShape2D.new()
		var rect: RectangleShape2D = RectangleShape2D.new()
		rect.size = tam * tilemap.scale
		col.shape = rect
		col.global_position = pos_global
		cuerpo.add_child(col)

	if jugador:
		jugador.global_position.y -= 16.0

func _crear_hud_cantera() -> void:
	if not jugador:
		return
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

	zona_label = Label.new()
	zona_label.text = "ACTO FINAL · Laderas del Pichincha · [Q] Reclutar secuaz (20)"
	zona_label.position = Vector2(16, 30)
	zona_label.add_theme_font_size_override("font_size", 10)
	zona_label.add_theme_color_override("font_color", Color("#e0aaff"))
	zona_label.add_theme_color_override("font_outline_color", Color.BLACK)
	zona_label.add_theme_constant_override("outline_size", 2)
	capa.add_child(zona_label)

	objetivo_label = Label.new()
	objetivo_label.text = "Destruye los 3 Sellos Rúnicos para romper el escudo del Altar: 0/3"
	objetivo_label.position = Vector2(16, 44)
	objetivo_label.add_theme_font_size_override("font_size", 11)
	objetivo_label.add_theme_color_override("font_color", Color("#ffd166"))
	objetivo_label.add_theme_color_override("font_outline_color", Color.BLACK)
	objetivo_label.add_theme_constant_override("outline_size", 2)
	capa.add_child(objetivo_label)

	barra_jefe = ProgressBar.new()
	barra_jefe.position = Vector2(180, 14)
	barra_jefe.size = Vector2(280, 14)
	barra_jefe.max_value = 26
	barra_jefe.value = 26
	barra_jefe.visible = false
	capa.add_child(barra_jefe)

func _crear_ui_victoria_y_creditos() -> void:
	var capa: CanvasLayer = CanvasLayer.new()
	capa.layer = 10
	add_child(capa)

	panel_final = Panel.new()
	panel_final.position = Vector2(140, 240)
	panel_final.size = Vector2(360, 92)
	panel_final.visible = false
	var est: StyleBoxFlat = StyleBoxFlat.new()
	est.bg_color = Color(0.06, 0.05, 0.10, 0.96)
	est.border_color = Color("#ffd166")
	est.set_border_width_all(2)
	est.set_corner_radius_all(5)
	panel_final.add_theme_stylebox_override("panel", est)

	texto_final = Label.new()
	texto_final.position = Vector2(12, 8)
	texto_final.size = Vector2(336, 48)
	texto_final.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto_final.add_theme_font_size_override("font_size", 10)
	texto_final.add_theme_color_override("font_color", Color.WHITE)
	panel_final.add_child(texto_final)

	btn_principal_final = Button.new()
	btn_principal_final.text = "Jugar de nuevo"
	btn_principal_final.position = Vector2(14, 60)
	btn_principal_final.size = Vector2(155, 24)
	btn_principal_final.add_theme_font_size_override("font_size", 9)
	btn_principal_final.pressed.connect(func() -> void:
		if altar_destruido:
			get_tree().change_scene_to_file("res://scenes/menu_inicio.tscn")
		else:
			panel_final.visible = false
			jugador.global_position = punto_respawn
			jugador.vida = jugador.vida_max
			jugador.invulnerable = 1.5
	)
	panel_final.add_child(btn_principal_final)

	var btn_cred: Button = Button.new()
	btn_cred.text = "Ver Créditos"
	btn_cred.position = Vector2(190, 60)
	btn_cred.size = Vector2(155, 24)
	btn_cred.add_theme_font_size_override("font_size", 9)
	btn_cred.pressed.connect(func() -> void:
		panel_creditos.visible = true
	)
	panel_final.add_child(btn_cred)
	capa.add_child(panel_final)

	panel_creditos = Panel.new()
	panel_creditos.position = Vector2(95, 36)
	panel_creditos.size = Vector2(450, 285)
	panel_creditos.visible = false
	panel_creditos.add_theme_stylebox_override("panel", est)

	var tit: Label = Label.new()
	tit.text = "CRÉDITOS · CANTUÑA: LA PIEDRA DEL ALBA"
	tit.position = Vector2(16, 14)
	tit.size = Vector2(418, 22)
	tit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tit.add_theme_font_size_override("font_size", 13)
	tit.add_theme_color_override("font_color", Color("#ffd166"))
	panel_creditos.add_child(tit)

	var cuerpo: Label = Label.new()
	cuerpo.position = Vector2(20, 46)
	cuerpo.size = Vector2(410, 190)
	cuerpo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cuerpo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cuerpo.add_theme_font_size_override("font_size", 10)
	cuerpo.add_theme_color_override("font_color", Color("#f1faee"))
	cuerpo.text = (
		"Adaptación libre de la Leyenda Tradicional Quiteña de Cantuña\n"
		+ "(Atrio de San Francisco y Cantera del Pichincha · Quito, Ecuador)\n\n"
		+ "Desarrollado para el PyWeekend · ESPOL\n"
		+ "(Escuela Superior Politécnica del Litoral)\n\n"
		+ "Diseño, Programación, Música Procedural y Arte Pixel Art:\n"
		+ "Equipo de Desarrollo · FIEC - ESPOL\n"
		+ "Motor Gráfico: Godot Engine 4"
		+ "\nMúsica Dark Chiptune: \"Visions\" (ColdOneK, CC-BY 4.0) y \"Dark Rising\" (OpenGameArt.org)"
	)
	panel_creditos.add_child(cuerpo)

	var btn_cerrar: Button = Button.new()
	btn_cerrar.text = "Cerrar Créditos"
	btn_cerrar.position = Vector2(150, 248)
	btn_cerrar.size = Vector2(150, 26)
	btn_cerrar.add_theme_font_size_override("font_size", 10)
	btn_cerrar.pressed.connect(func() -> void: panel_creditos.visible = false)
	panel_creditos.add_child(btn_cerrar)
	capa.add_child(panel_creditos)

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
			img.set_pixel(x, y, col_brillo if ch == "W" else (col_sombra if ch == "D" else col_rojo))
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
