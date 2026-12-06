extends CharacterBody2D

const GRAVEDAD: float = 920.0
const FUERZA_SALTO: float = -310.0

var velocidad: float = 148.0
var vida_max: int = 5
var vida: int = 5
var monedas: int = 0
var dano_espada: int = 1
var alcance_espada: float = 40.0
var nivel_espada: int = 1
var tiene_cincel: bool = false

var ultima_dir: Vector2 = Vector2.RIGHT
var cooldown_espada: float = 0.0
var cooldown_dash: float = 0.0
var invulnerable: float = 0.0
var golpeando: bool = false
var saltos_restantes: int = 2

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var pivote_arma: Node2D = $PivotePala
@onready var anim_arma: AnimatedSprite2D = $PivotePala/AnimacionEspada
@onready var colision: CollisionShape2D = $CollisionShape2D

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

	if sprite:
		sprite.play("default")
	if anim_arma:
		anim_arma.play("default")

func _physics_process(delta: float) -> void:
	cooldown_espada = max(0.0, cooldown_espada - delta)
	cooldown_dash = max(0.0, cooldown_dash - delta)
	invulnerable = max(0.0, invulnerable - delta)
	modulate.a = 0.45 if invulnerable > 0.0 else 1.0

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

	if Input.is_key_pressed(KEY_SHIFT) and cooldown_dash <= 0.0 and ix != 0.0:
		cooldown_dash = 0.85
		invulnerable = 0.25
		velocity.x = ix * velocidad * 2.35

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

	move_and_slide()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_W, KEY_UP, KEY_SPACE] and not is_on_floor() and saltos_restantes > 0:
			velocity.y = FUERZA_SALTO * 0.88
			saltos_restantes -= 1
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
	var esc: float = 1.0 + (nivel_espada - 1) * 0.14
	anim_arma.scale = Vector2(esc, esc)
	anim_arma.play("golpe")

	var juego: Node = get_parent()
	if juego and juego.has_method("reproducir_tono"):
		juego.reproducir_tono(310.0, 0.07, 0.18)

	get_tree().create_timer(0.20).timeout.connect(func() -> void:
		golpeando = false
		if is_instance_valid(anim_arma):
			anim_arma.play("default")
	)

	for enemigo in get_tree().get_nodes_in_group("enemigos"):
		if not is_instance_valid(enemigo):
			continue
		var diff: Vector2 = enemigo.global_position - global_position
		if diff.length() <= alcance_espada and diff.normalized().dot(dir_ataque) > -0.25:
			enemigo.recibir_dano(dano_espada, dir_ataque * 95.0)

	for caja in get_tree().get_nodes_in_group("cajas"):
		if is_instance_valid(caja) and caja.global_position.distance_to(global_position) <= alcance_espada:
			if juego and juego.has_method("romper_caja"):
				juego.romper_caja(caja)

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

func recibir_dano(cantidad: int) -> void:
	if invulnerable > 0.0:
		return
	vida = max(0, vida - cantidad)
	invulnerable = 0.8
	var juego: Node = get_parent()
	if juego and juego.has_method("actualizar_hud"):
		juego.actualizar_hud()
	if vida <= 0 and juego and juego.has_method("game_over"):
		juego.game_over()
