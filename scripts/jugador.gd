extends CharacterBody2D

const GRAVEDAD: float = 920.0
const FUERZA_SALTO: float = -310.0

var velocidad: float = 148.0
var vida_max: int:
	get: return GameManager.vida_max
	set(valor): GameManager.vida_max = valor

var vida: int:
	get: return GameManager.vida
	set(valor): GameManager.vida = valor

var monedas: int:
	get: return GameManager.monedas
	set(valor): GameManager.monedas = valor

var dano_espada: int:
	get: return GameManager.dano_espada
	set(valor): GameManager.dano_espada = valor

var alcance_espada: float:
	get: return GameManager.alcance_espada
	set(valor): GameManager.alcance_espada = valor

var nivel_espada: int:
	get: return GameManager.nivel_espada
	set(valor): GameManager.nivel_espada = valor

var tiene_cincel: bool:
	get: return GameManager.tiene_cincel
	set(valor): GameManager.tiene_cincel = valor

var tiene_reliquia: bool = false
var ultima_dir: Vector2 = Vector2.RIGHT
var cooldown_espada: float = 0.0
var cooldown_dash: float = 0.0
var ventana_parry: float = 0.0
var invulnerable: float = 0.0
var golpeando: bool = false
var saltos_restantes: int = 2

var shake_tiempo: float = 0.0
var shake_intensidad: float = 0.0
var camara_offset_base: Vector2 = Vector2.ZERO

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var pivote_arma: Node2D = $PivotePala
@onready var anim_arma: AnimatedSprite2D = $PivotePala/AnimacionEspada
@onready var colision: CollisionShape2D = $CollisionShape2D
@onready var camara: Camera2D = get_node_or_null("Camera2D")

func _ready() -> void:
	add_to_group("jugador")
	motion_mode = CharacterBody2D.MOTION_MODE_GROUNDED
	up_direction = Vector2.UP
	floor_stop_on_slope = true
	floor_max_angle = deg_to_rad(52.0)
	collision_layer = 1
	collision_mask = 1

	if colision:
		colision.disabled = false
		colision.position = Vector2(0, 1)

	if camara:
		camara_offset_base = camara.offset

	if sprite:
		sprite.play("default")
	if anim_arma:
		anim_arma.play("default")

func _physics_process(delta: float) -> void:
	cooldown_espada = max(0.0, cooldown_espada - delta)
	cooldown_dash = max(0.0, cooldown_dash - delta)
	ventana_parry = max(0.0, ventana_parry - delta)
	invulnerable = max(0.0, invulnerable - delta)

	if ventana_parry > 0.0:
		modulate = Color(0.7, 1.3, 1.6, 1.0)
	elif invulnerable > 0.0:
		modulate = Color(1.0, 1.0, 1.0, 0.45)
	else:
		modulate = Color.WHITE

	if camara:
		if shake_tiempo > 0.0:
			shake_tiempo -= delta
			camara.offset = camara_offset_base + Vector2(randf_range(-shake_intensidad, shake_intensidad), randf_range(-shake_intensidad, shake_intensidad))
		else:
			camara.offset = camara_offset_base

	if is_on_floor():
		saltos_restantes = 2
	else:
		velocity.y += GRAVEDAD * delta

	var ix: float = float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	var quiere_saltar: bool = Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_SPACE)

	if quiere_saltar and is_on_floor():
		velocity.y = FUERZA_SALTO
		saltos_restantes = 1
	elif not quiere_saltar and velocity.y < -110.0:
		velocity.y = -110.0

	if Input.is_key_pressed(KEY_SHIFT) and cooldown_dash <= 0.0:
		cooldown_dash = 0.75
		ventana_parry = 0.28
		if ix != 0.0:
			velocity.x = ix * velocidad * 2.35
		_generar_chispas(global_position, Color("#4cc9f0"), 6)

	if ix != 0.0:
		ultima_dir = Vector2(ix, 0)
		velocity.x = move_toward(velocity.x, ix * velocidad, 1350.0 * delta)
		if sprite:
			sprite.flip_h = ix < 0
			if sprite.sprite_frames and sprite.sprite_frames.has_animation("walk"):
				sprite.play("walk")
			else:
				sprite.play("default")
	else:
		velocity.x = move_toward(velocity.x, 0.0, 1350.0 * delta)
		if sprite:
			if sprite.sprite_frames and sprite.sprite_frames.has_animation("idle"):
				sprite.play("idle")
			else:
				sprite.stop()
				sprite.frame = 0

	if pivote_arma and not golpeando:
		pivote_arma.rotation = 0.0
		pivote_arma.position = Vector2(15 if ultima_dir.x >= 0 else -15, 2)
		anim_arma.position = Vector2.ZERO
		anim_arma.rotation = 0.0
		anim_arma.flip_h = ultima_dir.x < 0
		anim_arma.modulate = Color(1.4, 1.2, 0.4) if tiene_reliquia else Color.WHITE

	move_and_slide()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_W, KEY_UP, KEY_SPACE] and not is_on_floor() and saltos_restantes > 0:
			velocity.y = FUERZA_SALTO * 0.88
			saltos_restantes -= 1
			_generar_chispas(global_position + Vector2(0, 8), Color("#e0aaff"), 4)
		elif event.keycode in [KEY_J, KEY_Z, KEY_K, KEY_ENTER]:
			if cooldown_espada <= 0.0:
				atacar(false)
		elif event.keycode in [KEY_E, KEY_X]:
			usar_cincel()

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if cooldown_espada <= 0.0:
			atacar(true)

