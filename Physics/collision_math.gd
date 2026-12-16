class_name CollisionMath
extends RefCounted

# C1: odbicie kuli od prostokątnych ścian (rect = granice sukna)
static func bounce_off_rect(ball: Ball, rect: Rect2, restitution: float) -> void:
	# środek kuli nie może zbliżyć się do ściany bliżej niż radius
	var left: float = rect.position.x + ball.radius
	var right: float = rect.end.x - ball.radius
	var top: float = rect.position.y + ball.radius
	var bottom: float = rect.end.y - ball.radius

	# absf / -absf zamiast zmiany znaku: kula nie "utknie" w ścianie, gdy zostanie wypchnięta o więcej niż jeden tik
	if ball.position.x < left:
		ball.position.x = left # C1.2: wracamy na granicę
		ball.velocity.x = absf(ball.velocity.x) * restitution # C1.3: odbicie tylko składowej x
	elif ball.position.x > right:
		ball.position.x = right
		ball.velocity.x = -absf(ball.velocity.x) * restitution
	if ball.position.y < top:
		ball.position.y = top
		ball.velocity.y = absf(ball.velocity.y) * restitution
	elif ball.position.y > bottom:
		ball.position.y = bottom
		ball.velocity.y = -absf(ball.velocity.y) * restitution

# D1-D3: zderzenie dwóch kul o równych masach
static func collide_balls(a: Ball, b: Ball, restitution: float) -> void:
	var delta: Vector2 = b.position - a.position
	var dist: float = delta.length()
	var min_dist: float = a.radius + b.radius
	if dist >= min_dist or dist == 0.0: return # D1: brak kontaktu; dist == 0 chroni przed dzieleniem przez zero

	var normal: Vector2 = delta / dist # wersor od środka a do środka b
	# D2: rozsuwamy nakładanie po połowie na kulę
	var overlap: float = min_dist - dist
	a.position -= normal * overlap * 0.5
	b.position += normal * overlap * 0.5

	# D3: prędkość zbliżania się wzdłuż normalnej (dodatnia = kule jadą na siebie)
	var approach: float = (a.velocity - b.velocity).dot(normal)
	if approach <= 0.0: return # już się oddalają, nie dodajemy impulsu drugi raz
	var impulse: float = approach * (1.0 + restitution) * 0.5 # 0.5 bo masy równe
	a.velocity -= normal * impulse
	b.velocity += normal * impulse # składowa styczna do normalnej nie zmienia się
