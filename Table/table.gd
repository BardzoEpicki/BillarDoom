extends Node2D

# Przełącznik komunikatów diagnostycznych (debug_mode = tryb debugowania)
var debug_mode: bool = Debug.debug_mode
@export var report_interval: float = 3.0 ## co ile sekund wypisywać (s)
var report_timer: float = 0.0 ## czas od ostatniego wypisania (s)

# Węzły sceny
	# @onready przypisuje wartość dopiero wtedy, gdy węzły-dzieci już istnieją
@onready var felt: ColorRect = $Felt
@onready var balls_root: Node2D = $Balls
@onready var cue: Cue = $Cue
@onready var pockets_root: Node2D = $Pockets

# Obiekty 
const BALL_SCENE: PackedScene = preload("res://Ball/ball.tscn") ## opis drzewa ball.tscn (PackedScene = spakowany szablon sceny)
const POCKET_SCENE: PackedScene = preload("res://Pocket/pocket.tscn") ## opis drzewa pocket.tscn
var field_points: PackedVector2Array ## granice stołu jako wielokąt
	# Bili
@export var ball_count: int = 3
var balls: Array[Ball] = []
	# Kij
var cue_ball: Ball ## Ustalimy, że biała kula to pierwsza na liście balls[0]
	# Łuzy
var pockets: Array[Pocket] = []
		# Optymizacja
var field_without_pockets_points: PackedVector2Array ## sprawdzamy jeżeli bila poza → jest sens sprawdzić łuzy w cyklu

# Gameplay
var current_score: int = 0
@onready var score_label: Label = $CanvasLayer/score
@export var goal_score: int = 7 ## ile punktów trzeba do wygranej
@onready var win_screen: ColorRect = $CanvasLayer/WinScreen

# Fizyka
@export var power_multiplier: float = 5.0 ## mnożnik siły: naciągnięcie (px) → prędkość (px/s) — jednostka: 1/s
@export var wall_restitution: float = 0.9 ## ile prędkości zostaje po odbiciu od ściany
@export var ball_restitution: float = 0.95 ## jak mocno tracą impuls przy zderzeniu
# Godot na sekunde wykonuje physics_ticks_per_second wywołań, a jeden krok równy delta 
func _physics_process(delta: float) -> void:
	if debug_mode: report_timer += delta
	
	if current_score >= goal_score: _show_win()
	
	for ball: Ball in balls:
		ball.step(delta)
		
	# każda para raz (i < j), pomijamy parę, gdy obie stoją
	for i: int in range(balls.size()):
		for j: int in range(i + 1, balls.size()):
			if balls[i].pocketed or balls[j].pocketed: continue # wbita bila nie zderza się
			if not balls[i].is_moving() and not balls[j].is_moving(): continue
			CollisionMath.collide_balls(balls[i], balls[j], ball_restitution)
		
	for ball: Ball in balls:
		if ball.is_moving() and not (Geometry2D.is_point_in_polygon(ball.position, field_without_pockets_points)): # jeżeli poruszająca bila znajduje poza tym prostokątem → może trafić do łuzy
			for pocket: Pocket in pockets: # bila może być w łuzie, sprawdźmy każdą
				if CollisionMath.is_ball_in_pocket(ball, pocket):
					if ball == cue_ball: 
						_reset_cue_ball()
					else:
						current_score += ball.pocket()
						Debug.info("➕ bila: ", ball.color.to_html(false), " trafiła do łuzy → +", ball.value, " points")
					update_score()
					break
					
		CollisionMath.bounce_off_polygon(ball, field_points, wall_restitution) 	# ściany po kulach, żeby korekta pozycji od ściany była ostatnia
	
	if !cue.can_aim and _are_all_stopped(): 
		cue.visible = true
		cue.can_aim = true
		_attach_cue()
	
	# pokazuje jak vector poruszających bil zmienia się przy zdarzeniu
	if debug_mode and report_timer >= report_interval:
		report_timer = 0.0 ## bez resetu raport poszedłby w każdym ticku po pierwszej sekundzie
		if not cue.can_aim: ## mierzymy tylko wtedy, gdy kij jest zablokowany
			for ball: Ball in balls:
				if ball.is_moving():
					print("w ruchu bila: ", ball.color.to_html(false), " |v|=", round(ball.velocity.length()*100)/100)

# temp
var colors: Array[Color] = [Color.WHITE, Color.RED, Color.YELLOW]
var balls_pos: Array[Vector2] = [Vector2(500, 300), Vector2(200, 100), Vector2(500, 400)]
var balls_cost: Array[int] = [10, 2, 5]
# temp

