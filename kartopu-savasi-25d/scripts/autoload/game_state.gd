extends Node
## Kalıcı oyun verileri (en yüksek skor, yıldızlar, gardırop) ve ayarlar.

const SAVE_PATH := "user://kayit.cfg"

## Gardırop: şapka -> fiyat (yıldız)
const HAT_PRICES := {
	"bere": 0, "kulakli": 40, "tavsan": 60, "geyik": 80,
	"korsan": 100, "silindir": 120, "viking": 150, "tac": 200,
}
const HAT_NAMES := {
	"bere": "Ponponlu Bere", "kulakli": "Kulaklı Şapka", "tavsan": "Tavşan Kulak",
	"geyik": "Geyik Boynuzu", "korsan": "Korsan Şapkası", "silindir": "Silindir Şapka",
	"viking": "Viking Miğferi", "tac": "Kar Tacı",
}
const COAT_COLORS := [
	Color("3a8dde"), Color("e84a4a"), Color("4cc37a"), Color("ff8a3d"),
	Color("b06ae0"), Color("ff6fae"), Color("ffc93c"), Color("2fc4c4"),
]
const SCARF_COLORS := [
	Color("ffc93c"), Color("e84a4a"), Color("4cc37a"), Color("ffffff"),
	Color("3a8dde"), Color("ff6fae"), Color("b06ae0"), Color("ff8a3d"),
]

var best_score := 0
var best_wave := 0
var stars := 0
var owned_hats: Array = ["bere"]
var hat := "bere"
var coat_idx := 0
var scarf_idx := 0
var hat_color_idx := 1
var music_on := true
var sfx_on := true
var vibrate_on := true
var gfx_preset := "oto"  ## Görüntü kalitesi: oto, dusuk, orta, yuksek, ozel
var gfx_custom: Dictionary = {}  ## "Özel" seçilince elle ayarlanan değerler
var gfx_auto_level := -1  ## Otomatik modun bu cihazda bulduğu seviye (-1: henüz yok)
var perf_overlay := false  ## Performans göstergesi
var easy := false  ## Kolay mod: daha çok can, daha az düşman (küçük çocuklar için)
var tutorial_done := false
## İzlenen hikâye sahneleri (örn. "acilis"): bir kez kendiliğinden oynar
var story_seen: Array = []
## Hikâye Defteri: menüden yeniden izlenecek sahne (oyun bu sahneyi oynatıp menüye döner)
var replay_story := ""
## Menü açılınca gösterilecek sayfa (örn. "hikaye": sahne bitince deftere dön)
var menu_page := ""

## Komut satırı argümanları (test için: --scene=game --bot --shots=...)
var args: Dictionary = {}
var bot := false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var s := String(a).trim_prefix("--")
		var kv := s.split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	bot = args.has("bot")
	load_data()
	if args.has("easy"):
		easy = true
	# Test: Hikâye Defteri'ndeki bütün sahneler açık olsun (--storyall)
	if args.has("storyall"):
		story_seen = ["acilis", "okul", "kar_krali", "cete", "spor", "spor_son"]
	# Test: Hikâye Defteri'nden bir sahneyi doğrudan izle (--scene=game --replay=okul)
	if args.has("replay"):
		replay_story = String(args["replay"])


func player_cfg() -> Dictionary:
	return {
		"coat_color": COAT_COLORS[coat_idx % COAT_COLORS.size()],
		"scarf_color": SCARF_COLORS[scarf_idx % SCARF_COLORS.size()],
		"mitten_color": SCARF_COLORS[scarf_idx % SCARF_COLORS.size()],
		"hat_color": COAT_COLORS[hat_color_idx % COAT_COLORS.size()],
		"hat_type": hat,
	}


func save_data() -> void:
	if args.has("nosave"):
		return
	var c := ConfigFile.new()
	c.set_value("oyun", "best_score", best_score)
	c.set_value("oyun", "best_wave", best_wave)
	c.set_value("oyun", "stars", stars)
	c.set_value("oyun", "tutorial_done", tutorial_done)
	c.set_value("oyun", "story_seen", story_seen)
	c.set_value("gardirop", "owned_hats", owned_hats)
	c.set_value("gardirop", "hat", hat)
	c.set_value("gardirop", "coat_idx", coat_idx)
	c.set_value("gardirop", "scarf_idx", scarf_idx)
	c.set_value("gardirop", "hat_color_idx", hat_color_idx)
	c.set_value("ayar", "music_on", music_on)
	c.set_value("ayar", "sfx_on", sfx_on)
	c.set_value("ayar", "vibrate_on", vibrate_on)
	c.set_value("ayar", "easy", easy)
	c.set_value("goruntu", "preset", gfx_preset)
	c.set_value("goruntu", "custom", gfx_custom)
	c.set_value("goruntu", "auto_level", gfx_auto_level)
	c.set_value("goruntu", "perf_overlay", perf_overlay)
	c.save(SAVE_PATH)


func load_data() -> void:
	if args.has("nosave"):
		return
	var c := ConfigFile.new()
	if c.load(SAVE_PATH) != OK:
		return
	best_score = c.get_value("oyun", "best_score", 0)
	best_wave = c.get_value("oyun", "best_wave", 0)
	stars = c.get_value("oyun", "stars", 0)
	tutorial_done = c.get_value("oyun", "tutorial_done", false)
	story_seen = c.get_value("oyun", "story_seen", [])
	owned_hats = c.get_value("gardirop", "owned_hats", ["bere"])
	hat = c.get_value("gardirop", "hat", "bere")
	coat_idx = c.get_value("gardirop", "coat_idx", 0)
	scarf_idx = c.get_value("gardirop", "scarf_idx", 0)
	hat_color_idx = c.get_value("gardirop", "hat_color_idx", 1)
	music_on = c.get_value("ayar", "music_on", true)
	sfx_on = c.get_value("ayar", "sfx_on", true)
	vibrate_on = c.get_value("ayar", "vibrate_on", true)
	easy = c.get_value("ayar", "easy", false)
	gfx_preset = c.get_value("goruntu", "preset", "oto")
	gfx_custom = c.get_value("goruntu", "custom", {})
	gfx_auto_level = c.get_value("goruntu", "auto_level", -1)
	perf_overlay = c.get_value("goruntu", "perf_overlay", false)


func story_was_seen(id: String) -> bool:
	return story_seen.has(id)


func mark_story_seen(id: String) -> void:
	if not story_seen.has(id):
		story_seen.append(id)
		save_data()


## Telefonu kısaca titretir (ayarlardan kapatılabilir).
func buzz(ms: int) -> void:
	if vibrate_on and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)
