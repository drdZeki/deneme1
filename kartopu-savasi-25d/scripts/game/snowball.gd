class_name Snowball
extends Node3D
## Kartopu mermisi: kavisli uçar, yerdeki gölgesi nereye düşeceğini gösterir.
## Duvar/siper/ağaçlara çarpınca dağılır; karakterlere hasar verir.

const GRAVITY := 14.0

var game: Game
var vel := Vector3.ZERO
var from_player := true
var damage := 1
var size := 1.0
var splash_radius := 0.0
var freeze := false
var radius := 0.14
var color := Color("f7fbff")
var _life := 4.0
var _mesh: MeshInstance3D
var _shadow: MeshInstance3D
var _ray := PhysicsRayQueryParameters3D.new()
var _spin := Vector3.ZERO


func setup(g: Game, origin: Vector3, velocity: Vector3, is_player: bool, opts: Dictionary) -> Snowball:
	game = g
	position = origin
	vel = velocity
	from_player = is_player
	damage = opts.get("damage", 1)
	size = opts.get("size", 1.0)
	splash_radius = opts.get("splash", 0.0)
	freeze = opts.get("freeze", false)
	radius = 0.14 * size
	if freeze:
		color = Color("9fe8ff")
	elif not is_player:
		color = Color("eef3ff")
	return self


func _ready() -> void:
	var m := B.mat(color, 0.6, {"rim": 0.5, "emit": 0.35} if freeze else {"rim": 0.5})
	_mesh = B.add(self, B.sphere_mesh(0.14, 12), m, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * size)
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Kartopunun yerdeki gölgesi (top_level: kendi dünya konumunu tutar)
	_shadow = B.blob_shadow(self, 0.55 * size, 0.55)
	_shadow.top_level = true
	_ray.collision_mask = B.LAYER_WORLD
	_spin = Vector3(randf_range(-10, 10), randf_range(-10, 10), 0)
	if not from_player:
		# Düşman toplarının hedef halkası daha belirgin
		_shadow.scale = Vector3.ONE * 1.4


func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	var from := global_position
	vel.y -= GRAVITY * delta
	var to := from + vel * delta
	_mesh.rotation += _spin * delta
	# Statik dünya (siperler, ağaçlar, binalar)
	_ray.from = from
	_ray.to = to
	var hit := get_world_3d().direct_space_state.intersect_ray(_ray)
	if not hit.is_empty():
		var col: Object = hit.collider
		if col is SchoolProp:
			# Okul eşyaları: dolap açılır, piyano çalar, davul gümler...
			game.map.on_prop_hit(col, hit.position, from_player)
		_impact(hit.position, hit.position.y < 0.05)
		return
	global_position = to
	_shadow.global_position = Vector3(to.x, 0.04, to.z)
	var hscale := clampf(1.0 - to.y * 0.08, 0.5, 1.0)
	_shadow.scale = Vector3.ONE * hscale * (1.4 if not from_player else 1.0)
	# Karakterler
	if from_player:
		for e in game.enemies:
			if is_instance_valid(e) and e.is_targetable() and e.hit_test(to, radius):
				_hit_target(e)
				return
	else:
		if game.player.hit_test(to, radius):
			var dir := vel
			dir.y = 0
			game.player.take_hit(damage, dir.normalized())
			_impact(to, false)
			return
		for a in game.allies:
			if is_instance_valid(a) and a.hit_test(to, radius):
				a.take_hit(damage, vel.normalized())
				_impact(to, false)
				return
	if to.y <= 0.0:
		_impact(Vector3(to.x, 0.02, to.z), true)


func _hit_target(e: Node3D) -> void:
	var dir := vel
	dir.y = 0
	dir = dir.normalized()
	e.take_hit(damage, dir, {"freeze": freeze, "big": size > 1.5})
	_impact(global_position, false)


func _impact(p: Vector3, ground: bool) -> void:
	game.fx.splash(p, size, ground)
	if freeze:
		game.fx.sparkle(p, Color("9fe8ff"), 10)
	if splash_radius > 0.0 and from_player:
		game.shake(0.35)
		game.fx.poof(p, Color.WHITE, 1.4)
		for e in game.enemies:
			if is_instance_valid(e) and e.is_targetable():
				var d: float = Vector2(e.global_position.x - p.x, e.global_position.z - p.z).length()
				if d < splash_radius and not e.hit_test(p, radius) and game.map.can_see(p, e.global_position):
					var dir: Vector3 = e.global_position - p
					dir.y = 0
					e.take_hit(maxi(damage - 1, 1), dir.normalized(), {"freeze": freeze})
	elif splash_radius > 0.0 and not from_player:
		# Topçunun dev kartopu: düştüğü yerdeki halkanın içindekiler ıslanır
		game.shake(0.3)
		game.fx.poof(p, Color.WHITE, 1.6)
		var pl := game.player
		if Vector2(pl.global_position.x - p.x, pl.global_position.z - p.z).length() < splash_radius:
			var dir2 := pl.global_position - p
			dir2.y = 0
			pl.take_hit(damage, dir2.normalized() if dir2.length() > 0.01 else Vector3.BACK)
	Sfx.play("splat", 0.15, -3.0 if size <= 1.0 else 0.0)
	queue_free()
