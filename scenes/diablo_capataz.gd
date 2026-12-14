extends CharacterBody2D

const GRAVEDAD: float = 920.0
const VELOCIDAD: float = 68.0
const FUERZA_SALTO: float = -275.0

@onready var sprite: AnimatedSprite2D = find_child("AnimatedSprite2D", true, false) as AnimatedSprite2D

var vida: int = 5
var dano_ataque: int = 1
var empuje_actual: Vector2 = Vector2.ZERO
var muerto: bool = false
var herido: bool = false
var atacando: bool = false
var es_aliado: bool = false
var es_jefe: bool = false
var codiciando_oro: bool = false
var objetivo_oro: Vector2 = Vector2.ZERO
var tiempo_codicia: float = 0.0
var cd_ataque: float = 0.0
var cd_salto: float = 0.0

func _ready() -> void:
	add_to_group("enemigos")
	# Solo colisiona contra el terreno (capa 1), nunca se traba encima de otros personajes ni del secuaz
	collision_layer = 2
	collision_mask = 1

	_armar_ataque_perfecto()
	_limpiar_solo_fondo_exterior()
	if sprite:
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.play("default")

func convertir_en_aliado() -> void:
	if muerto or es_aliado or es_jefe:
		return
	es_aliado = true
	codiciando_oro = false
	atacando = false
	herido = false
	vida = 14
	dano_ataque = 2

	remove_from_group("enemigos")
	add_to_group("aliados")

	if sprite:
		sprite.modulate = Color(0.55, 1.35, 1.65, 1.0)

	var marca: ColorRect = ColorRect.new()
	marca.size = Vector2(8, 3)
	marca.position = Vector2(-4, -22)
	marca.color = Color("#4cc9f0")
	add_child(marca)

func distraer_con_oro(pos_oro: Vector2, duracion: float = 5.0) -> void:
	if muerto or es_aliado or es_jefe:
		return
	codiciando_oro = true
	atacando = false
	objetivo_oro = pos_oro
	tiempo_codicia = duracion
	if sprite:
		sprite.modulate = Color(1.5, 1.35, 0.35, 1.0)

func _armar_ataque_perfecto() -> void:
	if not sprite or not sprite.sprite_frames:
		return
	var hoja: Texture2D = load("res://assets/diablo_capataz_ok.png")
	if not hoja:
		return

	if not sprite.sprite_frames.has_animation("atacar"):
		sprite.sprite_frames.add_animation("atacar")
	sprite.sprite_frames.clear("atacar")
	sprite.sprite_frames.set_animation_speed("atacar", 10.0)
	sprite.sprite_frames.set_animation_loop("atacar", false)

	var cuadros: Array[Rect2] = [
		Rect2(120, 1185, 250, 290),
		Rect2(370, 1185, 250, 290),
		Rect2(620, 1185, 250, 290),
		Rect2(870, 1185, 250, 290),
		Rect2(1120, 1185, 250, 290),
		Rect2(1370, 1185, 250, 290),
		Rect2(1620, 1185, 250, 290),
		Rect2(1870, 1185, 250, 290)
	]

	for rect in cuadros:
		var atlas: AtlasTexture = AtlasTexture.new()
		atlas.atlas = hoja
		atlas.region = rect
		sprite.sprite_frames.add_frame("atacar", atlas)

