class_name SchoolProp
extends StaticBody3D
## Okulun içinde kartopuyla vurulabilen eşya: dolap, piyano, ksilofon, davul,
## boya kovası, kitaplık, küre, kakao makinesi, basket potası...
## Vurulunca ne olacağına harita (SchoolInterior) karar verir.

var kind := ""
var used := false
var cooldown := 0.0
var aim_h := 1.0
## Canlandırılan görsel kısım (kapak, küre, kova...)
var visual: Node3D
var data: Dictionary = {}


func setup(k: String, pos: Vector3, size: Vector3, aim_height: float, rot_y_deg := 0.0) -> SchoolProp:
	kind = k
	position = pos
	rotation_degrees.y = rot_y_deg
	collision_layer = B.LAYER_WORLD
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.position.y = size.y * 0.5
	add_child(cs)
	aim_h = aim_height
	visual = Node3D.new()
	add_child(visual)
	return self


func is_targetable() -> bool:
	return not used and cooldown <= 0.0


func aim_point() -> Vector3:
	return global_position + Vector3(0, aim_h, 0)


func get_velocity_h() -> Vector3:
	return Vector3.ZERO


func _process(delta: float) -> void:
	if cooldown > 0.0:
		cooldown -= delta
