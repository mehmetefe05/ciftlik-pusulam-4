extends Node
## Giriş noktası. Komut satırı: -- selftest | ekran | onizle | kasaba_onizle

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.has("onizle"):
		add_child(load("res://scripts/onizleme.gd").new())
	elif args.has("karakter_onizle"):
		add_child(load("res://scripts/karakter_onizle.gd").new())
	elif args.has("kasaba_onizle"):
		add_child(load("res://scripts/kasaba_onizle.gd").new())
	elif args.has("selftest") or args.has("ekran") or args.has("surus_olc"):
		add_child(load("res://scripts/test.gd").new())
	else:
		add_child(Oyun.new())
