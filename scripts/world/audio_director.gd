class_name AudioDirector
extends Node

## Manages pooled one-shot SFX players and Music/Ambience/Interior bus routing
## in response to EventBus signals (zero per-shot node allocation).

signal sfx_triggered(cue: StringName)
signal music_state_changed(state: StringName)

const BUS_MUSIC: StringName = &"Music"
const BUS_SFX: StringName = &"SFX"
const BUS_AMBIENCE: StringName = &"Ambience"
const BUS_INTERIOR: StringName = &"InteriorReverb"

const DEFAULT_STREAMS: Dictionary = {
	&"gunshot": "res://assets/audio/sfx_gunshot_pistol.wav",
	&"gunshot_rifle": "res://assets/audio/sfx_gunshot_rifle.wav",
	&"gunshot_gatling": "res://assets/audio/sfx_gunshot_gatling.wav",
	&"gunshot_shotgun": "res://assets/audio/sfx_gunshot_shotgun.wav",
	&"dynamite_boom": "res://assets/audio/sfx_dynamite_boom.wav",
	&"whip_crack": "res://assets/audio/sfx_whip_crack.wav",
	&"knife_throw": "res://assets/audio/sfx_knife_throw.wav",
	&"tequila_gulp": "res://assets/audio/sfx_tequila_gulp.wav",
	&"dry_fire_click": "res://assets/audio/sfx_dry_fire.wav",
	&"reload_start": "res://assets/audio/sfx_reload_start.wav",
	&"reload_finish": "res://assets/audio/sfx_reload_finish.wav",
	&"hit_impact": "res://assets/audio/sfx_hit_impact.wav",
	&"ui_click": "res://assets/audio/sfx_ui_click.wav",
}

@export var pool_size: int = 8

var current_music_state: StringName = &"trail"
var last_sfx_cue: StringName = &""
var interior_reverb_active: bool = false
var _weapon_tier: int = WeaponUpgrades.TIER_PISTOL

var _sfx_pool: Array[AudioStreamPlayer] = []
var _pool_cursor: int = 0
var _streams: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_pool()
	_load_default_streams()
	EventBus.revolver_fired.connect(_on_revolver_fired)
	EventBus.revolver_dry_fired.connect(_on_revolver_dry_fired)
	EventBus.revolver_reload_started.connect(_on_reload_started)
	EventBus.revolver_reload_finished.connect(_on_reload_finished)
	EventBus.weapon_tier_changed.connect(_on_weapon_tier_changed)
	EventBus.damage_dealt.connect(_on_damage_dealt)
	EventBus.boss_ready.connect(_on_boss_ready)
	EventBus.boss_defeated.connect(_on_boss_defeated)
	EventBus.room_entered.connect(_on_room_entered)
	EventBus.dynamite_exploded.connect(_on_dynamite_exploded)
	EventBus.knife_thrown.connect(_on_knife_thrown)
	EventBus.tequila_drunk.connect(_on_tequila_drunk)

func _load_default_streams() -> void:
	for cue: StringName in DEFAULT_STREAMS.keys():
		var path: String = String(DEFAULT_STREAMS[cue])
		if ResourceLoader.exists(path):
			var stream: AudioStream = load(path) as AudioStream
			if stream != null:
				_streams[cue] = stream

func register_stream(cue: StringName, stream: AudioStream) -> void:
	if not cue.is_empty() and stream != null:
		_streams[cue] = stream

func play_sfx(cue: StringName, pitch_scale: float = 1.0) -> void:
	last_sfx_cue = cue
	sfx_triggered.emit(cue)
	if _sfx_pool.is_empty():
		return
	var stream: AudioStream = _streams.get(cue, null) as AudioStream
	if stream == null:
		return
	var player: AudioStreamPlayer = _sfx_pool[_pool_cursor]
	_pool_cursor = (_pool_cursor + 1) % _sfx_pool.size()
	player.bus = String(BUS_INTERIOR if interior_reverb_active else BUS_SFX)
	player.stream = stream
	player.pitch_scale = clampf(pitch_scale, 0.5, 2.0)
	player.play()

func set_music_state(state: StringName) -> void:
	if state == current_music_state:
		return
	current_music_state = state
	music_state_changed.emit(current_music_state)

func _build_pool() -> void:
	for i: int in range(maxi(1, pool_size)):
		var player := AudioStreamPlayer.new()
		player.name = "SfxVoice%d" % i
		player.bus = String(BUS_SFX)
		add_child(player)
		_sfx_pool.append(player)

func _on_revolver_fired(_chambers_remaining: int) -> void:
	var cue: StringName = &"gunshot"
	match _weapon_tier:
		WeaponUpgrades.TIER_RIFLE:
			cue = &"gunshot_rifle"
		WeaponUpgrades.TIER_GATLING:
			cue = &"gunshot_gatling"
		WeaponUpgrades.TIER_SHOTGUN:
			cue = &"gunshot_shotgun"
		WeaponUpgrades.TIER_BULLWHIP:
			cue = &"whip_crack"
		WeaponUpgrades.TIER_BOWIE:
			cue = &"knife_throw"
	play_sfx(cue)

func _on_dynamite_exploded(_pos: Vector2, _hits: int) -> void:
	play_sfx(&"dynamite_boom")

func _on_knife_thrown(_pos: Vector2) -> void:
	play_sfx(&"knife_throw")

func _on_tequila_drunk(_became_drunk: bool) -> void:
	play_sfx(&"tequila_gulp")

func _on_weapon_tier_changed(tier: int) -> void:
	_weapon_tier = tier

func _on_damage_dealt(_amount: int, _target: Node) -> void:
	play_sfx(&"hit_impact")

func _on_revolver_dry_fired() -> void:
	play_sfx(&"dry_fire_click")

func _on_reload_started(_needed: int) -> void:
	play_sfx(&"reload_start")

func _on_reload_finished(_loaded: int) -> void:
	play_sfx(&"reload_finish")

func _on_boss_ready() -> void:
	set_music_state(&"boss_leitmotif")

func _on_boss_defeated() -> void:
	set_music_state(&"trail")

func _on_room_entered(room_key: StringName) -> void:
	var is_interior: bool = room_key in [&"mine_shaft", &"mission_house", &"snek_lair"]
	interior_reverb_active = is_interior
	set_music_state(&"interior_drone" if is_interior else &"trail")