func atacar(usar_mouse: bool = false) -> void:
	cooldown_espada = 0.24
	golpeando = true
	var dir_ataque: Vector2 = ultima_dir
	if usar_mouse:
		var m: Vector2 = (get_global_mouse_position() - global_position).normalized()
		if m != Vector2.ZERO:
			dir_ataque = m

	pivote_arma.position = Vector2.ZERO
	pivote_arma.rotation = dir_ataque.angle()
	anim_arma.position = Vector2(18, 0)
	anim_arma.rotation = PI * 0.5
	anim_arma.flip_h = dir_ataque.x < 0
	var esc: float = 1.0 + (nivel_espada - 1) * 0.14 + (0.15 if tiene_reliquia else 0.0)
	anim_arma.scale = Vector2(esc, esc)
	anim_arma.modulate = Color(1.5, 1.3, 0.4) if tiene_reliquia else Color.WHITE
	anim_arma.play("golpe")

	var juego: Node = get_parent()
	if juego and juego.has_method("reproducir_tono"):
		juego.reproducir_tono(310.0, 0.07, 0.18)

	get_tree().create_timer(0.20).timeout.connect(func() -> void:
		golpeando = false
		if is_instance_valid(anim_arma):
			anim_arma.play("default")
	)

	var dano_total: int = dano_espada + (1 if tiene_reliquia else 0)
	var impacto: bool = false

	for enemigo in get_tree().get_nodes_in_group("enemigos"):
		if not is_instance_valid(enemigo):
			continue
		var diff: Vector2 = enemigo.global_position - global_position
		if diff.length() <= alcance_espada and diff.normalized().dot(dir_ataque) > -0.25:
			enemigo.recibir_dano(dano_total, dir_ataque * 95.0)
			_mostrar_texto_flotante(enemigo.global_position + Vector2(0, -14), "-%d" % dano_total, Color("#ffd166") if tiene_reliquia else Color("#ff4d6d"))
			_generar_chispas(enemigo.global_position, Color("#ffd166") if tiene_reliquia else Color("#ff4d6d"), 7)
			impacto = true

	for caja in get_tree().get_nodes_in_group("cajas"):
		if is_instance_valid(caja) and caja.global_position.distance_to(global_position) <= alcance_espada:
			if juego and juego.has_method("romper_caja"):
				juego.romper_caja(caja)
			_generar_chispas(caja.global_position, Color("#d4a373"), 6)
			impacto = true

	if impacto:
		sacudir_camara(0.11, 2.2)

	if tiene_cincel:
		usar_cincel()

