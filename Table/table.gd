extends Node2D

# Przełącznik komunikatów diagnostycznych (debug_mode = tryb debugowania)
@export var debug_mode: bool = true
@export var report_interval: float = 1.0 ## co ile sekund wypisywać (s)
var report_timer: float = 0.0 ## czas od ostatniego wypisania (s)
var ticks_count: int = 0 ## ile tików fizyki minęło od ostatniego wypisania

# Węzły sceny
	# @onready przypisuje wartość dopiero wtedy, gdy węzły-dzieci już istnieją
@onready var felt: ColorRect = $Felt
@onready var balls_root: Node2D = $Balls
@onready var cue: Cue = $Cue


# Obiekty 
const BALL_SCENE: PackedScene = preload("res://Ball/ball.tscn") ## opis drzewa ball.tscn (PackedScene = spakowany szablon sceny)
var field: Rect2 ## podpowiedzi o granicach stołu
	# Wszystkie kule na stole
@export var ball_count: int = 3
var balls: Array[Ball] = []
var cue_ball: Ball ## Ustalimy, że biała kula to pierwsza na liście balls[0]

# Fizyka
@export var power_multiplier: float = 5.0 ## mnożnik siły: naciągnięcie (px) → prędkość (px/s) — jednostka: 1/s
@export var wall_restitution: float = 0.9 ## ile prędkości zostaje po odbiciu od ściany
@export var ball_restitution: float = 0.95 ## ile zostaje po zderzeniu kul
# Godot na sekunde wykonuje physics_ticks_per_second wywołań, a jeden krok równy delta 
func _physics_process(delta: float) -> void:
	for ball: Ball in balls:
		ball.step(delta)
		
	# każda para raz (i < j), pomijamy parę, gdy obie stoją
	for i: int in range(balls.size()):
		for j: int in range(i + 1, balls.size()):
			if not balls[i].is_moving() and not balls[j].is_moving(): continue
			CollisionMath.collide_balls(balls[i], balls[j], ball_restitution)
		
	# ściany po kulach, żeby korekta pozycji od ściany była ostatnia
	for ball: Ball in balls:
		CollisionMath.bounce_off_rect(ball, field, wall_restitution)
	
	if !cue.can_aim and _all_stopped(): 
		cue.visible = true
		cue.can_aim = true
		_attach_cue()
		
	if debug_mode:
		ticks_count += 1 # ile tików minęło od ostatniego raportu
		report_timer += delta
		if report_timer >= report_interval:
			pass

# temp
var colors: Array[Color] = [Color.WHITE, Color.RED, Color.YELLOW]
var balls_pos: Array[Vector2] = [Vector2(100, 100), Vector2(200, 200), Vector2(500, 312)]
# temp

func _ready() -> void:
	if debug_mode: print("🔥 _ready() REACHED")
	field = felt.get_rect() # pobieramy prostokąt sukna; dostępne pola: position i size (kopia)
	for i: int in range(ball_count):
		var ball: Ball = BALL_SCENE.instantiate() as Ball # otrzymamy drzewo tego węzła z jego opisu
		ball.position = balls_pos[i]
		ball.color = colors[i]
		balls_root.add_child(ball) # dodajemy egzemplarz ball jako dziecko do balls_root
		balls.append(ball) # zapamiętujemy kulę na liście
	_attach_cue()
	cue.shot_requested.connect(_on_cue_shot_requested) # ustawiamy nadsłuchować signal od kija

# Obsługa klawiatury
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_SPACE: # OK: reagujemy na wciśnięcie Spacji → biała bila wraca  
		balls[0].position = balls_pos[0]
		balls[0].velocity = Vector2.ZERO
		_attach_cue()

# otrzymujemy dane uderzenej bili i podajemy kijowi
func _attach_cue() -> void: # "_*" → У GDScript це позначка «внутрішнє, поза цим класом не викликати»
	if debug_mode: print("🔥 _attach_cue() REACHED")
	cue_ball = balls[0]
	cue.global_position = cue_ball.global_position # kij spawni się na pozycji białej kuli
	cue.target = cue_ball ## tu przechowuje tylko referencję na kulę (obiekt Ball) 

# reaguje na zdarzenie signalu
func _on_cue_shot_requested(direction: Vector2, power: float) -> void:
	if debug_mode: print("strzał: kierunek=", direction, " siła=", round(power*100)/100)
	cue.can_aim = false # wykonaliśmy strzał, więc nie możemy uderzać
	cue.visible = false # chowamy kij
	cue_ball.velocity = direction * power * power_multiplier

func _all_stopped() -> bool:
	for ball in balls:
		if ball.is_moving():
			return false
	return true