func _limpiar_solo_fondo_exterior() -> void:
	if not sprite or not sprite.sprite_frames:
		return
	for anim in sprite.sprite_frames.get_animation_names():
		var total: int = sprite.sprite_frames.get_frame_count(anim)
		for i in range(total):
			var tex: Texture2D = sprite.sprite_frames.get_frame_texture(anim, i)
			if not tex:
				continue
			var img: Image = tex.get_image()
			if not img:
				continue
			img.convert(Image.FORMAT_RGBA8)
			var w: int = img.get_width()
			var h: int = img.get_height()
			var bg: Color = img.get_pixel(0, 0)
			if bg.a < 0.1:
				continue

			var visitado: PackedByteArray = PackedByteArray()
			visitado.resize(w * h)
			var cola: Array[Vector2i] = []
			for x in range(w):
				cola.append(Vector2i(x, 0))
				cola.append(Vector2i(x, h - 1))
			for y in range(h):
				cola.append(Vector2i(0, y))
				cola.append(Vector2i(w - 1, y))

			var idx_cola: int = 0
			while idx_cola < cola.size():
				var p: Vector2i = cola[idx_cola]
				idx_cola += 1
				if p.x < 0 or p.x >= w or p.y < 0 or p.y >= h:
					continue
				var pos_arr: int = p.y * w + p.x
				if visitado[pos_arr] == 1:
					continue
				visitado[pos_arr] = 1

				var c: Color = img.get_pixel(p.x, p.y)
				var es_fondo: bool = abs(c.r - bg.r) < 0.09 and abs(c.g - bg.g) < 0.09 and abs(c.b - bg.b) < 0.09
				if es_fondo:
					img.set_pixel(p.x, p.y, Color(0, 0, 0, 0))
					cola.append(Vector2i(p.x + 1, p.y))
					cola.append(Vector2i(p.x - 1, p.y))
					cola.append(Vector2i(p.x, p.y + 1))
					cola.append(Vector2i(p.x, p.y - 1))

			sprite.sprite_frames.set_frame(anim, i, ImageTexture.create_from_image(img))

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += GRAVEDAD * delta

	if muerto:
		velocity.x = 0.0
		move_and_slide()
		return

	if cd_ataque > 0.0:
		cd_ataque -= delta
	if cd_salto > 0.0:
		cd_salto -= delta

	if empuje_actual.length() > 5.0:
		velocity.x = empuje_actual.x
		empuje_actual = empuje_actual.move_toward(Vector2.ZERO, 500.0 * delta)
	else:
		velocity.x = 0.0

	if es_aliado:
		_procesar_ia_aliado()
		move_and_slide()
		return

	if codiciando_oro:
		tiempo_codicia -= delta
		if tiempo_codicia <= 0.0:
			codiciando_oro = false
			if sprite:
				sprite.modulate = Color.WHITE
		else:
			var dx_oro: float = objetivo_oro.x - global_position.x
			if abs(dx_oro) > 10.0:
				velocity.x = sign(dx_oro) * (VELOCIDAD * 1.15)
				if sprite:
					sprite.flip_h = dx_oro < 0.0
					if sprite.animation != "caminar":
						sprite.play("caminar")
			else:
				velocity.x = 0.0
				if sprite and sprite.animation != "default":
					sprite.play("default")
			move_and_slide()
			return

	var jug: Node2D = get_tree().get_first_node_in_group("jugador") as Node2D
	if jug and sprite and not herido and not atacando:
		var dist_x: float = jug.global_position.x - global_position.x
		var dist_y: float = jug.global_position.y - global_position.y
		var dist_total: float = global_position.distance_to(jug.global_position)
		var rango_golpe: float = 64.0 if es_jefe else 44.0
		var rango_vision: float = 420.0 if es_jefe else 260.0
		var vel_actual: float = VELOCIDAD * 1.2 if es_jefe else VELOCIDAD

		if abs(dist_x) > 4.0:
			sprite.flip_h = dist_x < 0.0

		if dist_total <= rango_golpe and cd_ataque <= 0.0:
			atacar_objetivo(jug)
		elif dist_total <= rango_vision and abs(dist_x) > (36.0 if es_jefe else 28.0):
			velocity.x = sign(dist_x) * vel_actual
			if is_on_floor() and cd_salto <= 0.0 and (is_on_wall() or dist_y < -28.0):
				velocity.y = FUERZA_SALTO
				cd_salto = 0.85
			if sprite.animation != "caminar":
				sprite.play("caminar")
		else:
			if sprite.animation != "default":
				sprite.play("default")

	move_and_slide()

