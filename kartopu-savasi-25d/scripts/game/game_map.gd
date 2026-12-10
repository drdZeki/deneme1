class_name GameMap
extends Node3D
## Oyun haritalarının ortak temeli (okul bahçesi, okulun içi).
## Buz alanları, kar yığınları, doğma noktaları, kamera sınırları ve
## bölgeler arası basit yol bulma burada; haritaya özel ışık/ortam da haritanın içindedir.
## Böylece harita ağaçtan çıkarılınca ışığı ve çarpışmaları da onunla birlikte gider.

## Buz alanları: {center: Vector2, radii: Vector2}
var ice_zones: Array[Dictionary] = []
## Kar yığınları (cephane dolum noktaları)
var snow_piles: Array[Vector3] = []
## Düşman doğma noktaları
var spawn_points: Array[Vector3] = []
## Kameranın odak noktasının dolaşabileceği alan (x, z)
var camera_bounds := Rect2(-23, -16, 46, 33)
## Eşyaların/düşmanların sıkıştırıldığı oyun alanı (x, z)
var play_rect := Rect2(-32, -20, 64, 44)
var sun: DirectionalLight3D
var game: Game


func is_on_ice(p: Vector3) -> bool:
	for z in ice_zones:
		var c: Vector2 = z.center
		var r: Vector2 = z.radii
		var dx := (p.x - c.x) / r.x
		var dz := (p.z - c.y) / r.y
		if dx * dx + dz * dz < 1.0:
			return true
	return false


func clamp_to_yard(p: Vector3, margin := 1.0) -> Vector3:
	p.x = clampf(p.x, play_rect.position.x + margin, play_rect.end.x - margin)
	p.z = clampf(p.z, play_rect.position.y + margin, play_rect.end.y - margin)
	return p


func nearest_snow_pile(p: Vector3) -> Vector3:
	var best := Vector3.INF
	var bd := INF
	for s in snow_piles:
		var d := s.distance_squared_to(p)
		if d < bd:
			bd = d
			best = s
	return best


## Bölge numarası: aynı bölgedekiler birbirine dümdüz yürüyebilir. Bahçe tek bölgedir.
func zone_of(_p: Vector3) -> int:
	return 0


func same_zone(a: Vector3, b: Vector3) -> bool:
	return zone_of(a) == zone_of(b)


## a'daki biri b'yi görebilir mi? (duvar arkasına kartopu atılmaz, nişan alınmaz)
func can_see(a: Vector3, b: Vector3) -> bool:
	return same_zone(a, b)


## from'dan to'ya giderken yönelinecek ara nokta (duvarların etrafından, kapılardan geçerek).
func nav_target(_from: Vector3, to: Vector3) -> Vector3:
	return to


## Oyuncunun gitmesi gereken bir hedef varsa (ok ile gösterilir)
func goal_point() -> Variant:
	return null


## Bir kartopu haritadaki bir eşyaya çarptı
func on_prop_hit(_body: Node, _pos: Vector3, _from_player: bool) -> void:
	pass


## Nişan için: oyuncunun baktığı yöndeki vurulabilir eşya
func find_prop_target(_from: Vector3, _dir: Vector3, _max_d: float) -> Node3D:
	return null


func on_enemy_spawned(_e: Node3D) -> void:
	pass


func on_enemy_killed(_e: Node3D) -> void:
	pass
