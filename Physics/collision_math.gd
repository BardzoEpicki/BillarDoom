class_name CollisionMath
extends RefCounted # Lekka klasa bazowa:
# → obiekt istnieje, dopóki istnieje do niego referencja
# → skrypt udostępnia tylko funkcje static, więc nie wymaga tworzenia instancji
# → bez extends GDScript domyślnie dziedziczy po RefCounted

static var debug_mode: bool = Debug.debug_mode # nie ma przecipionej sceny → static

# Restitution — współczynnik sprężystości
static func bounce_off_polygon(ball: Ball, dots: PackedVector2Array, restitution: float) -> void:
	for i: int in range(dots.size()):
		var a: Vector2 = dots[i]
		var b: Vector2 = dots[(i + 1) % dots.size()] # % → dla ściany między [n] oraz [0]
		var d: Vector2 = (b-a).normalized() ## d = direction → wersor wzdłuż ściany
		var n: Vector2 = Vector2(-d.y, d.x) ## normal → kierunek w skali jednostkowej (obrót o 90 stopni przeciwnie do ruchu wskazówek zegara)
		var dist: float = (ball.position - a).dot(n) ## projekcja wektora a→ball na kierunek normalnej n
		var depth: float = ball.radius - dist ## jak w daleko (dodatnia wartość) bila ściany jest
		if depth <= 0.0: continue # spoko → bila nie jest w tej ściane
		if ball.velocity.dot(n) < 0.0:
			var v_before: Vector2 = ball.velocity ## zapamiętujemy "przed" — po zmianie starej wartości już nie ma
			ball.position += n*depth*(1.0 + restitution) # lustro pozycji → odbicie
			ball.velocity -= n*ball.velocity.dot(n)*(1+restitution) # dot(n) → ile prędkości idzie w ścianę (liczba) * n → ta część jako wektor * (1 + e) → wygaś i zawróć ze stratą
			Debug.info("ściana ", i, " | ", ball.color, " | depth=", round(depth*100)/100, " | v: ", v_before, " → ", ball.velocity)

# zdarzenie dwóch kul o równych masach
static func collide_balls(a: Ball, b: Ball, restitution: float) -> void:
	# czy dotknęli
	var delta: Vector2 = b.position - a.position
	var dist: float = delta.length()
	var min_dist: float = a.radius + b.radius
	if dist >= min_dist or dist == 0.0: return # brak kontaktu, dist == 0 chroni przed dzieleniem przez zero
	
	# rozsuwamy pozycji kul na pół nakładania wzdłuż osi łączącej ich środki
	var normal: Vector2 = delta / dist # wersor od środka a do środka b
	var overlap: float = min_dist - dist
	a.position -= normal * overlap * 0.5
	b.position += normal * overlap * 0.5
	
	# rozsuwamy prędkości
	var approach: float = (a.velocity - b.velocity).dot(normal)
	if approach <= 0.0: return # już się oddalają, nie dodajemy impulsu drugi raz
	var impulse: float = approach * (1.0 + restitution) * 0.5 # 0.5 bo masy równe
	a.velocity -= normal * impulse
	b.velocity += normal * impulse # składowa styczna do normalnej nie zmienia się
	
# czy center bili w зоні łuzy
static func is_ball_in_pocket(ball: Ball, pocket: Pocket) -> bool:
	var delta: Vector2 = ball.position - pocket.position
	var dist: float = delta.length()
	if dist <= pocket.radius:
		return true
	return false

static func check_polygon_normals(dots: PackedVector2Array) -> bool: ## Debug: czy normalne wszystkich boków wskazują do wnętrza (tylko wielokąty wypukłe)
	if dots.size() < 3:
		print("❌ wielokąt ma < 3 punktów")
		return false
	var center: Vector2 = Vector2.ZERO
	for p: Vector2 in dots:
		center += p
	center /= float(dots.size()) ## średnia wierzchołków — dla wypukłego leży wewnątrz
	var ok: bool = true
	for i: int in range(dots.size()):
		var a: Vector2 = dots[i]
		var b: Vector2 = dots[(i + 1) % dots.size()]
		var d: Vector2 = (b - a).normalized()
		var n: Vector2 = Vector2(-d.y, d.x) ## ta sama formuła, co w bounce_off_polygon
		if (center - a).dot(n) <= 0.0: ## wzorzec: środek musi być "przed" ścianą
			print("❌ bok ", i, ": normalna wskazuje na zewnątrz")
			ok = false
	return ok