func _procesar_ia_aliado() -> void:
	var jug: Node2D = get_tree().get_first_node_in_group("jugador") as Node2D
	if not jug or not sprite or herido or atacando:
		return

	var dir_frente: float = 1.0
	if "ultima_dir" in jug and jug.ultima_dir.x != 0.0:
		dir_frente = sign(jug.ultima_dir.x)

	if global_position.distance_to(jug.global_position) > 340.0:
		global_position = jug.global_position + Vector2(dir_frente * 38.0, -10.0)

	var blanco: Node2D = null
	var menor_dist: float = 320.0
	for e in get_tree().get_nodes_in_group("enemigos"):
		if is_instance_valid(e) and e != self:
			if "muerto" in e and e.muerto:
				continue
			var d: float = global_position.distance_to(e.global_position)
			if d < menor_dist:
				menor_dist = d
				blanco = e as Node2D

	if blanco:
		var dx: float = blanco.global_position.x - global_position.x
		var dy: float = blanco.global_position.y - global_position.y
		var rango_aliado: float = 64.0 if ("es_jefe" in blanco and blanco.es_jefe) else 46.0
		if abs(dx) > 4.0:
			sprite.flip_h = dx < 0.0

		if menor_dist <= rango_aliado and cd_ataque <= 0.0:
			atacar_objetivo(blanco)
		elif abs(dx) > 22.0:
			velocity.x = sign(dx) * (VELOCIDAD * 1.35)
			if is_on_floor() and cd_salto <= 0.0 and (is_on_wall() or dy < -28.0):
				velocity.y = FUERZA_SALTO
				cd_salto = 0.7
			if sprite.animation != "caminar":
				sprite.play("caminar")
	else:
		var destino_frente_x: float = jug.global_position.x + dir_frente * 42.0
		var dx_vanguardia: float = destino_frente_x - global_position.x
		var dy_j: float = jug.global_position.y - global_position.y

		if abs(dx_vanguardia) > 12.0:
			sprite.flip_h = dx_vanguardia < 0.0
			velocity.x = sign(dx_vanguardia) * (VELOCIDAD * 1.35)
			if is_on_floor() and cd_salto <= 0.0 and (is_on_wall() or dy_j < -28.0):
				velocity.y = FUERZA_SALTO
				cd_salto = 0.7
			if sprite.animation != "caminar":
				sprite.play("caminar")
		else:
			sprite.flip_h = dir_frente < 0.0
			if sprite.animation != "default":
				sprite.play("default")

func atacar_objetivo(objetivo: Node2D) -> void:
	atacando = true
	cd_ataque = 1.25 if es_aliado else (1.45 if es_jefe else 1.75)
	velocity.x = 0.0
	var color_normal: Color = Color(0.55, 1.35, 1.65, 1.0) if es_aliado else (Color(1.35, 0.55, 0.55, 1.0) if es_jefe else Color.WHITE)
	var alcance_impacto: float = 72.0 if es_jefe else 52.0

	if sprite:
		sprite.modulate = Color(0.7, 1.8, 2.0, 1.0) if es_aliado else Color(2.2, 0.55, 0.3, 1.0)
		sprite.play("atacar")
	await get_tree().create_timer(0.35).timeout
	if sprite and not muerto and not codiciando_oro:
		sprite.modulate = color_normal
	if not muerto and not herido and not codiciando_oro and is_instance_valid(objetivo):
		if global_position.distance_to(objetivo.global_position) <= alcance_impacto and objetivo.has_method("recibir_dano"):
			objetivo.recibir_dano(dano_ataque)
	await get_tree().create_timer(0.30).timeout
	atacando = false

func recibir_dano(cantidad: int, origen: Vector2 = Vector2.ZERO) -> void:
	if muerto:
		return
	codiciando_oro = false
	var color_normal: Color = Color(0.55, 1.35, 1.65, 1.0) if es_aliado else (Color(1.35, 0.55, 0.55, 1.0) if es_jefe else Color.WHITE)
	var dir: float = sign(global_position.x - origen.x)
	if dir == 0.0:
		dir = 1.0
	empuje_actual = Vector2(dir * (55.0 if es_jefe else 165.0), 0.0)

	if cantidad <= 0:
		herido = true
		atacando = false
		if sprite:
			sprite.modulate = Color(0.6, 1.4, 2.0, 1.0)
		await get_tree().create_timer(0.45).timeout
		if not muerto and sprite:
			sprite.modulate = color_normal
			herido = false
		return

	vida -= cantidad
	# El jefe no pierde su animacion de ataque por cada golpe menor
	if not es_jefe:
		herido = true
		atacando = false

	if vida <= 0:
		morir()
	else:
		if sprite:
			sprite.modulate = Color(1.8, 0.4, 0.4, 1.0)
			if not es_jefe:
				sprite.play("dano")
		await get_tree().create_timer(0.22 if es_jefe else 0.28).timeout
		if not muerto and sprite:
			sprite.modulate = color_normal
			herido = false

func morir() -> void:
	muerto = true
	velocity = Vector2.ZERO
	$CollisionShape2D.set_deferred("disabled", true)
	var nivel: Node = get_parent()
	if not es_aliado and nivel and nivel.has_method("soltar_recompensa_enemigo"):
		nivel.soltar_recompensa_enemigo(global_position)
	if sprite:
		sprite.modulate = Color.WHITE
		sprite.play("morir")
