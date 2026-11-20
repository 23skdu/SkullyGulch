class_name ZagreusCat
extends Node2D

## Zagreus: a cute small cat who is aflame, making random appearances on the trail
## and leaving collectible flaming cat turds (used to craft dynamite).
## If Zagreus gets shot, he gets mad and hurls a flaming turd at Skully for damage!

signal angered(damage: int)
signal playfight_started(partner: Node2D)

const PICKUP_SCRIPT := preload("res://scripts/actors/pickup.gd")
const MAX_ACTIVE_TURDS: int = 4
const THROW_FLIGHT_SEC: float = 0.55

@export var drop_interval: float = ZagreusRules.DROP_INTERVAL_SEC

var is_mad: bool = false
var is_playfighting: bool = false
var _mad_timer: float = 0.0
var _playfight_timer: float = 0.0
var _playfight_cooldown: float = 0.0
var _playfight_check_seed: int = 901
var _playfight_partner: Node2D = null
var _elapsed: float = 0.0
var _drop_timer: float = 0.0
var _facing: float = 1.0
var _spawned_turds: Array[Area2D] = []
var _thrown_turds: Array[Dictionary] = []


func _ready() -> void:
	add_to_group("zagreus")
	z_index = DepthSort.z_index_for_y(global_position.y)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	_drop_timer += delta
	if _mad_timer > 0.0:
		_mad_timer = maxf(0.0, _mad_timer - delta)
		if _mad_timer <= 0.0:
			is_mad = false
	if _playfight_cooldown > 0.0:
		_playfight_cooldown = maxf(0.0, _playfight_cooldown - delta)
	if is_playfighting:
		_playfight_timer -= delta
		if _playfight_timer <= 0.0 or not is_instance_valid(_playfight_partner):
			is_playfighting = false
			_playfight_partner = null
	else:
		_maybe_start_playfight()
	_prune_turds()
	_advance_thrown_turds(delta)
	_follow_player(delta)
	z_index = DepthSort.z_index_for_y(global_position.y)
	if not is_mad and not is_playfighting and ZagreusRules.should_drop_turd(_drop_timer, drop_interval):
		_drop_timer = 0.0
		if _spawned_turds.size() < MAX_ACTIVE_TURDS:
			drop_flaming_turd()
	queue_redraw()


func _maybe_start_playfight() -> bool:
	if is_mad or is_playfighting or get_parent() == null:
		return false
	var mac: Node2D = get_parent().get_node_or_null("Macaroni") as Node2D
	if mac == null:
		return false
	var dist: float = global_position.distance_to(mac.global_position)
	_playfight_check_seed += 1
	if not ZagreusRules.should_playfight(dist, _playfight_cooldown, _playfight_check_seed):
		return false
	return begin_playfight(mac)


func begin_playfight(mac: Node2D) -> bool:
	if mac == null or is_mad:
		return false
	is_playfighting = true
	_playfight_partner = mac
	_playfight_timer = ZagreusRules.PLAYFIGHT_DURATION_SEC
	_playfight_cooldown = ZagreusRules.PLAYFIGHT_COOLDOWN_SEC
	if mac.has_method("start_playfight"):
		mac.call("start_playfight", self)
	playfight_started.emit(mac)
	return true


func take_hit(_amount: int = 1) -> bool:
	is_mad = true
	_mad_timer = ZagreusRules.ANGER_DURATION_SEC
	var target_pos: Vector2 = global_position + Vector2(120.0, 0.0)
	var skully: Node2D = _find_skully()
	if skully != null:
		target_pos = skully.global_position + Vector2(0.0, -18.0)
		_facing = 1.0 if target_pos.x >= global_position.x else -1.0
	_thrown_turds.append({
		"start": global_position + Vector2(0.0, -8.0),
		"end": target_pos,
		"elapsed": 0.0,
		"duration": THROW_FLIGHT_SEC,
	})
	angered.emit(ZagreusRules.retaliation_damage())
	queue_redraw()
	return true


func apply_damage(amount: int) -> void:
	take_hit(amount)


func _find_skully() -> Node2D:
	if get_parent() == null:
		return null
	return get_parent().get_node_or_null("Skully") as Node2D


func _advance_thrown_turds(delta: float) -> void:
	var kept: Array[Dictionary] = []
	for proj: Dictionary in _thrown_turds:
		var t: float = float(proj["elapsed"]) + delta
		var dur: float = float(proj["duration"])
		if t >= dur:
			GameState.apply_damage(ZagreusRules.retaliation_damage())
			continue
		proj["elapsed"] = t
		kept.append(proj)
	_thrown_turds = kept


