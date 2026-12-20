class_name AoDAudio extends Node
## Reproducción de efectos con un pequeño pool por sonido y volumen configurable.

const SOUNDS := {
	"click": "res://audio/click.wav",
	"buy": "res://audio/buy.wav",
	"sell": "res://audio/sell.wav",
	"fuse": "res://audio/fuse.wav",
	"link": "res://audio/link.wav",
	"awaken": "res://audio/awaken.wav",
	"hit": "res://audio/hit.wav",
	"arrow": "res://audio/arrow.wav",
	"cast": "res://audio/cast.wav",
	"victory": "res://audio/victory.wav",
	"defeat": "res://audio/defeat.wav",
	"round_start": "res://audio/round_start.wav",
	"error": "res://audio/error.wav",
	"place": "res://audio/place.wav",
}

var _pools: Dictionary = {}
var _streams: Dictionary = {}


func _ready() -> void:
	for key in SOUNDS:
		var stream = load(SOUNDS[key])
		if stream == null:
			continue
		_streams[key] = stream
		var pool: Array = []
		for i in 3:
			var player := AudioStreamPlayer.new()
			player.stream = stream
			player.bus = "SFX"
			add_child(player)
			pool.append(player)
		_pools[key] = pool


func play(key: String, volume_db: float = 0.0) -> void:
	if not _pools.has(key):
		return
	var pool: Array = _pools[key]
	for p in pool:
		if not p.playing:
			p.volume_db = volume_db
			p.play()
			return
	var first: AudioStreamPlayer = pool[0]
	first.volume_db = volume_db
	first.play()


func set_sfx_volume(linear: float) -> void:
	var bus := AudioServer.get_bus_index("SFX")
	if bus >= 0:
		AudioServer.set_bus_volume_db(bus, linear_to_db(clampf(linear, 0.0001, 1.0)))
		AudioServer.set_bus_mute(bus, linear <= 0.001)


func set_master_volume(linear: float) -> void:
	var bus := AudioServer.get_bus_index("Master")
	if bus >= 0:
		AudioServer.set_bus_volume_db(bus, linear_to_db(clampf(linear, 0.0001, 1.0)))
		AudioServer.set_bus_mute(bus, linear <= 0.001)
