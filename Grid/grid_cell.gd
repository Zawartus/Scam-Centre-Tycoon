extends PanelContainer

@export var full := false

# Wspólne style dla kafli. Podgląd nie zmienia zajętości ani zasobów sceny.
enum Hint { CLEAR, VALID, BLOCKED, RANGE, AFFECTED, CAUTION }
const FILLS := ["", "79dc77bc", "eb6161bc", "5186dd77", "73cc87cf", "f7a43ada"]
const LINES := ["", "dbffb2", "ffd9c8", "b6dafece", "ccffdc", "ffeb99"]
static var styles := {}
var normal: StyleBox
var hint := Hint.CLEAR


func show_hint(state: Hint) -> void:
	if state == hint:
		return
	hint = state
	if not normal:
		normal = get_theme_stylebox("panel")
	if state == Hint.CLEAR:
		add_theme_stylebox_override("panel", normal)
		return
	if not styles.has(state):
		var style := normal.duplicate() as StyleBoxFlat
		style.bg_color = Color(FILLS[state])
		style.border_color = Color(LINES[state])
		style.set_border_width_all(1 if state == Hint.RANGE else 3)
		styles[state] = style
	add_theme_stylebox_override("panel", styles[state])
