extends Node
## Girdi katmanı: klavye (masaüstü testleri) ve dokunmatik kontrolleri tek yerde toplar.
## Dokunmatik joystick ve tuşlar buraya yazar, oyuncu buradan okur.

var joy := Vector2.ZERO
var _held: Dictionary = {}
var _pressed: Dictionary = {}
var _released: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_add_keys("move_left", [KEY_A, KEY_LEFT])
	_add_keys("move_right", [KEY_D, KEY_RIGHT])
	_add_keys("move_up", [KEY_W, KEY_UP])
	_add_keys("move_down", [KEY_S, KEY_DOWN])
	_add_keys("throw", [KEY_SPACE, KEY_J])
	_add_keys("dash", [KEY_SHIFT, KEY_K])
	_add_keys("pause", [KEY_ESCAPE, KEY_P])


func _add_keys(action: String, keys: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	for a in ["throw", "dash", "pause"]:
		if event.is_action_pressed(a, false):
			press(a)
		elif event.is_action_released(a):
			release(a)


func press(a: String) -> void:
	if not _held.get(a, false):
		_held[a] = true
		_pressed[a] = true


func release(a: String) -> void:
	if _held.get(a, false):
		_held[a] = false
		_released[a] = true


func held(a: String) -> bool:
	return _held.get(a, false)


## Bu tuşa basıldıysa true döner ve basışı tüketir.
func take_pressed(a: String) -> bool:
	var v: bool = _pressed.get(a, false)
	_pressed[a] = false
	return v


func take_released(a: String) -> bool:
	var v: bool = _released.get(a, false)
	_released[a] = false
	return v


func move() -> Vector2:
	var k := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	return (k + joy).limit_length(1.0)


func reset() -> void:
	joy = Vector2.ZERO
	_held.clear()
	_pressed.clear()
	_released.clear()
