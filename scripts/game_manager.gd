extends Node

# --- LA MOCHILA DE CANTUÑA (Nunca se borra al cambiar de escenario) ---
var vida_max: int = 5
var vida: int = 5
var monedas: int = 0
var dano_espada: int = 1
var alcance_espada: float = 40.0
var nivel_espada: int = 1
var tiene_cincel: bool = false

# --- PROGRESO DE LA HISTORIA ---
var ruta_elegida: String = "" # Guardará "sigilo" o "combate"
var tiene_agua_bendita: bool = false
var piedra_grabada_lista: bool = false

# --- LIBRETA DE DIALOGOS ---
var dialogos: Dictionary = {}

func _ready() -> void:
	cargar_dialogos()

func cargar_dialogos() -> void:
	if FileAccess.file_exists("res://data/dialogos.json"):
		var archivo = FileAccess.open("res://data/dialogos.json", FileAccess.READ)
		var texto_json = archivo.get_as_text()
		var resultado = JSON.parse_string(texto_json)
		if resultado is Dictionary:
			dialogos = resultado

func obtener_texto(id_dialogo: String) -> String:
	if dialogos.has(id_dialogo):
		return dialogos[id_dialogo]["texto"]
	return "Texto no encontrado: " + id_dialogo

func reiniciar_todo() -> void:
	vida_max = 5
	vida = 5
	monedas = 0
	dano_espada = 1
	alcance_espada = 40.0
	nivel_espada = 1
	tiene_cincel = false
	ruta_elegida = ""
	tiene_agua_bendita = false
	piedra_grabada_lista = false