func _follow_player(delta: float) -> void:
	if is_playfighting and is_instance_valid(_playfight_partner):
		var angle: float = -_elapsed * 10.0
		var orbit: Vector2 = Vector2(cos(angle) * 24.0, sin(angle) * 12.0)
		var target_pf: Vector2 = _playfight_partner.global_position + orbit
		var diff_pf: Vector2 = target_pf - global_position
		if diff_pf.length() > 4.0:
			_facing = 1.0 if diff_pf.x >= 0.0 else -1.0
			global_position += diff_pf.normalized() * minf(diff_pf.length(), ZagreusRules.FOLLOW_SPEED * 1.5 * delta)
		return
	var skully: Node2D = _find_skully()
	if skully == null:
		return
	var wander: Vector2 = Vector2(
		sin(_elapsed * 1.4) * 26.0,
		cos(_elapsed * 1.9) * 14.0
	)
	var target: Vector2 = skully.global_position + ZagreusRules.FOLLOW_OFFSET + wander
	target.y = clampf(
		target.y,
		DepthSort.y_for_lane(0) - 16.0,
		DepthSort.y_for_lane(DepthSort.LANE_COUNT - 1) + 16.0
	)
	var diff: Vector2 = target - global_position
	if diff.length() > 8.0:
		_facing = 1.0 if diff.x >= 0.0 else -1.0
		var step: Vector2 = diff.normalized() * minf(diff.length(), ZagreusRules.FOLLOW_SPEED * delta)
		global_position += step


func drop_flaming_turd() -> Area2D:
	var host: Node = get_parent()
	if host == null:
		return null
	var pickup := Area2D.new()
	pickup.set_script(PICKUP_SCRIPT)
	pickup.kind = LootRules.KIND_FLAMING_TURD
	pickup.amount = 1
	pickup.global_position = global_position + Vector2(-14.0 * _facing, 8.0)
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 22.0
	shape.shape = circle
	pickup.add_child(shape)
	host.add_child(pickup)
	_spawned_turds.append(pickup)
	return pickup


func _prune_turds() -> void:
	var kept: Array[Area2D] = []
	for t: Area2D in _spawned_turds:
		if is_instance_valid(t):
			kept.append(t)
	_spawned_turds = kept


