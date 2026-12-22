class_name Cue
extends Node2D

var debug_mode: bool = Debug.debug_mode

# Zmienne wewnętrznie-wykorzystywane
var target: Ball ## Kula, w którą celuje kij (target = cel), Table → ustawia ją
signal shot_requested(direction: Vector2, power: float) # kij poinformuje, że gracz wykonał strzał

# Globalne stany
var can_aim: bool = true ## czy wolno celować; później ustawia Table (can_aim = można celować)
var is_aiming: bool = false ## trzyma naciągnięcie, dopóki gracz trzyma Left Mouse Button
var start_pull: Vector2 ## zapamiętujemy naciągniecie
	# ograniczenie naciągnięcia
@export var min_pull: float = 10.0
@export var max_pull: float = 200.0

# Obsługa klawiatury
func _unhandled_input(event: InputEvent) -> void:
		if event is InputEventMouseButton: # gracz nacisnął LPM
			_handle_left_click(event)
		if event is InputEventMouse: # przycisk ORAZ ruch myszy
			queue_redraw()

func _handle_left_click(event: InputEventMouseButton) -> void: ## lewy przycisk myszy
	if event.pressed and _is_cursor_on_cue_target(): # bo pressed również dotyczy koła oraz PPM
		is_aiming = true
		start_pull = get_global_mouse_position()
		return
	if not is_aiming: return
	
	is_aiming = false
	var pull: Vector2 = _current_pull()
	var power: float = pull.length()
	if power <= min_pull: return # gracz skasował strzał
	var direction: Vector2 = -pull / pull.length() # uderzamy w stronę przeciwną od naciągnięcia 
	shot_requested.emit(direction, power)

func _is_cursor_on_cue_target() -> bool:
	var distance: float = (target.global_position - get_global_mouse_position()).length()
	Debug.info("can't aim" if !self.can_aim else 
		("cursor is " + ("on" if distance <= target.radius else "not on") + " ball"))
	return (distance <= target.radius) and can_aim

func _current_pull() -> Vector2:
	return (get_global_mouse_position() - start_pull).limit_length(max_pull)
	
func _draw() -> void:
	if not is_aiming: return
	var pull: Vector2 = _current_pull()
	if pull.length() <= min_pull: return
	
	# _draw rysuje we współrzędnych kija, nie ekranu
	var direction: Vector2 = -pull.normalized()
	var start: Vector2 = to_local(target.global_position + direction * target.radius)
	var tip: Vector2 = to_local(target.global_position + direction * (target.radius + pull.length()))
	var back: Vector2 = (start - tip).normalized() * 14.0 # ramię grotu

	draw_line(start, tip, Color.WHITE, 2.0)
	draw_line(tip, tip + back.rotated(0.5), Color.WHITE, 2.0)
	draw_line(tip, tip + back.rotated(-0.5), Color.WHITE, 2.0)
