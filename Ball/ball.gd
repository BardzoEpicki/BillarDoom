class_name Ball
extends Node2D

# Redagowane
@export var radius: float = 16.0
@export var color: Color = Color.WHITE
@export var damping: float = 1.2  ## współczynnik hamowania
@export var min_velocity: float = 5 ## minimalna szybkość do zatrymania

var velocity: Vector2 = Vector2.ZERO ## prędkośc bili

func step(dt) -> void: ## liczy odłegłość pokonaną za jeden krok
	velocity *= (1 - damping*dt) # przesunięcie 
	position += velocity*dt
	if velocity.length() <= min_velocity: velocity = Vector2.ZERO

func is_moving() -> bool:
	return velocity != Vector2.ZERO
	
func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, color)
