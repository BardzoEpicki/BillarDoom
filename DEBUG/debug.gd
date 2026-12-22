class_name Debug
extends RefCounted

static var debug_mode: bool = true ## jedyny przełącznik debugowania w całej grze

static func info(...args: Array) -> void: ## argumenty jak w print
	if not debug_mode: return # debug wyłączony → nic nie wypisujemy
	var line: String = ""
	for arg: Variant in args: # arg może być dowolnego typu
		line += str(arg) # zamiana na tekst i doklejenie do linii
	print(line)
