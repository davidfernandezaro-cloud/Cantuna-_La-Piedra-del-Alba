extends Area2D

var tiempo: float = 0.0
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var jugador: Node2D = get_parent().get_node_or_null("Jugador")

func _ready() -> void:
	if sprite:
		sprite.play("default")

func _process(delta: float) -> void:
	tiempo += delta
	if sprite:
		# Levitación y respiración
		sprite.position.y = sin(tiempo * 3.0) * 4.0
		sprite.scale.y = 1.0 + sin(tiempo * 4.5) * 0.04
		sprite.scale.x = 1.0
		
		# Voltea hacia donde esté Cantuña
		if jugador:
			sprite.flip_h = jugador.global_position.x < global_position.x