func _ready() -> void:
	# pola	
	var field: Rect2 = felt.get_rect() ## podpowiedzi o granicach stołu → pobieramy prostokąt sukna; dostępne pola: position i size (kopia)
	field_points = PackedVector2Array([ # tylko dla prostokąta
		field.position,
		Vector2(field.end.x, field.position.y),
		field.end,
		Vector2(field.position.x, field.end.y)
	])
	if Geometry2D.is_polygon_clockwise(field_points): field_points.reverse() # fizyka działa przy założeniu, że kolejność punktów przeciwna do ruchu wskazówek zegara → odwracamy kolejność, jeżeli nie prawda
	if debug_mode:
		var field_ok: bool = CollisionMath.check_polygon_normals(field_points)
		Debug.info("✔ field_points: normalne OK" if field_ok else "❌ field_points: zła kolejność punktów")
	
	# łuzy
	var temp_pocket: Pocket = POCKET_SCENE.instantiate() as Pocket ## tylko po to, żeby dowiedzieć się o radiusie
	var radius: float = temp_pocket.radius
	temp_pocket.free()
		# liczymy pozycji we współrzędnych
	var left: float = field_points[0].x + radius
	var right: float = field_points[2].x - radius
	var top: float = field_points[0].y + radius
	var bottom: float = field_points[2].y - radius
	var center_x: float = (left + right) * 0.5
		# Rozmieszczamy 6 punktów dla łuz na stole
	var positions: Array[Vector2] = [
		Vector2(left, top),
		Vector2(center_x, top),
		Vector2(right, top),
		Vector2(left, bottom),
		Vector2(center_x, bottom),
		Vector2(right, bottom)
	]
	for i in positions.size():
		var pocket: Pocket = POCKET_SCENE.instantiate() as Pocket
		pocket.position = positions[i]
		pockets_root.add_child(pocket)
		pockets.append(pocket)
		# Optymizacja: 
	field_without_pockets_points = PackedVector2Array([
		field_points[0] + Vector2(radius*2, radius*2),
		field_points[1] + Vector2(-radius*2, radius*2),
		field_points[2] + Vector2(-radius*2, -radius*2),
		field_points[3] + Vector2(radius*2, -radius*2)
	])
	
	# bili
	for i: int in range(ball_count):
		var ball: Ball = BALL_SCENE.instantiate() as Ball # otrzymamy drzewo tego węzła z jego opisu
		ball.position = balls_pos[i]
		ball.color = colors[i]
		ball.value = balls_cost[i]
		balls_root.add_child(ball) # dodajemy egzemplarz ball jako dziecko do balls_root
		balls.append(ball) # zapamiętujemy kulę na liście
		
	# kij
	_attach_cue()
	cue.shot_requested.connect(_on_cue_shot_requested) # ustawiamy nadsłuchować signal od kija
	
# Obsługa klawiatury
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_SPACE: # tymczasowo dla testów: reagujemy na wciśnięcie Spacji → biała bila wraca 
		balls[0].position = balls_pos[0]
		balls[0].velocity = Vector2.ZERO
		_attach_cue()

# otrzymujemy dane uderzenej bili i podajemy kijowi
func _attach_cue() -> void: # "_*" → У GDScript це позначка «внутрішнє, поза цим класом не викликати»
	Debug.info("🔥 _attach_cue() REACHED")
	cue_ball = balls[0]
	cue.global_position = cue_ball.global_position # kij spawni się na pozycji białej kuli
	cue.target = cue_ball ## tu przechowuje się tylko referencję na kulę (obiekt Ball) 

# reaguje na zdarzenie signalu
func _on_cue_shot_requested(direction: Vector2, power: float) -> void:
	Debug.info("🏹 strzał: kierunek=", direction, " siła=", round(power*100)/100)
	cue.can_aim = false # wykonaliśmy strzał, więc nie możemy uderzać
	cue.visible = false # chowamy kij
	cue_ball.velocity = direction * power * power_multiplier

func _reset_cue_ball() -> void:
		balls[0].position = balls_pos[0]
		balls[0].velocity = Vector2.ZERO
		Debug.info("✖️ cue ball falled in pocked")

#czy wszystkie bili są spoko
func _are_all_stopped() -> bool:
	for ball in balls:
		if ball.is_moving():
			return false
	return true

func update_score():
	score_label.text = "Score: %d" % current_score

func _show_win() -> void:
	win_screen.visible = true
	get_tree().paused = true # zatrzymuje grę
