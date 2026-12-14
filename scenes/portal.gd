extends Area2D

@export_file("*.tscn") var escena_destino: String = ""
@export var nombre_destino: String = "Siguiente Zona"

var jugador_cerca: bool = false
var aviso: Label

func _ready() -> void:
	body_entered.connect(_al_entrar)
	body_exited.connect(_al_salir)

	aviso = Label.new()
	aviso.text = "[E] " + nombre_destino
	aviso.position = Vector2(-45, -38)
	aviso.add_theme_font_size_override("font_size", 8)
	aviso.add_theme_color_override("font_color", Color("#ffd166"))
	aviso.add_theme_color_override("font_outline_color", Color.BLACK)
	aviso.add_theme_constant_override("outline_size", 2)
	aviso.visible = false
	add_child(aviso)

func _al_entrar(body: Node2D) -> void:
	if body.is_in_group("jugador"):
		jugador_cerca = true
		aviso.visible = true

func _al_salir(body: Node2D) -> void:
	if body.is_in_group("jugador"):
		jugador_cerca = false
		aviso.visible = false

func _input(event: InputEvent) -> void:
	if jugador_cerca and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_E, KEY_F, KEY_ENTER]:
			if escena_destino != "":
				get_viewport().set_input_as_handled()
				get_tree().call_deferred("change_scene_to_file", escena_destino)
