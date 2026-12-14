extends Node2D

func _ready() -> void:
	# Fondo cielo nocturno quiteno
	var cielo: ColorRect = ColorRect.new()
	cielo.size = Vector2(640, 360)
	cielo.color = Color("#0d1321")
	add_child(cielo)


	# Luna llena
	var luna: Polygon2D = Polygon2D.new()
	var pts: PackedVector2Array = PackedVector2Array()
	for a in range(24):
		var ang: float = a * TAU / 24.0
		pts.append(Vector2(520, 72) + Vector2(cos(ang), sin(ang)) * 28.0)
	luna.polygon = pts
	luna.color = Color("#fff3b0")
	add_child(luna)

	# Silueta del Volcan Pichincha
	var volcan: Polygon2D = Polygon2D.new()
	volcan.polygon = PackedVector2Array([
		Vector2(0, 360), Vector2(0, 225), Vector2(210, 115),
		Vector2(280, 128), Vector2(340, 110), Vector2(540, 215),
		Vector2(640, 195), Vector2(640, 360)
	])
	volcan.color = Color("#1d2d44")
	add_child(volcan)

	# Suelo del Atrio
	var suelo: ColorRect = ColorRect.new()
	suelo.position = Vector2(0, 285)
	suelo.size = Vector2(640, 75)
	suelo.color = Color("#241e19")
	add_child(suelo)

	# Silueta Iglesia de San Francisco a la derecha
	var fachada: ColorRect = ColorRect.new()
	fachada.position = Vector2(465, 210)
	fachada.size = Vector2(120, 75)
	fachada.color = Color("#3e352d")
	add_child(fachada)

	for tx in [471.0, 557.0]:
		var torre: ColorRect = ColorRect.new()
		torre.position = Vector2(tx, 170)
		torre.size = Vector2(22, 115)
		torre.color = Color("#54473b")
		add_child(torre)

		var cupula: Polygon2D = Polygon2D.new()
		cupula.polygon = PackedVector2Array([Vector2(tx, 170), Vector2(tx + 11, 152), Vector2(tx + 22, 170)])
		cupula.color = Color("#c89d66")
		add_child(cupula)

	# Titulo principal
	var titulo: Label = Label.new()
	titulo.text = "CANTUÑA"
	titulo.position = Vector2(42, 34)
	titulo.add_theme_font_size_override("font_size", 36)
	titulo.add_theme_color_override("font_color", Color("#ffd166"))
	titulo.add_theme_color_override("font_outline_color", Color.BLACK)
	titulo.add_theme_constant_override("outline_size", 5)
	add_child(titulo)

	var subtitulo: Label = Label.new()
	subtitulo.text = "LA PIEDRA DEL ALBA · LEYENDA QUITEÑA"
	subtitulo.position = Vector2(44, 78)
	subtitulo.add_theme_font_size_override("font_size", 12)
	subtitulo.add_theme_color_override("font_color", Color("#f1faee"))
	subtitulo.add_theme_color_override("font_outline_color", Color.BLACK)
	subtitulo.add_theme_constant_override("outline_size", 3)
	add_child(subtitulo)

	# Panel de controles
	var panel_ctrl: Panel = Panel.new()
	panel_ctrl.position = Vector2(42, 110)
	panel_ctrl.size = Vector2(315, 96)
	var est: StyleBoxFlat = StyleBoxFlat.new()
	est.bg_color = Color(0.05, 0.06, 0.10, 0.88)
	est.border_color = Color("#c8a96e")
	est.set_border_width_all(2)
	est.set_corner_radius_all(4)
	panel_ctrl.add_theme_stylebox_override("panel", est)
	add_child(panel_ctrl)

	var lbl_ctrl: Label = Label.new()
	lbl_ctrl.position = Vector2(12, 8)
	lbl_ctrl.size = Vector2(292, 80)
	lbl_ctrl.add_theme_font_size_override("font_size", 10)
	lbl_ctrl.add_theme_color_override("font_color", Color("#a8dadc"))
	lbl_ctrl.text = (
		"CONTROLES:\n"
		+ "• [A / D] o Flechas: Moverse\n"
		+ "• [Espacio / W]: Saltar (x2 Doble salto)\n"
		+ "• [J / Z / Clic Izq.]: Atacar con espada\n"
		+ "• [Shift]: Esquivar | [E]: Portal | [Q]: Tirar oro | [M]: Música"
	)
	panel_ctrl.add_child(lbl_ctrl)

	# Boton JUGAR
	var btn_jugar: Button = Button.new()
	btn_jugar.text = "▶  INICIAR LEYENDA"
	btn_jugar.position = Vector2(42, 222)
	btn_jugar.size = Vector2(200, 38)
	btn_jugar.add_theme_font_size_override("font_size", 13)
	btn_jugar.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://scenes/atrio_san_francisco.tscn")
	)
	add_child(btn_jugar)

	var pie: Label = Label.new()
	pie.text = "PyWeekend · ESPOL · FIEC"
	pie.position = Vector2(42, 326)
	pie.add_theme_font_size_override("font_size", 9)
	pie.add_theme_color_override("font_color", Color("#adb5bd"))
	add_child(pie)

	var lbl_creditos: Label = Label.new()
	lbl_creditos.text = "Música: \"Visions\" por ColdOneK (CC-BY 4.0) y \"Dark Rising\" (OpenGameArt.org)"
	lbl_creditos.position = Vector2(12, 340)
	lbl_creditos.add_theme_font_size_override("font_size", 9)
	lbl_creditos.modulate = Color(0.75, 0.75, 0.85, 0.85)
	add_child(lbl_creditos)
