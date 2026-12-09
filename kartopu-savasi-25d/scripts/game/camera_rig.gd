class_name CameraRig
extends Node3D
## 2.5D takip kamerası: yukarıdan eğik bakar, oyuncuyu yumuşakça izler,
## hareket yönüne biraz önden bakar, darbelerde sarsılır.

var target: Node3D
var offset := Vector3(0, 12.0, 11.5)
var fov := 40.0
var bounds := Rect2(-24, -17, 48, 37)
var cam: Camera3D
var trauma := 0.0
var zoom := 1.0
var _focus := Vector3.ZERO
var _t := 0.0


func _ready() -> void:
	cam = Camera3D.new()
	cam.fov = fov
	cam.near = 0.5
	cam.far = 160.0
	add_child(cam)
	_apply_offset()


func _apply_offset() -> void:
	cam.position = offset * zoom
	cam.rotation.x = -atan2(offset.y, offset.z)


func snap() -> void:
	if target:
		_focus = _desired()
		global_position = _focus


func _desired() -> Vector3:
	var p := target.global_position
	if target.has_method("get_velocity_h"):
		p += target.get_velocity_h() * 0.35
	p.x = clampf(p.x, bounds.position.x, bounds.end.x)
	p.z = clampf(p.z, bounds.position.y, bounds.end.y)
	p.y = 0
	return p


func add_trauma(a: float) -> void:
	trauma = minf(trauma + a, 1.0)


func _process(delta: float) -> void:
	_t += delta
	if target and is_instance_valid(target):
		_focus = _focus.lerp(_desired(), 1.0 - exp(-5.0 * delta))
	global_position = _focus
	_apply_offset()
	if trauma > 0.0:
		trauma = maxf(trauma - delta * 1.8, 0.0)
		var s := trauma * trauma
		cam.h_offset = (sin(_t * 47.0) + sin(_t * 31.0) * 0.5) * 0.25 * s
		cam.v_offset = (cos(_t * 41.0) + sin(_t * 23.0) * 0.5) * 0.25 * s
	else:
		cam.h_offset = 0.0
		cam.v_offset = 0.0