func usar_cincel() -> void:
	if not tiene_cincel:
		return
	var juego: Node = get_parent()
	for muro in get_tree().get_nodes_in_group("muros_agrietados"):
		if is_instance_valid(muro) and muro.global_position.distance_to(global_position) <= alcance_espada + 10.0:
			if juego and juego.has_method("romper_muro_agrietado"):
				juego.romper_muro_agrietado(muro)
			sacudir_camara(0.14, 2.8)

func recibir_dano(cantidad: int) -> void:
	# 2. Escudo de Poncho / Parry con [Shift]
	if ventana_parry > 0.0:
		ventana_parry = 0.0
		invulnerable = 0.65
		monedas += 1
		sacudir_camara(0.14, 2.6)
		_mostrar_texto_flotante(global_position + Vector2(0, -18), "¡PARRY! +1", Color("#4cc9f0"))
		_generar_chispas(global_position, Color("#4cc9f0"), 12)
		var juego_p: Node = get_parent()
		if juego_p and juego_p.has_method("reproducir_tono"):
			juego_p.reproducir_tono(760.0, 0.12, 0.25)
		if juego_p and juego_p.has_method("actualizar_hud"):
			juego_p.actualizar_hud()
		# Empuja hacia atras a los enemigos cercanos
		for enemigo in get_tree().get_nodes_in_group("enemigos"):
			if is_instance_valid(enemigo) and enemigo.global_position.distance_to(global_position) <= 65.0:
				var dir_emp: Vector2 = (enemigo.global_position - global_position).normalized()
				if dir_emp == Vector2.ZERO:
					dir_emp = ultima_dir
				enemigo.recibir_dano(0, dir_emp * 180.0)
		return

	if invulnerable > 0.0:
		return
	vida = max(0, vida - cantidad)
	# 4. Mayor invulnerabilidad tras recibir golpe (1.25s)
	invulnerable = 1.25
	sacudir_camara(0.18, 3.5)
	_mostrar_texto_flotante(global_position + Vector2(0, -16), "-%d" % cantidad, Color("#ff4d6d"))
	_generar_chispas(global_position, Color("#ff2a55"), 8)
	var juego: Node = get_parent()
	if juego and juego.has_method("actualizar_hud"):
		juego.actualizar_hud()
	if vida <= 0 and juego and juego.has_method("game_over"):
		juego.game_over()

func sacudir_camara(duracion: float, intensidad: float) -> void:
	shake_tiempo = max(shake_tiempo, duracion)
	shake_intensidad = max(shake_intensidad, intensidad)

func _generar_chispas(pos: Vector2, color_chispa: Color, cantidad: int) -> void:
	var padre: Node = get_parent()
	if not padre:
		return
	for i in range(cantidad):
		var p: ColorRect = ColorRect.new()
		p.size = Vector2(3, 3)
		p.position = pos
		p.z_index = 20
		p.color = color_chispa
		padre.add_child(p)
		var destino: Vector2 = pos + Vector2(randf_range(-24, 24), randf_range(-28, 10))
		var tw: Tween = create_tween()
		tw.tween_property(p, "position", destino, 0.24)
		tw.parallel().tween_property(p, "modulate:a", 0.0, 0.24)
		tw.finished.connect(func() -> void:
			if is_instance_valid(p):
				p.queue_free()
		)

func _mostrar_texto_flotante(pos: Vector2, msg: String, color_txt: Color) -> void:
	var padre: Node = get_parent()
	if not padre:
		return
	var lbl: Label = Label.new()
	lbl.text = msg
	lbl.position = pos + Vector2(-12, 0)
	lbl.z_index = 25
	lbl.add_theme_font_size_override("font_size", 10)
	lbl.add_theme_color_override("font_color", color_txt)
	lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl.add_theme_constant_override("outline_size", 2)
	padre.add_child(lbl)
	var tw: Tween = create_tween()
	tw.tween_property(lbl, "position:y", pos.y - 20.0, 0.45)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.45)
	tw.finished.connect(func() -> void:
		if is_instance_valid(lbl):
			lbl.queue_free()
	)