func _draw() -> void:
	var flick: float = ZagreusRules.flame_flicker_scale(_elapsed)
	var bob: float = absf(sin(_elapsed * (15.0 if is_mad else 9.0))) * (5.0 if is_mad else 3.0)
	var f: float = _facing

	# Grounded 3D cast shadow + playfight dust puffs
	draw_circle(Vector2(6.0, 14.0), 17.0, Color(0.06, 0.03, 0.02, 0.28))
	draw_circle(Vector2(0.0, 12.0), 12.0, Color(0.05, 0.02, 0.02, 0.56))
	if is_playfighting:
		var puff_a: float = sin(_elapsed * 16.0) * 14.0
		draw_circle(Vector2(puff_a, 2.0), 9.0, Color(0.92, 0.78, 0.58, 0.55))
		draw_circle(Vector2(-puff_a, -6.0), 6.5, Color(1.0, 0.74, 0.22, 0.65))

	# Outer fire aura (flares bright crimson-orange when mad!)
	var aura_outer: Color = Color(1.0, 0.16, 0.04, 0.52) if is_mad else Color(1.0, 0.36, 0.06, 0.38)
	var aura_mid: Color = Color(1.0, 0.44, 0.06, 0.72) if is_mad else Color(1.0, 0.65, 0.10, 0.55)
	draw_circle(Vector2(0.0, -4.0 - bob), (22.0 if is_mad else 18.0) * flick, aura_outer)
	draw_circle(Vector2(-3.0 * f, -10.0 - bob), 12.0 * flick, aura_mid)
	draw_circle(Vector2(4.0 * f, -14.0 - bob), 8.0 * flick, Color(1.0, 0.92, 0.35, 0.65))

	# Flaming curved tail (puffed up when mad)
	var tail_wag: float = sin(_elapsed * (18.0 if is_mad else 12.0)) * 4.0
	draw_line(
		Vector2(-10.0 * f, 0.0 - bob),
		Vector2(-18.0 * f, -14.0 + tail_wag - bob),
		Color(0.35, 0.18, 0.06),
		5.0 if is_mad else 3.5
	)
	draw_circle(Vector2(-18.0 * f, -15.0 + tail_wag - bob), (6.5 if is_mad else 5.0) * flick, Color(1.0, 0.52, 0.08, 0.9))

	# Cute small charcoal cat body
	draw_circle(Vector2(-2.0 * f, 2.0 - bob), 9.5, Color(0.95, 0.52, 0.12))
	draw_circle(Vector2(6.0 * f, 1.0 - bob), 7.5, Color(0.95, 0.52, 0.12))

	# Little paws
	var stride: float = sin(_elapsed * 11.0) * 3.0
	draw_line(Vector2(-6.0 * f, 8.0 - bob), Vector2(-6.0 * f + stride, 13.0), Color(0.10, 0.08, 0.10), 2.5)
	draw_line(Vector2(6.0 * f, 8.0 - bob), Vector2(6.0 * f - stride, 13.0), Color(0.10, 0.08, 0.10), 2.5)

	# Cute round head & pointy ears with soft pink inner ears
	var head := Vector2(11.0 * f, -6.0 - bob)
	draw_circle(head, 7.6, Color(0.95, 0.52, 0.12))
	var ear1 := PackedVector2Array([
		head + Vector2(-4.5 * f, -4.0),
		head + Vector2(-6.5 * f, -13.0),
		head + Vector2(-0.5 * f, -6.0),
	])
	var ear2 := PackedVector2Array([
		head + Vector2(1.0 * f, -5.0),
		head + Vector2(5.5 * f, -13.0),
		head + Vector2(6.0 * f, -3.5),
	])
	draw_colored_polygon(ear1, Color(0.98, 0.62, 0.18))
	draw_colored_polygon(ear2, Color(0.98, 0.62, 0.18))
	draw_circle(head + Vector2(-4.0 * f, -7.8), 1.4, Color(0.95, 0.58, 0.65))
	draw_circle(head + Vector2(3.8 * f, -7.8), 1.4, Color(0.95, 0.58, 0.65))

	# Big sparkly cute amber eyes (or furious red eyes with V-brows when mad!)
	var eye_col: Color = Color(1.0, 0.22, 0.12) if is_mad else Color(1.0, 0.86, 0.22)
	draw_circle(head + Vector2(2.0 * f, -1.2), 2.2, eye_col)
	draw_circle(head + Vector2(5.4 * f, -1.2), 2.0, eye_col)
	draw_circle(head + Vector2(2.4 * f, -1.8), 0.7, Color(1.0, 1.0, 1.0))
	draw_circle(head + Vector2(5.8 * f, -1.8), 0.7, Color(1.0, 1.0, 1.0))
	if is_mad:
		draw_line(head + Vector2(0.2 * f, -4.0), head + Vector2(3.6 * f, -2.6), Color(1.0, 0.92, 0.8), 1.5)
		draw_line(head + Vector2(7.0 * f, -4.0), head + Vector2(4.0 * f, -2.6), Color(1.0, 0.92, 0.8), 1.5)

	# Tiny cute pink nose & whiskers
	draw_circle(head + Vector2(4.2 * f, 1.2), 1.2, Color(0.98, 0.62, 0.70))
	draw_line(head + Vector2(6.5 * f, 1.0), head + Vector2(11.5 * f, 0.0), Color(0.85, 0.80, 0.75, 0.85), 1.0)
	draw_line(head + Vector2(6.5 * f, 2.2), head + Vector2(11.5 * f, 3.2), Color(0.85, 0.80, 0.75, 0.85), 1.0)

	# Flame crown licking off Zagreus's back
	var crown := PackedVector2Array([
		Vector2(-7.0 * f, -6.0 - bob),
		Vector2(-2.0 * f, -22.0 * flick - bob),
		Vector2(3.0 * f, -8.0 - bob),
		Vector2(7.0 * f, -19.0 * flick - bob),
		Vector2(10.0 * f, -6.0 - bob),
	])
	draw_colored_polygon(crown, Color(1.0, 0.34, 0.04, 0.85) if is_mad else Color(1.0, 0.48, 0.06, 0.78))

	# Draw any retaliatory flaming turds currently flying toward Skully!
	for proj: Dictionary in _thrown_turds:
		var t: float = clampf(float(proj["elapsed"]) / maxf(0.01, float(proj["duration"])), 0.0, 1.0)
		var world_pos: Vector2 = DynamiteRules.arc_position(proj["start"], proj["end"], t, 75.0)
		var local_pos: Vector2 = to_local(world_pos)
		draw_circle(local_pos, 10.0, Color(1.0, 0.42, 0.06, 0.75))
		draw_circle(local_pos, 6.0, Color(0.36, 0.18, 0.08))
		draw_circle(local_pos + Vector2(0.0, -5.0), 4.0, Color(1.0, 0.88, 0.25))
