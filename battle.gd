extends Control

## Sprite fighting game. Button combos, parry, awakening, juggles, supers.
## Keyboard: A/D move, W jump, S crouch, back guard, J jab, K kick,
## L mid punch, I high punch, Q parry, Shift+Space awaken, Tab move list.
## Gamepad: stick/D-pad, A jab, B kick, X mid punch, Y high punch,
## LB guard, L2 parry, L2+R2 awaken.

const FRAME := 220.0
const SCALE := 1.85
const FEET := 196.0
const GROUND_Y := 540.0
const LEFT := 90.0
const RIGHT := 1062.0
const GAP := 170.0
const GRAVITY := 2450.0
const JUMP_V := -1210.0
const AIR_CLEAR := 132.0
const CHORD_WINDOW := 0.16
const ROUND_TIME := 90.0
const ROUNDS_TO_WIN := 3
const RANGE_K := 1.55
const METER_MAX := 100.0
const ANIM_FPS := 12.0

const STATS := {
	"hore": {"name": "HORE", "dir": "hore", "hp": 100.0, "speed": 300.0,
		"power": 1.0, "accent": Color(1.0, 0.77, 0.16), "awaken": "CLOAK OFF"},
	"sekai": {"name": "SEKAI", "dir": "robot", "hp": 105.0, "speed": 285.0,
		"power": 1.0, "accent": Color(0.3, 0.72, 1.0), "awaken": "ARMOR PURGE"},
	"kinda": {"name": "KINDA", "dir": "kinda", "hp": 92.0, "speed": 318.0,
		"power": 1.05, "accent": Color(0.86, 0.3, 0.28), "awaken": "BLINDFOLD OFF"},
	"bleth": {"name": "BLETH", "dir": "bleth", "hp": 88.0, "speed": 340.0,
		"power": 1.0, "accent": Color(0.86, 0.82, 0.3), "awaken": "SCALES SHED"},
	"wolkai": {"name": "WOLKAI", "dir": "wolkai", "hp": 100.0, "speed": 305.0,
		"power": 1.05, "accent": Color(0.84, 0.66, 0.38), "awaken": "WOLF FORM"},
	"fore": {"name": "FORE", "dir": "fore", "hp": 118.0, "speed": 270.0,
		"power": 1.1, "accent": Color(0.77, 0.47, 0.96), "awaken": "BODY UNBOUND"},
}

var movesets := {}
var P: Dictionary
var E: Dictionary
var projectiles: Array = []
var over := false
var timer := ROUND_TIME
var shake := 0.0
var pad_prev := {}
var l2_prev := false
var r2_prev := false
var ss_prev := false
var up_prev := false
var current_time := 0.0
var atk_prev := {"a": false, "b": false, "x": false, "y": false}
var atk_time := {"a": -9.0, "b": -9.0, "x": -9.0, "y": -9.0}
var round_num := 1
var p_wins := 0
var e_wins := 0
var round_pause := 0.0
var round_draw := false
var match_winner: Dictionary = {}

var hud: Control
var player_name: Label
var opp_name: Label
var player_hp: ProgressBar
var opp_hp: ProgressBar
var player_meter: ProgressBar
var opp_meter: ProgressBar
var player_hp_text: Label
var opp_hp_text: Label
var timer_label: Label
var round_label: Label
var combo_label: Label
var loc_label: Label
var controls_label: Label
var pad_label: Label
var move_panel: PanelContainer
var move_text: Label
var result_layer: Control
var result_label: Label
var rematch_btn: Button
var roster_btn: Button
var banner: Label
var flash: ColorRect


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_moves()
	var pid := ""
	var vid := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--char="):
			pid = game_state.normalize_id(a.substr(7))
		elif a.begins_with("--vs="):
			vid = game_state.normalize_id(a.substr(5))
	if pid == "":
		pid = str(game_state.selected_character.get("id", "hore"))
		pid = game_state.normalize_id(pid)
	if not STATS.has(pid):
		pid = "hore"
	if vid == "" or not STATS.has(vid):
		var pool: Array = []
		for c in game_state.CHARACTERS:
			if str(c["id"]) != pid and game_state.is_char_unlocked(c):
				pool.append(str(c["id"]))
		vid = "sekai" if pid != "sekai" else "hore"
		if not pool.is_empty():
			vid = str(pool[randi() % pool.size()])
	if vid == pid:
		vid = "hore" if pid != "hore" else "sekai"

	P = _make_fighter(pid, 330.0, 1, 0)
	E = _make_fighter(vid, 830.0, -1, 1)
	E.is_ai = true
	if "--no-ai" in OS.get_cmdline_user_args():
		E.is_ai = false
	_build_hud()
	_update_hud()
	_show_banner("ROUND 1", 1.0)

	if "--autotest" in OS.get_cmdline_user_args():
		_autotest.call_deferred()
	if "--awaken" in OS.get_cmdline_user_args():
		_awaken_demo.call_deferred()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--showmove="):
			_demo_move.call_deferred(a.substr(11))
	if "--finish" in OS.get_cmdline_user_args():
		_finish_demo.call_deferred()
	if "--movelist" in OS.get_cmdline_user_args():
		move_panel.visible = true
	if "--showparry" in OS.get_cmdline_user_args():
		_parry_demo.call_deferred()
	if "--sim-input" in OS.get_cmdline_user_args():
		_sim_input.call_deferred()
	if "--combotest" in OS.get_cmdline_user_args():
		_combotest.call_deferred()
	if "--balldemo" in OS.get_cmdline_user_args():
		_ball_demo.call_deferred()
	if "--jumpdemo" in OS.get_cmdline_user_args():
		_jump_demo.call_deferred()
	if "--roundtest" in OS.get_cmdline_user_args():
		_round_test.call_deferred()
	if "--jugletest" in OS.get_cmdline_user_args():
		_juggle_test.call_deferred()
	if "--skydemo" in OS.get_cmdline_user_args():
		_sky_demo.call_deferred()


func _sky_demo() -> void:
	await get_tree().create_timer(0.5).timeout
	while true:
		P.x = 330.0
		E.x = 430.0
		P.state = "idle"
		P.attack = {}
		P.on_ground = false
		P.y = 380.0
		P.vy = 0.0
		E.state = "idle"
		E.attack = {}
		E.on_ground = true
		E.y = GROUND_Y
		E.hp = E.max_hp
		_try_attack(P, "heavy")
		await get_tree().create_timer(0.28).timeout
		for i in range(3):
			P.state = "idle"
			P.attack = {}
			P.on_ground = true
			P.y = GROUND_Y
			_try_attack(P, "punch")
			await get_tree().create_timer(0.3).timeout
		await get_tree().create_timer(0.6).timeout


func _round_test() -> void:
	await get_tree().create_timer(0.3).timeout
	for i in range(3):
		E.hp = 0.0
		_check_ko()
		print("ROUNDTEST win=", i + 1, " round=", round_num, " score=",
			p_wins, ":", e_wins, " pause=", round_pause)
		await get_tree().create_timer(1.8).timeout
		print("ROUNDTEST after pause round=", round_num, " over=", over,
			" hp=", P.hp, "/", E.hp, " result=", result_label.text)
	await get_tree().create_timer(0.2).timeout
	get_tree().quit()


func _juggle_test() -> void:
	await get_tree().create_timer(0.3).timeout
	P.state = "idle"
	P.attack = {}
	P.on_ground = true
	P.y = GROUND_Y
	P.x = 330.0
	P.crouch = true
	E.state = "idle"
	E.attack = {}
	E.on_ground = true
	E.y = GROUND_Y
	E.hp = E.max_hp
	E.x = 430.0
	_try_attack(P, "heavy")
	await get_tree().create_timer(0.14).timeout
	print("UPPER move=", str(P.attack.get("name", "-")), " enemy_vy=", E.vy,
		" enemy_ground=", E.on_ground)
	await get_tree().create_timer(0.5).timeout
	P.state = "idle"
	P.attack = {}
	P.on_ground = false
	P.y = 380.0
	P.vy = 0.0
	P.x = 330.0
	E.state = "idle"
	E.attack = {}
	E.hp = E.max_hp
	E.on_ground = true
	E.y = GROUND_Y
	E.x = 430.0
	_try_attack(P, "heavy")
	await get_tree().create_timer(0.16).timeout
	print("SKY move=", str(P.attack.get("name", "-")), " lock=", E.air_lock,
		" e_y=", E.y, " ground=", E.on_ground)
	await get_tree().create_timer(0.3).timeout
	print("JUGGLE lock=", E.air_lock, " e_y=", E.y, " ground=", E.on_ground)
	P.state = "idle"
	P.attack = {}
	P.on_ground = true
	P.y = GROUND_Y
	P.x = 330.0
	E.x = 900.0
	_start_move(P, "jab")
	await get_tree().create_timer(0.25).timeout
	print("WHIFF lock=", E.air_lock, " e_y=", E.y)
	get_tree().quit()


func _ball_demo() -> void:
	await get_tree().create_timer(0.4).timeout
	while true:
		P.state = "idle"
		P.attack = {}
		P.on_ground = true
		P.y = GROUND_Y
		_start_move(P, "special")
		await get_tree().create_timer(1.1).timeout


func _jump_demo() -> void:
	await get_tree().create_timer(0.4).timeout
	while true:
		P.state = "idle"
		P.attack = {}
		P.y = GROUND_Y
		P.vy = JUMP_V
		P.on_ground = false
		P.state = "air"
		await get_tree().create_timer(0.5).timeout


func _combotest() -> void:
	await get_tree().create_timer(0.3).timeout
	var cases := [
		[{JOY_BUTTON_X: true, JOY_BUTTON_A: true}, {"a": true}, "special"],
		[{JOY_BUTTON_X: true, JOY_BUTTON_Y: true}, {"y": true}, "launcher"],
		[{JOY_BUTTON_A: true, JOY_BUTTON_B: true}, {"b": true}, "slide"],
		[{JOY_BUTTON_B: true, JOY_BUTTON_Y: true}, {"y": true}, "counter"],
	]
	for c in cases:
		game_state.pad_event_buttons = c[0]
		print("CHORD ", c[0], " -> ", _chord(c[1]))
	game_state.pad_event_buttons = {}
	P.meter = METER_MAX
	game_state.pad_event_buttons = {JOY_BUTTON_A: true, JOY_BUTTON_X: true, JOY_BUTTON_Y: true}
	print("CHORD super -> ", _chord({"y": true}))
	game_state.pad_event_buttons = {}
	get_tree().quit()


func _sim_input() -> void:
	await get_tree().create_timer(0.5).timeout
	var down := InputEventJoypadButton.new()
	down.button_index = JOY_BUTTON_A
	down.pressed = true
	down.device = 0
	Input.parse_input_event(down)
	await get_tree().create_timer(0.15).timeout
	print("SIM pad_down=", game_state.pad_down(JOY_BUTTON_A),
		" last=", game_state.last_pad_event,
		" state=", P.state, " attack=", str(P.attack.get("name", "NONE")))
	var up := InputEventJoypadButton.new()
	up.button_index = JOY_BUTTON_A
	up.pressed = false
	up.device = 0
	Input.parse_input_event(up)
	await get_tree().create_timer(0.4).timeout
	get_tree().quit()


func _parry_demo() -> void:
	await get_tree().create_timer(0.4).timeout
	while true:
		P.state = "idle"
		P.attack = {}
		_start_parry(P)
		await get_tree().create_timer(0.3).timeout


func _finish_demo() -> void:
	await get_tree().create_timer(0.5).timeout
	_finish(P, "TEST")


func _demo_move(key: String) -> void:
	await get_tree().create_timer(0.5).timeout
	P.meter = METER_MAX
	_start_move(P, key)


func _awaken_demo() -> void:
	await get_tree().create_timer(0.4).timeout
	P.state = "idle"
	P.attack = {}
	_start_unveil(P)


func _process(delta: float) -> void:
	current_time += delta
	var back_pressed := Input.is_action_just_pressed("ui_cancel")
	if back_pressed and not over and game_state.pad_down(JOY_BUTTON_B):
		back_pressed = false
	if back_pressed:
		_on_back()
		return
	if _pad_edge(JOY_BUTTON_START):
		_on_back()
		return
	if Input.is_action_just_pressed("move_list") or _pad_edge(JOY_BUTTON_BACK):
		move_panel.visible = not move_panel.visible
	if not over and round_pause > 0.0:
		round_pause = maxf(0.0, round_pause - delta)
		P.move_dir = 0.0
		E.move_dir = 0.0
		_update_fighter(P, delta)
		_update_fighter(E, delta)
		_update_projectiles(delta)
		_update_hud()
		if round_pause <= 0.0:
			_after_round()
		_tick_shake(delta)
		_update_banner(delta)
		return
	if not over:
		timer = maxf(0.0, timer - delta)
		timer_label.text = str(int(ceil(timer)))
		player_input(delta)
		ai_update(delta)
		_update_fighter(P, delta)
		_update_fighter(E, delta)
		_update_projectiles(delta)
		_resolve_overlap()
		_update_hud()
		if timer <= 0.0:
			var winner: Dictionary = P
			var reason := "TIME UP"
			if E.hp > P.hp:
				winner = E
			elif absf(E.hp - P.hp) < 0.5:
				winner = {}
				reason = "DRAW"
			_end_round(winner, reason)
	_tick_shake(delta)
	_update_banner(delta)


func _tick_shake(delta: float) -> void:
	if shake > 0.0:
		shake = maxf(0.0, shake - delta * 26.0)
		$Fighters.position = Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
	else:
		$Fighters.position = Vector2.ZERO


func _unhandled_input(event: InputEvent) -> void:
	if over and event.is_action_pressed("ui_accept"):
		_on_restart()


# ------------------------------------------------------------------ data ----
func _atk(name: String, anim: String, dmg: float, startup: float, active: float,
		recovery: float, stun: float, kb: float, height: String, kind: String,
		range: float, extra: Dictionary = {}) -> Dictionary:
	var a := {
		"name": name, "anim": anim, "dmg": dmg, "startup": startup,
		"active": active, "recovery": recovery, "stun": stun, "kb": kb,
		"height": height, "kind": kind, "range": range,
		"launch": 0.0, "hits": 1, "interval": 0.0, "meter": 0.0,
		"proj": "", "color": Color.WHITE, "speed": 0.0,
	}
	a.merge(extra, true)
	return a


func _normals(punch_anim: String, kick_anim: String, heavy_anim: String) -> Dictionary:
	return {
		"jab": _atk("Jab", punch_anim, 3.0, 0.03, 0.03, 0.06, 0.14, 14.0, "mid", "melee", 112.0),
		"punch": _atk("Punch", punch_anim, 5.0, 0.05, 0.04, 0.07, 0.20, 26.0, "mid", "melee", 124.0),
		"kick": _atk("Kick", kick_anim, 6.0, 0.08, 0.05, 0.10, 0.22, 40.0, "low", "melee", 150.0),
		"heavy": _atk("Heavy", heavy_anim, 10.0, 0.13, 0.06, 0.16, 0.30, 80.0, "high", "melee", 142.0),
		"upper": _atk("Uppercut", heavy_anim, 9.0, 0.07, 0.07, 0.18, 0.50, 22.0, "high", "melee", 130.0,
			{"launch": 980.0, "upper": true}),
		"air": _atk("Air Strike", punch_anim, 7.0, 0.05, 0.07, 0.13, 0.24, 50.0, "mid", "melee", 138.0),
		"air_high": _atk("Sky Flash", heavy_anim, 8.0, 0.06, 0.10, 0.16, 0.55, 20.0, "mid", "melee", 150.0,
			{"air_launch": 1050.0, "air_lock": 1.15, "flash": true}),
	}


func _special(name: String, anim: String, dmg: float, kind: String, range: float,
		extra: Dictionary) -> Dictionary:
	return _atk(name, anim, dmg, 0.18, 0.07, 0.22, 0.34, 62.0, "mid", kind, range, extra)


func _launcher(name: String, anim: String, extra: Dictionary = {}) -> Dictionary:
	var e := {"launch": 760.0, "height": "mid", "stun": 0.45}
	e.merge(extra, true)
	return _atk(name, anim, 8.0, 0.10, 0.07, 0.17, 0.45, 18.0, "mid", "melee", 132.0, e)


func _rush(name: String, anim: String, dash: float, extra: Dictionary = {}) -> Dictionary:
	var e := {"dash": dash, "dmg": 7.0}
	e.merge(extra, true)
	return _atk(name, anim, 7.0, 0.11, 0.08, 0.17, 0.3, 70.0, "mid", "dash", 126.0, e)


func _slide(name: String, anim: String, extra: Dictionary = {}) -> Dictionary:
	var e := {"dash": 170.0, "height": "low"}
	e.merge(extra, true)
	return _atk(name, anim, 6.0, 0.08, 0.06, 0.13, 0.25, 50.0, "low", "dash", 124.0, e)


func _counter(name: String, anim: String, extra: Dictionary = {}) -> Dictionary:
	var e := {"counter": true, "invuln": 0.22}
	e.merge(extra, true)
	return _atk(name, anim, 8.0, 0.05, 0.22, 0.18, 0.34, 60.0, "mid", "melee", 142.0, e)


func _super(name: String, anim: String, kind: String, hits: int, extra: Dictionary = {}) -> Dictionary:
	var e := {"hits": hits, "interval": 0.09, "range": 260.0, "dmg": 5.0,
		"stun": 0.3, "kb": 0.0, "meter": METER_MAX, "super": true}
	e.merge(extra, true)
	return _atk(name, anim, 5.0, 0.18, 0.75, 0.4, 0.3, 0.0, "mid", kind, 260.0, e)


func _build_moves() -> void:
	movesets["hore"] = _normals("punch-mid", "kick-mid", "punch-high")
	movesets["hore"]["special"] = _special("Shadow Burst", "shadow-burst", 9.0,
		"projectile", 900.0, {"proj": "shadow", "color": Color(0.35, 0.2, 0.65, 1.0), "speed": 820.0})
	movesets["hore"]["launcher"] = _launcher("Rising Dark", "kick-high")
	movesets["hore"]["rush"] = _rush("Shadow Step", "grab", 240.0)
	movesets["hore"]["slide"] = _slide("Low Sweep", "kick-mid")
	movesets["hore"]["counter"] = _counter("Veil", "reach")
	movesets["hore"]["super"] = _super("Kingdom of Darkness", "shadow-burst", "melee", 6)

	movesets["sekai"] = _normals("jab", "low", "cross")
	movesets["sekai"]["special"] = _special("Rocket Fist", "rocket", 10.0,
		"projectile", 900.0, {"proj": "rocket", "color": Color(0.85, 0.9, 1.0, 1.0), "speed": 880.0})
	movesets["sekai"]["launcher"] = _launcher("Rocket Upper", "upper")
	movesets["sekai"]["rush"] = _rush("Boost Dash", "spin", 260.0)
	movesets["sekai"]["slide"] = _slide("Slide Kick", "low")
	movesets["sekai"]["counter"] = _counter("Guard Shift", "block")
	movesets["sekai"]["super"] = _super("Annihilation", "laser", "beam", 6,
		{"range": 640.0, "interval": 0.1})

	movesets["kinda"] = _normals("punch", "kick", "heavy")
	movesets["kinda"]["special"] = _special("Silent Step", "special", 9.0,
		"dash", 150.0, {"dash": 250.0})
	movesets["kinda"]["launcher"] = _launcher("Palm of Silence", "launcher")
	movesets["kinda"]["rush"] = _rush("Vanish Step", "rush", 250.0)
	movesets["kinda"]["slide"] = _slide("Blind Sweep", "kick")
	movesets["kinda"]["counter"] = _counter("Listen", "block")
	movesets["kinda"]["super"] = _super("Blind Fury", "super", "melee", 6)

	movesets["bleth"] = _normals("punch", "kick", "heavy")
	movesets["bleth"]["special"] = _special("Acid Ball", "special", 10.0,
		"projectile", 900.0, {"proj": "ball", "color": Color(0.55, 0.95, 0.35, 1.0),
		"speed": 520.0, "radius": 21.0})
	movesets["bleth"]["launcher"] = _launcher("Tail Whip", "launcher")
	movesets["bleth"]["rush"] = _rush("Flip Kick", "rush", 250.0)
	movesets["bleth"]["slide"] = _slide("Tail Slide", "kick")
	movesets["bleth"]["counter"] = _counter("Shed", "block")
	movesets["bleth"]["super"] = _super("Chameleon Rage", "super", "melee", 6)

	movesets["wolkai"] = _normals("punch", "kick", "heavy")
	movesets["wolkai"]["special"] = _special("Wolf Spirit", "special", 9.0,
		"projectile", 880.0, {"proj": "wolf", "color": Color(0.72, 0.78, 0.82, 1.0), "speed": 760.0})
	movesets["wolkai"]["launcher"] = _launcher("Claw Rise", "launcher")
	movesets["wolkai"]["rush"] = _rush("Beast Dash", "rush", 270.0)
	movesets["wolkai"]["slide"] = _slide("Low Pounce", "kick")
	movesets["wolkai"]["counter"] = _counter("Snarl", "block")
	movesets["wolkai"]["super"] = _super("Moon Howl", "super", "melee", 6)

	movesets["fore"] = _normals("punch", "kick", "heavy")
	movesets["fore"]["special"] = _special("Hand Boomerang", "special", 9.0,
		"projectile", 900.0, {"proj": "hand", "color": Color(0.8, 0.7, 0.9, 1.0), "speed": 640.0})
	movesets["fore"]["launcher"] = _launcher("Flying Knee", "launcher")
	movesets["fore"]["rush"] = _rush("Leg Missile", "rush", 260.0)
	movesets["fore"]["slide"] = _slide("Detached Sweep", "kick")
	movesets["fore"]["counter"] = _counter("Body Swap", "block")
	movesets["fore"]["super"] = _super("Stop Time", "super", "time", 5,
		{"range": 420.0, "interval": 0.18})


# ---------------------------------------------------------------- fighters --
func _make_fighter(id: String, x: float, facing: int, side: int) -> Dictionary:
	var stat: Dictionary = STATS[id]
	var root := Node2D.new()
	var shadow := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(24):
		var a := TAU * i / 24.0
		pts.append(Vector2(cos(a) * 62.0, sin(a) * 12.0))
	shadow.polygon = pts
	shadow.color = Color(0.0, 0.0, 0.0, 0.38)
	shadow.position = Vector2(0, -3)
	root.add_child(shadow)

	var aura := Polygon2D.new()
	var ring := PackedVector2Array()
	for i in range(28):
		var a := TAU * i / 28.0
		ring.append(Vector2(cos(a) * 18.0, sin(a) * 46.0))
	aura.polygon = ring
	aura.color = Color(stat.accent.r, stat.accent.g, stat.accent.b, 0.0)
	aura.position = Vector2(0, -96)
	root.add_child(aura)

	var spr := Sprite2D.new()
	spr.centered = true
	spr.position = Vector2(0, -(FEET - 110.0) * SCALE)
	spr.scale = Vector2(SCALE * facing, SCALE)
	root.add_child(spr)
	$Fighters.add_child(root)

	var f := {
		"id": id, "stat": stat, "side": side, "hp": float(stat.hp), "max_hp": float(stat.hp),
		"power": float(stat.power), "base_speed": float(stat.speed),
		"x": x, "y": GROUND_Y, "vy": 0.0, "on_ground": true, "facing": facing,
		"state": "idle", "stun": 0.0, "anim": "", "anim_t": 0.0, "frames": 1,
		"attack": {}, "atk_t": 0.0, "hit_index": 0, "hit_done": [], "move_applied": false,
		"hit_landed": false, "air_lock": 0.0, "land": 0.0, "bob": 0.0, "ghost_t": 0.0,
		"move_dir": 0.0, "crouch": false, "blocking": false, "guard": false,
		"parry_win": 0.0, "parry_t": 0.0, "parry_cd": 0.0, "invuln": 0.0,
		"meter": 0.0, "combo": 0, "combo_t": 0.0, "loop": true,
		"unveiled": false, "awaken_used": false, "awaken_t": 0.0, "alt_dir": "",
		"stumble_t": randf_range(7.0, 12.0), "frozen": 0.0, "freeze_applied": false,
		"dir_log": [], "last_rel": 0, "last_vert": 0,
		"is_ai": false, "ai_timer": 0.6, "ai_block": 0.0, "ai_move": 0.0,
		"root": root, "sprite": spr, "shadow": shadow, "aura": aura,
		"parry_tex": null, "juggled": 0,
	}
	_set_anim(f, "idle", true, true)
	return f


func _set_anim(f: Dictionary, name: String, loop: bool, force: bool = false) -> void:
	if not force and str(f.anim) == name:
		return
	var dir := str(f.stat.dir)
	var file_name := name
	if str(f.alt_dir) != "" and f.unveiled and (name == "idle" or name.begins_with("walk")):
		var alt_path := "res://asset/sprite/%s/%s-alt.png" % [dir, name]
		if ResourceLoader.exists(alt_path):
			file_name = name + "-alt"
	if str(f.alt_dir) != "" and f.unveiled and str(f.id) == "wolkai":
		dir = "wolkai-wolf"
		file_name = name
	var path := "res://asset/sprite/%s/%s.png" % [dir, file_name]
	if not ResourceLoader.exists(path):
		path = "res://asset/sprite/%s/idle.png" % dir
	var tex: Texture2D = load(path) as Texture2D
	f.sprite.texture = tex
	f.frames = maxi(1, int(tex.get_width() / FRAME))
	f.sprite.hframes = f.frames
	f.sprite.frame = 0
	f.anim = name
	f.anim_t = 0.0
	f.loop = loop


func _parry_tex(f: Dictionary) -> Texture2D:
	if f.parry_tex != null:
		return f.parry_tex
	var dir := str(f.stat.dir)
	if f.unveiled and str(f.id) == "wolkai":
		dir = "wolkai-wolf"
	var path := "res://asset/sprite/%s/parry.png" % dir
	if not ResourceLoader.exists(path):
		path = "res://asset/sprite/%s/idle.png" % dir
	f.parry_tex = load(path) as Texture2D
	return f.parry_tex


func other(f: Dictionary) -> Dictionary:
	return E if int(f.side) == 0 else P


func _prune_log(f: Dictionary) -> void:
	var keep: Array = []
	for e in f.dir_log:
		if current_time - float(e.t) <= 0.75:
			keep.append(e)
	f.dir_log = keep


func _record_dir(f: Dictionary, d: int) -> void:
	if d == 0:
		return
	_prune_log(f)
	if not f.dir_log.is_empty():
		var last: Dictionary = f.dir_log[f.dir_log.size() - 1]
		if int(last.d) == d and current_time - float(last.t) < 0.10:
			last.t = current_time
			return
	f.dir_log.append({"d": d, "t": current_time})


func _motion(f: Dictionary, pattern: Array) -> bool:
	_prune_log(f)
	if f.dir_log.size() < pattern.size():
		return false
	var start: int = f.dir_log.size() - pattern.size()
	for i in range(pattern.size()):
		if int(f.dir_log[start + i].d) != int(pattern[i]):
			return false
	return true


# ------------------------------------------------------------------ input ---
func _pad_edge(btn: int) -> bool:
	var now := game_state.pad_down(btn)
	var was := bool(pad_prev.get(btn, false))
	pad_prev[btn] = now
	return now and not was


func _atk_held(key: String) -> bool:
	match key:
		"a":
			return game_state.pad_down(JOY_BUTTON_A) or Input.is_action_pressed("punch")
		"b":
			return game_state.pad_down(JOY_BUTTON_B) or Input.is_action_pressed("kick")
		"x":
			return game_state.pad_down(JOY_BUTTON_X) or Input.is_action_pressed("heavy")
		"y":
			return game_state.pad_down(JOY_BUTTON_Y) or Input.is_action_pressed("high")
	return false


func _chord(edges: Dictionary) -> String:
	var order := [
		{"keys": ["a", "x", "y"], "move": "super"},
		{"keys": ["x", "a"], "move": "special"},
		{"keys": ["x", "y"], "move": "launcher"},
		{"keys": ["b", "y"], "move": "counter"},
		{"keys": ["a", "b"], "move": "slide"},
	]
	for item in order:
		var keys: Array = item["keys"]
		var ok := true
		var fresh := false
		for k in keys:
			if not _atk_held(str(k)):
				ok = false
				break
			if edges.has(str(k)):
				fresh = true
		if not ok or not fresh:
			continue
		if str(item["move"]) == "super" and float(P.meter) < METER_MAX:
			continue
		return str(item["move"])
	return ""


func player_input(delta: float) -> void:
	var pad_a := _pad_edge(JOY_BUTTON_A)
	var pad_b := _pad_edge(JOY_BUTTON_B)
	var pad_x := _pad_edge(JOY_BUTTON_X)
	var pad_y := _pad_edge(JOY_BUTTON_Y)
	var pad_lb := _pad_edge(JOY_BUTTON_LEFT_SHOULDER)
	var pad_rb := _pad_edge(JOY_BUTTON_RIGHT_SHOULDER)
	var l2 := game_state.pad_trigger(JOY_AXIS_TRIGGER_LEFT) > 0.4
	var r2 := game_state.pad_trigger(JOY_AXIS_TRIGGER_RIGHT) > 0.4
	var l2_edge := l2 and not l2_prev
	var r2_edge := r2 and not r2_prev
	var both := (l2_edge and r2) or (r2_edge and l2)
	l2_prev = l2
	r2_prev = r2
	var shift_space := Input.is_key_pressed(KEY_SHIFT) and Input.is_key_pressed(KEY_SPACE)
	var awaken_pressed := both or (shift_space and not ss_prev) or Input.is_action_just_pressed("unveil") or (pad_lb and pad_rb)
	ss_prev = shift_space

	var ax := Input.get_axis("move_left", "move_right")
	if absf(ax) < 0.12:
		ax = game_state.pad_axis(JOY_AXIS_LEFT_X)
	if absf(ax) < 0.12:
		ax = game_state.pad_hat_x()
	var dpad := float(int(game_state.pad_down(JOY_BUTTON_DPAD_RIGHT)) - int(game_state.pad_down(JOY_BUTTON_DPAD_LEFT)))
	if absf(ax) < 0.12:
		ax = dpad
	var down := Input.is_action_pressed("move_down")
	if not down:
		down = game_state.pad_down(JOY_BUTTON_DPAD_DOWN) or game_state.pad_hat_y() > 0.55
	var up := Input.is_action_pressed("move_up")
	if not up:
		up = game_state.pad_down(JOY_BUTTON_DPAD_UP) or game_state.pad_hat_y() < -0.55
	P.move_dir = ax

	if over or P.state == "ko":
		return
	P.parry_cd = maxf(0.0, P.parry_cd - delta)

	var busy: bool = P.state == "attack" or P.state == "hit" or P.state == "unveil" or P.state == "super"
	if busy:
		up_prev = up
		return

	var rel := 0
	if absf(ax) > 0.3:
		rel = 1 if ax * float(P.facing) > 0.0 else -1
	var vert := 0
	if down:
		vert = 2
	elif up:
		vert = 3
	if rel != 0 and rel != int(P.last_rel):
		_record_dir(P, rel)
	if vert != 0 and vert != int(P.last_vert):
		_record_dir(P, vert)
	P.last_rel = rel
	P.last_vert = vert

	var guard := Input.is_action_pressed("guard") or game_state.pad_down(JOY_BUTTON_LEFT_SHOULDER)
	var back_held := false
	var o: Dictionary = other(P)
	if absf(float(o.x) - float(P.x)) > 1.0:
		var away := -signf(float(o.x) - float(P.x))
		back_held = (away > 0.0 and ax > 0.5) or (away < 0.0 and ax < -0.5)
	var phasing: bool = P.state == "parry" or P.state == "parry_ok"
	P.blocking = (guard or back_held) and P.on_ground and not phasing
	P.guard = guard

	if awaken_pressed:
		_start_unveil(P)
		return
	if phasing:
		up_prev = up
		return
	if l2_edge:
		if not r2:
			_start_parry(P)
		return
	if Input.is_action_just_pressed("parry") or pad_rb:
		_start_parry(P)
		return

	P.crouch = down and P.on_ground

	if up and not up_prev and P.on_ground and not P.crouch:
		P.vy = JUMP_V
		P.on_ground = false
		P.state = "air"
		_set_anim(P, "jump", true)
	up_prev = up

	var edges := {}
	if pad_a or Input.is_action_just_pressed("punch"):
		edges["a"] = true
	if pad_b or Input.is_action_just_pressed("kick"):
		edges["b"] = true
	if pad_x or Input.is_action_just_pressed("heavy"):
		edges["x"] = true
	if pad_y or Input.is_action_just_pressed("high"):
		edges["y"] = true
	if edges.is_empty():
		return

	var combo := _chord(edges)
	if combo != "":
		_start_move(P, combo)
		P.dir_log.clear()
		return

	var btn := "jab"
	if edges.has("x"):
		btn = "punch"
	elif edges.has("y"):
		btn = "heavy"
	elif edges.has("b"):
		btn = "kick"
	_try_attack(P, btn)


func _try_attack(f: Dictionary, btn: String) -> void:
	if not f.on_ground:
		_start_move(f, "air_high" if btn == "heavy" else "air")
		return
	if btn == "heavy" and bool(f.crouch):
		_start_move(f, "upper")
		f.dir_log.clear()
		return
	if btn == "punch" and f.meter >= METER_MAX and _motion(f, [1, 1]):
		_start_move(f, "super")
		f.dir_log.clear()
		return
	if _motion(f, [-1, 1]) and btn == "punch":
		_start_move(f, "special")
		f.dir_log.clear()
		return
	if _motion(f, [-1, 1]) and btn == "kick":
		_start_move(f, "launcher")
		f.dir_log.clear()
		return
	if _motion(f, [1, 1]) and btn == "punch":
		_start_move(f, "rush")
		f.dir_log.clear()
		return
	if _motion(f, [2, -1]) and btn == "kick":
		_start_move(f, "slide")
		f.dir_log.clear()
		return
	if _motion(f, [-1, -1]) and btn == "kick":
		_start_move(f, "counter")
		f.dir_log.clear()
		return
	_start_move(f, btn)
	f.dir_log.clear()


# ------------------------------------------------------------------ moves ---
func _start_move(f: Dictionary, key: String) -> void:
	if over or f.state == "ko" or f.state == "hit" or f.state == "attack" or f.state == "unveil" or f.state == "super" or f.state == "parry" or f.state == "parry_ok":
		return
	if not f.on_ground and key != "air" and key != "air_high":
		return
	var set: Dictionary = movesets[str(f.id)]
	if not set.has(key):
		return
	var a: Dictionary = set[key]
	if bool(a.get("super", false)):
		if f.meter < METER_MAX:
			return
		f.meter = 0.0
	f.state = "attack"
	f.attack = a
	f.atk_t = 0.0
	f.hit_index = 0
	f.hit_done = []
	f.move_applied = false
	f.hit_landed = false
	f.move_dir = 0.0
	f.crouch = false
	f.blocking = false
	if float(a.get("invuln", 0.0)) > 0.0:
		f.invuln = maxf(float(f.invuln), float(a.invuln))
	_set_anim(f, str(a.anim), false, true)
	if bool(a.get("dash", 0.0)) or str(a.kind) == "dash":
		f.move_applied = false


func _start_parry(f: Dictionary) -> void:
	if over or not f.on_ground or f.parry_cd > 0.0:
		return
	if f.state == "attack" or f.state == "hit" or f.state == "parry" or f.state == "unveil" or f.state == "super":
		return
	f.state = "parry"
	f.parry_win = 0.24
	f.parry_t = 0.5
	f.parry_cd = 0.55
	f.blocking = false
	f.guard = false
	# Full-height ghost: no pose swap, no shrinking. The body stays whole
	# and turns translucent while it phases through everything.
	_set_anim(f, "idle", true)
	f.sprite.modulate = Color(0.72, 0.88, 1.0, 0.55)
	f.aura.color = Color(f.stat.accent.r, f.stat.accent.g, f.stat.accent.b, 0.35)
	f.anim = "parry"
	f.anim_t = 0.0
	_spark(float(f.x), float(f.y) - 100.0, Color(0.8, 0.95, 1.0), 0.9)


func _end_parry(f: Dictionary) -> void:
	f.state = "idle"
	f.sprite.modulate = Color(1, 1, 1, 1)
	if f.unveiled:
		f.aura.color = Color(f.stat.accent.r, f.stat.accent.g, f.stat.accent.b, 0.32)
	else:
		f.aura.color = Color(f.stat.accent.r, f.stat.accent.g, f.stat.accent.b, 0.0)
	_set_anim(f, "idle", true, true)


func _start_unveil(f: Dictionary) -> void:
	if over or f.awaken_used or not f.on_ground:
		return
	if f.state == "attack" or f.state == "hit" or f.state == "ko" or f.state == "unveil" or f.state == "super":
		return
	f.state = "unveil"
	f.awaken_used = true
	f.awaken_t = 0.7
	f.invuln = 0.75
	f.move_dir = 0.0
	f.crouch = false
	f.blocking = false
	_set_anim(f, "unveil", false, true)
	_show_banner(str(f.stat.awaken), 0.8)
	_spawn_burst(f, f.stat.accent, 1.2)


func _apply_unveil(f: Dictionary) -> void:
	f.unveiled = true
	f.power = float(f.power) * 1.22
	f.base_speed = float(f.base_speed) * 1.12
	if str(f.id) == "wolkai":
		f.alt_dir = "wolkai-wolf"
		f.base_speed = 380.0
		f.power = float(f.power) * 1.18
		f.aura.scale = Vector2(1.2, 1.2)
	else:
		f.alt_dir = str(f.stat.dir)
	f.aura.color = Color(f.stat.accent.r, f.stat.accent.g, f.stat.accent.b, 0.32)
	_spawn_burst(f, f.stat.accent, 1.6)
	shake = maxf(shake, 8.0)


func _start_super(f: Dictionary) -> void:
	if f.meter < METER_MAX:
		return
	_start_move(f, "super")


# ---------------------------------------------------------------- updates ---
func _update_fighter(f: Dictionary, delta: float) -> void:
	f.land = maxf(0.0, float(f.land) - delta * 5.5)
	if f.state == "ko":
		if not bool(f.on_ground):
			f.air_lock = 0.0
			f.vy = float(f.vy) + GRAVITY * delta
			f.y = float(f.y) + float(f.vy) * delta
			if float(f.y) >= GROUND_Y:
				f.y = GROUND_Y
				f.vy = 0.0
				f.on_ground = true
		_update_sprite(f)
		return
	if float(f.frozen) > 0.0:
		f.frozen = maxf(0.0, float(f.frozen) - delta)
		_update_sprite(f)
		return
	if float(f.invuln) > 0.0:
		f.invuln = maxf(0.0, float(f.invuln) - delta)

	if not f.on_ground:
		if float(f.air_lock) > 0.0:
			f.air_lock = maxf(0.0, float(f.air_lock) - delta)
			f.vy = lerpf(float(f.vy), -45.0, minf(1.0, 7.0 * delta))
			f.y = float(f.y) + float(f.vy) * delta
			f.y = clampf(float(f.y), 340.0, GROUND_Y)
			if float(f.air_lock) <= 0.0:
				f.vy = maxf(float(f.vy), 150.0)
		else:
			f.vy = float(f.vy) + GRAVITY * delta
			f.y = float(f.y) + float(f.vy) * delta
		if float(f.y) >= GROUND_Y:
			f.y = GROUND_Y
			f.vy = 0.0
			f.on_ground = true
			f.air_lock = 0.0
			f.land = 1.0
			if f.state == "hit" and f.stun <= 0.0:
				f.state = "idle"

	if f.state != "attack" and f.state != "hit" and f.state != "parry" and f.state != "parry_ok" and f.state != "unveil" and f.state != "super":
		var o: Dictionary = other(f)
		if absf(float(o.x) - float(f.x)) > 1.0:
			f.facing = 1 if float(o.x) >= float(f.x) else -1

	match str(f.state):
		"hit":
			_update_hit_state(f, delta)
			_update_sprite(f)
			return
		"parry":
			f.parry_win = maxf(0.0, f.parry_win - delta)
			f.parry_t = maxf(0.0, f.parry_t - delta)
			f.x = clampf(float(f.x) + float(f.move_dir) * float(f.base_speed) * 1.0 * delta, LEFT, RIGHT)
			if f.parry_t <= 0.0:
				_end_parry(f)
			_update_sprite(f)
			return
		"parry_ok":
			f.parry_t = maxf(0.0, f.parry_t - delta)
			f.x = clampf(float(f.x) + float(f.move_dir) * float(f.base_speed) * 1.0 * delta, LEFT, RIGHT)
			if f.parry_t <= 0.0:
				_end_parry(f)
			_update_sprite(f)
			return
		"unveil":
			f.awaken_t = maxf(0.0, f.awaken_t - delta)
			if f.awaken_t <= 0.0:
				_apply_unveil(f)
				f.state = "idle"
				_set_anim(f, "idle", true, true)
			else:
				_advance_anim(f, delta, 10.0)
			_update_sprite(f)
			return
		"attack":
			_update_attack(f, delta)
			_update_sprite(f)
			return
		"super":
			_update_super(f, delta)
			_update_sprite(f)
			return

	var speed := float(f.base_speed)
	if bool(f.crouch):
		speed = 0.0
	f.x = clampf(float(f.x) + float(f.move_dir) * speed * delta, LEFT, RIGHT)

	if not f.on_ground:
		f.state = "air"
	elif bool(f.crouch):
		f.state = "crouch"
	elif bool(f.blocking):
		f.state = "block"
	elif absf(float(f.move_dir)) > 0.1:
		f.state = "walk"
	else:
		f.state = "idle"

	match str(f.state):
		"air":
			_set_anim(f, "jump", true)
		"crouch":
			_set_anim(f, "crouch", true)
		"block":
			_set_anim(f, "block", true)
		"walk":
			if signf(float(f.move_dir)) == float(f.facing):
				_set_anim(f, "walk-forward", true)
			else:
				_set_anim(f, "walk-back", true)
		_:
			_set_anim(f, "idle", true)
	_advance_anim(f, delta, ANIM_FPS)
	_update_sprite(f)
	_stumble_check(f, delta)


func _advance_anim(f: Dictionary, delta: float, fps: float) -> void:
	f.anim_t = float(f.anim_t) + delta
	if int(f.frames) > 1:
		f.sprite.frame = int(float(f.anim_t) * fps) % int(f.frames)


func _update_hit_state(f: Dictionary, delta: float) -> void:
	f.stun = float(f.stun) - delta
	f.anim_t = float(f.anim_t) + delta
	if int(f.frames) > 1:
		f.sprite.frame = mini(int(f.frames) - 1, int(float(f.anim_t) * 10.0))
	if float(f.stun) <= 0.0 and f.on_ground:
		f.state = "idle"


func _update_attack(f: Dictionary, delta: float) -> void:
	var a: Dictionary = f.attack
	if a.is_empty():
		f.state = "idle"
		return
	var total: float = float(a.startup) + float(a.active) + float(a.recovery)
	f.atk_t = float(f.atk_t) + delta
	var prog: float = clampf(float(f.atk_t) / maxf(0.001, total), 0.0, 0.999)
	if int(f.frames) > 1:
		f.sprite.frame = int(prog * float(f.frames))

	if bool(a.get("dash", false)) or str(a.kind) == "dash":
		if float(f.atk_t) < float(a.startup) + float(a.active):
			var spd: float = float(a.get("dash", 200.0)) * 2.2
			f.x = clampf(float(f.x) + float(f.facing) * spd * delta, LEFT, RIGHT)

	if float(f.atk_t) >= float(a.startup) and not bool(f.move_applied):
		f.move_applied = true
		_execute_hit(f, a)
		if bool(a.get("super", false)):
			_flash(Color(f.stat.accent.r, f.stat.accent.g, f.stat.accent.b, 0.3))
			if str(a.kind) == "time":
				var o: Dictionary = other(f)
				o.frozen = 1.5
				_show_banner("TIME STOP", 1.2)
	if bool(a.get("super", false)):
		_update_super_hits(f, a, delta)
	if float(f.atk_t) >= total:
		if not bool(f.hit_landed):
			var oo: Dictionary = other(f)
			if float(oo.air_lock) > 0.0:
				oo.air_lock = 0.0
		f.state = "idle"
		f.attack = {}

	if f.state == "attack":
		_update_sprite(f)


func _update_super(f: Dictionary, delta: float) -> void:
	var a: Dictionary = f.attack
	if a.is_empty():
		f.state = "idle"
		return
	f.atk_t = float(f.atk_t) + delta
	var prog: float = clampf(float(f.atk_t) / 1.5, 0.0, 1.0)
	if int(f.frames) > 1:
		f.sprite.frame = int(prog * float(f.frames - 1))
	if not bool(f.move_applied):
		f.move_applied = true
		_flash(Color(f.stat.accent.r, f.stat.accent.g, f.stat.accent.b, 0.25))
		if str(a.kind) == "beam":
			_spawn_beam(f, 640.0, f.stat.accent)
		if str(a.kind) == "time":
			var o: Dictionary = other(f)
			o.frozen = 1.6
			_show_banner("TIME STOP", 1.2)
	_update_super_hits(f, a, delta)
	if float(f.atk_t) >= 1.5:
		if not bool(f.hit_landed):
			var oo2: Dictionary = other(f)
			if float(oo2.air_lock) > 0.0:
				oo2.air_lock = 0.0
		f.state = "idle"
		f.attack = {}


func _update_super_hits(f: Dictionary, a: Dictionary, delta: float) -> void:
	var next_t: float = float(a.startup) + float(f.hit_index) * float(a.interval)
	if float(f.hit_index) >= int(a.hits):
		return
	if float(f.atk_t) < next_t:
		return
	f.hit_index += 1
	var o: Dictionary = other(f)
	var d: float = absf(float(o.x) - float(f.x))
	var reach: float = float(a.range) * (1.0 if str(a.kind) == "beam" else RANGE_K)
	if str(a.kind) == "beam":
		reach = float(a.range)
	if d <= reach and o.state != "ko":
		var one := a.duplicate(true)
		one["dmg"] = float(a.dmg)
		one["stun"] = 0.35
		one["kb"] = 6.0
		one["launch"] = 0.0
		one["height"] = "mid"
		_apply_hit(f, o, one)
	_spark(float(f.x) + float(f.facing) * 120.0, float(f.y) - 110.0,
		f.stat.accent, 1.0)


func _execute_hit(f: Dictionary, a: Dictionary) -> void:
	var o: Dictionary = other(f)
	if o.state == "ko":
		return
	if str(a.kind) == "projectile":
		_spawn_projectile(f, a)
		return
	if str(a.kind) == "beam":
		_spawn_beam(f, float(a.range), f.stat.accent)
		if absf(float(o.x) - float(f.x)) <= float(a.range):
			_apply_hit(f, o, a)
		return
	var d: float = absf(float(o.x) - float(f.x))
	if d > float(a.range) * RANGE_K:
		_spark(float(f.x) + float(f.facing) * 110.0, float(f.y) - 110.0,
			Color(0.7, 0.75, 0.85, 0.5), 0.4)
		return
	if str(a.height) == "high" and bool(o.crouch):
		return
	if str(a.height) == "low" and not bool(o.on_ground) and float(o.air_lock) <= 0.0:
		return
	_apply_hit(f, o, a)


func _apply_hit(attacker: Dictionary, defender: Dictionary, a: Dictionary) -> void:
	if defender.state == "ko" or defender.state == "unveil":
		return
	if float(defender.invuln) > 0.0:
		return
	if defender.state == "parry":
		if float(defender.parry_win) > 0.0:
			_parry_success(defender, attacker)
		return
	if defender.state == "parry_ok":
		return
	var blocked := _is_blocking(defender, attacker)
	var dmg: float = float(a.dmg) * float(attacker.power)
	if attacker.unveiled:
		dmg *= 1.15
	dmg *= maxf(0.4, 1.0 - 0.08 * float(attacker.combo))
	if blocked:
		defender.hp = maxf(0.0, float(defender.hp) - 1.0)
		defender.stun = maxf(float(defender.stun), 0.12)
		defender.x = clampf(float(defender.x) + float(attacker.facing) * 14.0, LEFT, RIGHT)
		_spark((float(attacker.x) + float(defender.x)) * 0.5,
			float(defender.y) - 112.0, Color(0.5, 0.9, 1.0), 0.6)
		attacker.meter = minf(METER_MAX, float(attacker.meter) + 4.0)
		defender.meter = minf(METER_MAX, float(defender.meter) + 2.0)
		attacker.combo = 0
		shake = maxf(shake, 2.0)
		_update_hud()
		return

	defender.hp = maxf(0.0, float(defender.hp) - dmg)
	defender.stun = float(a.stun)
	defender.state = "hit"
	defender.attack = {}
	defender.anim_t = 0.0
	defender.hit_done = []
	attacker.hit_landed = true
	if float(a.get("air_launch", 0.0)) > 0.0:
		defender.vy = -float(a.air_launch)
		defender.on_ground = false
		defender.air_lock = float(a.get("air_lock", 1.15))
		defender.juggled = 0
		_flash(Color(1, 1, 1, 0.5))
		_spawn_burst(defender, Color(1, 1, 1, 1), 1.5)
		_show_banner("SKY FLASH", 0.5)
	elif float(a.launch) > 0.0:
		defender.vy = -float(a.launch)
		defender.on_ground = false
		defender.juggled = 0
		if float(defender.air_lock) > 0.0:
			defender.air_lock = maxf(float(defender.air_lock), 1.0)
	elif not bool(defender.on_ground):
		defender.juggled = int(defender.juggled) + 1
		defender.vy = minf(float(defender.vy), -260.0)
		if float(defender.air_lock) > 0.0:
			defender.air_lock = maxf(float(defender.air_lock), 1.0)
			defender.vy = minf(float(defender.vy), -220.0)
		if int(defender.juggled) > 5 and float(defender.air_lock) <= 0.0:
			defender.vy = 180.0
	defender.x = clampf(float(defender.x) + float(attacker.facing) * float(a.kb) * RANGE_K, LEFT, RIGHT)
	_set_anim(defender, "hurt", false, true)
	defender.sprite.modulate = Color(1.0, 0.45, 0.45, 1.0)
	var tw := create_tween()
	tw.tween_property(defender.sprite, "modulate", Color(1, 1, 1, 1), 0.18)

	if float(attacker.combo_t) > 0.0:
		attacker.combo = int(attacker.combo) + 1
	else:
		attacker.combo = 1
	attacker.combo_t = 1.15
	attacker.meter = minf(METER_MAX, float(attacker.meter) + dmg * 0.9)
	defender.meter = minf(METER_MAX, float(defender.meter) + dmg * 0.5)

	_spark((float(attacker.x) + float(defender.x)) * 0.5,
		float(defender.y) - 108.0, Color(1.0, 0.78, 0.35), 1.0)
	_spark((float(attacker.x) + float(defender.x)) * 0.5,
		float(defender.y) - 92.0, Color(0.4, 0.85, 1.0), 0.7)
	_damage_number(float(defender.x), float(defender.y) - 150.0, int(ceil(dmg)))
	shake = maxf(shake, 7.0)
	_update_hud()
	_check_ko()


func _parry_success(defender: Dictionary, attacker: Dictionary) -> void:
	defender.state = "parry_ok"
	defender.parry_t = 0.35
	defender.invuln = 0.35
	defender.attack = {}
	defender.combo = 0
	attacker.state = "hit"
	attacker.stun = 0.5
	attacker.attack = {}
	attacker.anim_t = 0.0
	_set_anim(attacker, "hurt", false, true)
	attacker.x = clampf(float(attacker.x) - float(attacker.facing) * 26.0, LEFT, RIGHT)
	defender.meter = minf(METER_MAX, float(defender.meter) + 18.0)
	_spark(float(defender.x), float(defender.y) - 120.0, Color(1.0, 1.0, 1.0), 1.8)
	_spark(float(defender.x), float(defender.y) - 100.0, defender.stat.accent, 1.2)
	_show_banner("PARRY!", 0.6)
	shake = maxf(shake, 10.0)
	for pr in projectiles:
		if pr.owner == attacker:
			pr.node.queue_free()
			pr.dead = true
	_update_hud()


func _is_blocking(f: Dictionary, attacker: Dictionary) -> bool:
	if not f.on_ground:
		return false
	if f.state == "attack" or f.state == "hit" or f.state == "ko" or f.state == "parry" or f.state == "unveil" or f.state == "super":
		return false
	if bool(f.guard):
		return true
	var away := -signf(float(attacker.x) - float(f.x))
	if f.is_ai:
		return float(f.ai_block) > 0.0
	if away > 0.0:
		return Input.is_action_pressed("move_right") or game_state.pad_down(JOY_BUTTON_DPAD_RIGHT) or game_state.pad_hat_x() > 0.5
	if away < 0.0:
		return Input.is_action_pressed("move_left") or game_state.pad_down(JOY_BUTTON_DPAD_LEFT) or game_state.pad_hat_x() < -0.5
	return false


# -------------------------------------------------------------------- AI ----
func ai_update(delta: float) -> void:
	if not E.is_ai:
		return
	if over or E.state == "ko" or E.state == "hit" or E.state == "attack" or E.state == "unveil" or E.state == "super" or E.state == "parry_ok":
		return
	E.ai_timer = float(E.ai_timer) - delta
	E.parry_cd = maxf(0.0, float(E.parry_cd) - delta)
	var dist: float = absf(float(P.x) - float(E.x))
	var dir_to: float = signf(float(P.x) - float(E.x))
	E.blocking = float(E.ai_block) > 0.0

	if P.state == "attack" and dist < 240.0 and E.state == "idle" and randf() < 0.009:
		_start_parry(E)
		return

	if float(E.ai_timer) > 0.0:
		E.move_dir = -dir_to if float(E.ai_block) > 0.0 else float(E.ai_move)
		E.ai_block = maxf(0.0, float(E.ai_block) - delta)
		E.blocking = float(E.ai_block) > 0.0
		return

	E.ai_block = 0.0
	E.ai_move = 0.0
	E.ai_timer = randf_range(0.2, 0.5)
	var r := randf()

	if E.meter >= METER_MAX and dist < 300.0 and r < 0.25:
		_start_move(E, "super")
		return
	if not bool(E.awaken_used) and float(E.hp) < float(E.max_hp) * 0.5 and dist < 260.0 and r < 0.12:
		_start_unveil(E)
		return

	if dist > 520.0:
		if r < 0.42:
			E.ai_move = dir_to
		elif r < 0.78:
			_start_move(E, "special")
		else:
			E.ai_move = dir_to
	elif dist > 280.0:
		if r < 0.36:
			_start_move(E, "rush")
		elif r < 0.58:
			_start_move(E, "special")
		elif r < 0.76:
			E.ai_move = dir_to
		else:
			E.ai_block = 0.35
			E.ai_move = -dir_to
	else:
		if r < 0.42:
			_start_move(E, "punch")
		elif r < 0.60:
			_start_move(E, "kick")
		elif r < 0.70:
			_start_move(E, "heavy")
		elif r < 0.80:
			_start_move(E, "launcher")
		elif r < 0.9:
			_start_move(E, "slide")
		else:
			E.ai_block = 0.4
			E.ai_move = -dir_to
	E.move_dir = float(E.ai_move)


# ------------------------------------------------------------------- fx -----
func _spark(x: float, y: float, col: Color, power: float) -> void:
	var n := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(10):
		var ang := TAU * i / 10.0
		var rr := 16.0 if i % 2 == 0 else 5.0
		pts.append(Vector2(cos(ang), sin(ang)) * rr * power)
	n.polygon = pts
	n.color = col
	n.position = Vector2(x, y)
	$Fighters.add_child(n)
	var tw := create_tween()
	tw.tween_property(n, "scale", Vector2(2.6, 2.6), 0.2)
	tw.parallel().tween_property(n, "modulate:a", 0.0, 0.2)
	tw.tween_callback(n.queue_free)


func _spawn_burst(f: Dictionary, col: Color, power: float) -> void:
	for i in range(14):
		var ang := TAU * i / 14.0
		_spark(float(f.x) + cos(ang) * 34.0, float(f.y) - 96.0 + sin(ang) * 40.0,
			col, 0.7 + power * 0.3)


func _damage_number(x: float, y: float, value: int) -> void:
	var lb := Label.new()
	lb.text = "-%d" % value
	lb.position = Vector2(x - 22.0, y)
	lb.add_theme_font_size_override("font_size", 22)
	lb.add_theme_color_override("font_color", Color(1.0, 0.9, 0.5))
	lb.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	lb.add_theme_constant_override("outline_size", 4)
	$Fighters.add_child(lb)
	var tw := create_tween()
	tw.tween_property(lb, "position:y", y - 40.0, 0.5)
	tw.parallel().tween_property(lb, "modulate:a", 0.0, 0.5)
	tw.tween_callback(lb.queue_free)


func shade_col(c: Color, f: float) -> Color:
	return Color(clampf(c.r * f, 0.0, 1.0), clampf(c.g * f, 0.0, 1.0),
		clampf(c.b * f, 0.0, 1.0), c.a)


func _spawn_projectile(f: Dictionary, a: Dictionary) -> void:
	var n := Node2D.new()
	var col: Color = a.get("color", Color.WHITE)
	var kind := str(a.get("proj", "orb"))
	var radius := 12.0
	if kind == "rocket":
		var body := Polygon2D.new()
		body.polygon = PackedVector2Array([Vector2(-16, -7), Vector2(10, -7), Vector2(18, 0), Vector2(10, 7), Vector2(-16, 7)])
		body.color = col
		n.add_child(body)
		var flame := Polygon2D.new()
		flame.polygon = PackedVector2Array([Vector2(-17, -5), Vector2(-30, 0), Vector2(-17, 5)])
		flame.color = Color(1.0, 0.55, 0.15, 0.95)
		n.add_child(flame)
	elif kind == "hand" or kind == "head":
		var spr := Sprite2D.new()
		spr.texture = load("res://asset/sprite/fore/%s.png" % kind)
		spr.scale = Vector2(1.3, 1.3)
		n.add_child(spr)
		radius = 16.0
	elif kind == "wolf":
		var head := Polygon2D.new()
		head.polygon = PackedVector2Array([
			Vector2(-16, 2), Vector2(-10, -12), Vector2(-2, -6), Vector2(8, -13),
			Vector2(16, -2), Vector2(12, 8), Vector2(0, 12), Vector2(-10, 10)])
		head.color = col
		n.add_child(head)
		var eye := Polygon2D.new()
		eye.polygon = PackedVector2Array([Vector2(6, -4), Vector2(10, -3), Vector2(7, -1)])
		eye.color = Color(0.4, 1.0, 0.7)
		n.add_child(eye)
		radius = 16.0
	elif kind == "ball":
		radius = float(a.get("radius", 20.0))
		var halo := Polygon2D.new()
		var hp := PackedVector2Array()
		for i in range(24):
			var ang := TAU * i / 24.0
			hp.append(Vector2(cos(ang) * (radius + 7.0), sin(ang) * (radius + 7.0)))
		halo.polygon = hp
		halo.color = Color(col.r, col.g, col.b, 0.22)
		n.add_child(halo)
		var shell := Polygon2D.new()
		var sp := PackedVector2Array()
		for i in range(24):
			var ang := TAU * i / 24.0
			sp.append(Vector2(cos(ang) * radius, sin(ang) * radius))
		shell.polygon = sp
		shell.color = shade_col(col, 0.62)
		n.add_child(shell)
		var flesh := Polygon2D.new()
		var fp := PackedVector2Array()
		for i in range(20):
			var ang := TAU * i / 20.0
			fp.append(Vector2(cos(ang) * radius * 0.74, sin(ang) * radius * 0.74))
		flesh.polygon = fp
		flesh.color = col
		n.add_child(flesh)
		var shine := Polygon2D.new()
		var shp := PackedVector2Array()
		for i in range(12):
			var ang := TAU * i / 12.0
			shp.append(Vector2(cos(ang) * radius * 0.3 - radius * 0.22,
				sin(ang) * radius * 0.3 - radius * 0.26))
		shine.polygon = shp
		shine.color = Color(0.9, 1.0, 0.8, 0.75)
		n.add_child(shine)
	elif kind == "acid":
		var blob := Polygon2D.new()
		var pts := PackedVector2Array()
		for i in range(16):
			var ang := TAU * i / 16.0
			var rr := 13.0 + 2.5 * sin(ang * 3.0)
			pts.append(Vector2(cos(ang) * rr, sin(ang) * rr))
		blob.polygon = pts
		blob.color = col
		n.add_child(blob)
		radius = 13.0
	else:
		var body := Polygon2D.new()
		var pts := PackedVector2Array()
		for i in range(18):
			var ang := TAU * i / 18.0
			pts.append(Vector2(cos(ang) * radius, sin(ang) * radius))
		body.polygon = pts
		body.color = col
		n.add_child(body)
		var rim := Polygon2D.new()
		var pts2 := PackedVector2Array()
		for i in range(18):
			var ang := TAU * i / 18.0
			pts2.append(Vector2(cos(ang) * (radius + 3.0), sin(ang) * (radius + 3.0)))
		rim.polygon = pts2
		rim.color = Color(col.r, col.g, col.b, 0.35)
		rim.show_behind_parent = true
		n.add_child(rim)
	n.position = Vector2(float(f.x) + float(f.facing) * 66.0, float(f.y) - 116.0)
	$Fighters.add_child(n)
	projectiles.append({
		"node": n, "owner": f, "dir": float(f.facing),
		"dmg": float(a.dmg), "stun": float(a.stun), "kb": float(a.kb),
		"height": str(a.height), "speed": float(a.get("speed", 800.0)),
		"life": 1.6, "radius": radius, "spin": 6.0, "dead": false,
	})


func _update_projectiles(delta: float) -> void:
	var alive: Array = []
	for pr in projectiles:
		if bool(pr.dead) or not is_instance_valid(pr.node):
			continue
		var n: Node2D = pr.node
		n.position.x += float(pr.dir) * float(pr.speed) * delta
		n.rotation += float(pr.spin) * delta
		pr.life = float(pr.life) - delta
		var d: Dictionary = other(pr.owner)
		var hit := false
		if d.state != "ko" and d.state != "unveil":
			if absf(float(n.position.x) - float(d.x)) < 54.0 + float(pr.radius):
				if float(d.y) - 172.0 < float(n.position.y) and float(n.position.y) < float(d.y) + 8.0:
					if d.state == "parry":
						if float(d.parry_win) > 0.0:
							_parry_success(d, pr.owner)
							hit = true
					elif d.state == "parry_ok":
						pass
					else:
						_apply_hit(pr.owner, d, {
							"dmg": pr.dmg, "stun": pr.stun, "kb": pr.kb,
							"height": pr.height, "launch": 0.0,
						})
						hit = true
		if hit or float(pr.life) <= 0.0 or float(n.position.x) < -120.0 or float(n.position.x) > 1270.0:
			n.queue_free()
		else:
			alive.append(pr)
	projectiles = alive


func _spawn_beam(f: Dictionary, length: float, col: Color) -> void:
	var y: float = float(f.y) - 116.0
	var x0: float = float(f.x) + float(f.facing) * 40.0
	var x1: float = x0 + float(f.facing) * length
	var n := ColorRect.new()
	n.color = Color(col.r, col.g, col.b, 0.7)
	n.position = Vector2(minf(x0, x1), y - 10.0)
	n.size = Vector2(absf(x1 - x0), 20.0)
	$Fighters.add_child(n)
	var core := ColorRect.new()
	core.color = Color(0.95, 0.98, 1.0, 0.95)
	core.position = Vector2(minf(x0, x1), y - 3.0)
	core.size = Vector2(absf(x1 - x0), 6.0)
	$Fighters.add_child(core)
	var tw := create_tween()
	tw.tween_property(n, "modulate:a", 0.0, 0.3)
	tw.parallel().tween_property(core, "modulate:a", 0.0, 0.3)
	tw.tween_callback(n.queue_free)
	tw.tween_callback(core.queue_free)
	shake = maxf(shake, 4.0)


func _flash(col: Color) -> void:
	flash.color = Color(col.r, col.g, col.b, 0.35)
	var tw := create_tween()
	tw.tween_property(flash, "color:a", 0.0, 0.25)


# ------------------------------------------------------------------ state ---
func _resolve_overlap() -> void:
	if str(P.state) == "parry" or str(P.state) == "parry_ok":
		return
	if str(E.state) == "parry" or str(E.state) == "parry_ok":
		return
	if absf(float(P.y) - float(E.y)) > AIR_CLEAR:
		return
	if absf(float(P.x) - float(E.x)) < GAP:
		var mid: float = (float(P.x) + float(E.x)) * 0.5
		if float(P.x) <= float(E.x):
			P.x = mid - GAP * 0.5
			E.x = mid + GAP * 0.5
		else:
			E.x = mid - GAP * 0.5
			P.x = mid + GAP * 0.5
		P.x = clampf(float(P.x), LEFT, RIGHT)
		E.x = clampf(float(E.x), LEFT, RIGHT)


func _stumble_check(f: Dictionary, delta: float) -> void:
	if round_pause > 0.0 or over:
		return
	if str(f.id) != "kinda":
		return
	if not (str(f.state) in ["idle", "walk", "crouch", "block"]):
		return
	f.stumble_t = float(f.stumble_t) - delta
	if float(f.stumble_t) > 0.0:
		return
	f.stumble_t = randf_range(7.0, 13.0)
	f.state = "hit"
	f.stun = 0.85
	f.hp = maxf(0.0, float(f.hp) - 2.0)
	f.anim_t = 0.0
	f.attack = {}
	f.on_ground = true
	f.vy = 0.0
	_set_anim(f, "hurt", false, true)
	_show_banner("KINDA STUMBLES", 0.7)
	_spark(float(f.x), float(f.y) - 30.0, Color(0.8, 0.7, 0.5), 0.8)
	_update_hud()
	_check_ko()


func _update_sprite(f: Dictionary) -> void:
	f.root.position = Vector2(float(f.x), float(f.y))
	var sy := SCALE
	var sx := SCALE * float(f.facing)
	var land := float(f.land)
	sy *= 1.0 - 0.14 * land
	sx *= 1.0 + 0.12 * land
	if not bool(f.on_ground) and float(f.air_lock) <= 0.0:
		var stretch := clampf(-float(f.vy) / 2600.0, -0.04, 0.10)
		sy *= 1.0 + stretch
		sx *= 1.0 - stretch * 0.55
	elif float(f.air_lock) > 0.0:
		sy *= 1.0 + 0.02 * sin(current_time * 9.0)
	f.sprite.scale = Vector2(sx, sy)

	var bob := 0.0
	var lean := 0.0
	if str(f.state) == "idle":
		bob = sin(current_time * 6.0 + float(f.side)) * 1.2
	elif str(f.state) == "walk":
		bob = absf(sin(current_time * 11.0)) * 2.2
		lean = 0.045 * signf(float(f.move_dir))
	elif str(f.state) == "attack":
		var a: Dictionary = f.attack
		var total: float = maxf(0.01, float(a.get("startup", 0.05)) + float(a.get("active", 0.05)))
		var p: float = clampf(float(f.atk_t) / total, 0.0, 1.0)
		lean = 0.075 * float(f.facing) * sin(p * PI)
	elif str(f.state) == "parry" or str(f.state) == "parry_ok":
		lean = -0.02 * float(f.facing)
	f.sprite.position = Vector2(0, -(FEET - 110.0) * sy + bob)
	var d := get_process_delta_time()
	f.sprite.rotation = lerpf(f.sprite.rotation, lean, minf(1.0, 14.0 * d))

	var h: float = clampf((GROUND_Y - float(f.y)) / 260.0, 0.0, 1.0)
	f.shadow.scale = Vector2(1.0 - 0.38 * h, 1.0 - 0.48 * h)
	f.shadow.modulate.a = 1.0 - 0.45 * h
	if f.aura.color.a > 0.0:
		var pulse := 1.0 + 0.06 * sin(current_time * 6.0 + float(f.side))
		f.aura.scale = Vector2(pulse, pulse)
	var gs := str(f.state)
	var dash := gs == "attack" and str(f.attack.get("kind", "")) == "dash"
	if gs == "parry" or gs == "parry_ok" or dash:
		f.ghost_t = float(f.ghost_t) - get_process_delta_time()
		if float(f.ghost_t) <= 0.0:
			f.ghost_t = 0.055
			_ghost(f)
	else:
		f.ghost_t = 0.0


func _ghost(f: Dictionary) -> void:
	var g := Sprite2D.new()
	g.texture = f.sprite.texture
	g.centered = true
	g.hframes = f.sprite.hframes
	g.vframes = f.sprite.vframes
	g.frame = f.sprite.frame
	g.scale = f.sprite.scale
	g.rotation = f.sprite.rotation
	g.position = f.root.position + f.sprite.position
	g.modulate = Color(f.stat.accent.r, f.stat.accent.g, f.stat.accent.b, 0.28)
	$Fighters.add_child(g)
	var tw := create_tween()
	tw.tween_property(g, "modulate:a", 0.0, 0.2)
	tw.tween_callback(g.queue_free)


func _check_ko() -> void:
	if over or round_pause > 0.0:
		return
	if float(E.hp) <= 0.0:
		E.state = "ko"
		_set_anim(E, "hurt", false, true)
		_end_round(P, "K.O.")
	elif float(P.hp) <= 0.0:
		P.state = "ko"
		_set_anim(P, "hurt", false, true)
		_end_round(E, "K.O.")


func _end_round(winner: Dictionary, reason: String) -> void:
	if over or round_pause > 0.0:
		return
	if winner.is_empty():
		round_draw = true
		match_winner = {}
		round_pause = 1.4
		for f in [P, E]:
			f.state = "idle"
			f.attack = {}
			f.move_dir = 0.0
			f.blocking = false
		_show_banner("DRAW — ROUND REPLAY", 1.2)
		return
	round_draw = false
	if int(winner.side) == 0:
		p_wins += 1
	else:
		e_wins += 1
	for f in [P, E]:
		if str(f.state) != "ko":
			f.state = "idle"
			f.attack = {}
			f.move_dir = 0.0
			f.blocking = false
	_show_banner("%s TAKES ROUND %d" % [str(winner.stat.name), round_num], 1.2)
	round_pause = 1.5
	if p_wins >= ROUNDS_TO_WIN or e_wins >= ROUNDS_TO_WIN:
		match_winner = winner
	_update_hud()


func _after_round() -> void:
	if not match_winner.is_empty():
		_finish(match_winner, "BEST OF FIVE  %d : %d" % [p_wins, e_wins])
		return
	if not round_draw:
		round_num += 1
	round_draw = false
	_reset_round()
	_show_banner("ROUND %d" % round_num, 1.0)


func _reset_round() -> void:
	timer = ROUND_TIME
	for pr in projectiles:
		if is_instance_valid(pr.node):
			pr.node.queue_free()
	projectiles.clear()
	_reset_fighter(P, 330.0, 1)
	_reset_fighter(E, 830.0, -1)
	timer_label.text = str(int(ROUND_TIME))
	_update_hud()


func _reset_fighter(f: Dictionary, x: float, facing: int) -> void:
	var stat: Dictionary = f.stat
	f.hp = float(stat.hp)
	f.max_hp = float(stat.hp)
	f.power = float(stat.power)
	f.base_speed = float(stat.speed)
	f.x = x
	f.y = GROUND_Y
	f.vy = 0.0
	f.on_ground = true
	f.state = "idle"
	f.stun = 0.0
	f.anim = ""
	f.anim_t = 0.0
	f.frames = 1
	f.attack = {}
	f.atk_t = 0.0
	f.hit_index = 0
	f.hit_done = []
	f.move_applied = false
	f.hit_landed = false
	f.move_dir = 0.0
	f.crouch = false
	f.blocking = false
	f.guard = false
	f.parry_win = 0.0
	f.parry_t = 0.0
	f.parry_cd = 0.0
	f.invuln = 0.0
	f.meter = 0.0
	f.combo = 0
	f.combo_t = 0.0
	f.unveiled = false
	f.awaken_used = false
	f.awaken_t = 0.0
	f.alt_dir = ""
	f.frozen = 0.0
	f.air_lock = 0.0
	f.juggled = 0
	f.land = 0.0
	f.facing = facing
	f.dir_log = []
	f.last_rel = 0
	f.last_vert = 0
	f.stumble_t = randf_range(7.0, 12.0)
	f.ai_timer = 0.6
	f.ai_block = 0.0
	f.ai_move = 0.0
	f.sprite.modulate = Color(1, 1, 1, 1)
	f.sprite.rotation = 0.0
	f.sprite.scale = Vector2(SCALE * facing, SCALE)
	f.aura.color = Color(stat.accent.r, stat.accent.g, stat.accent.b, 0.0)
	f.aura.scale = Vector2.ONE
	_set_anim(f, "idle", true, true)


func _finish(winner: Dictionary, reason: String) -> void:
	if over:
		return
	over = true
	result_layer.visible = true
	if winner.is_empty():
		result_label.text = "DRAW"
	else:
		result_label.text = "%s WINS THE MATCH" % str(winner.stat.name)
	var sub := result_layer.get_node_or_null("Panel/VBox/Reason") as Label
	if sub != null:
		sub.text = "%s  ·  %d : %d" % [reason, p_wins, e_wins]
	rematch_btn.grab_focus()
	shake = maxf(shake, 10.0)


func _on_restart() -> void:
	get_tree().reload_current_scene()


func _on_back() -> void:
	get_tree().change_scene_to_file("res://player.tscn")


# -------------------------------------------------------------------- HUD ---
func _label(text: String, pos: Vector2, size: Vector2, fsize: int,
		col: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var lb := Label.new()
	lb.text = text
	lb.position = pos
	lb.size = size
	lb.add_theme_font_size_override("font_size", fsize)
	lb.add_theme_color_override("font_color", col)
	lb.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	lb.add_theme_constant_override("outline_size", 3)
	lb.horizontal_alignment = align
	return lb


func _bar_style(col: Color, radius: int = 5) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(radius)
	return sb


func _make_bar(pos: Vector2, size: Vector2, col: Color, bg: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.position = pos
	b.size = size
	b.max_value = 100.0
	b.value = 100.0
	b.show_percentage = false
	b.add_theme_stylebox_override("background", _bar_style(bg, 6))
	b.add_theme_stylebox_override("fill", _bar_style(col, 6))
	return b


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "HUDLayer"
	add_child(layer)
	hud = Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(hud)

	var top := ColorRect.new()
	top.position = Vector2(0, 0)
	top.size = Vector2(1152, 108)
	top.color = Color(0.02, 0.03, 0.05, 0.62)
	hud.add_child(top)

	player_name = _label(str(P.stat.name), Vector2(40, 8), Vector2(440, 34), 28,
		P.stat.accent)
	opp_name = _label(str(E.stat.name), Vector2(672, 8), Vector2(440, 34), 28,
		E.stat.accent, HORIZONTAL_ALIGNMENT_RIGHT)
	hud.add_child(player_name)
	hud.add_child(opp_name)

	player_hp = _make_bar(Vector2(40, 42), Vector2(446, 24), Color(0.35, 0.9, 0.55),
		Color(0.08, 0.12, 0.1))
	opp_hp = _make_bar(Vector2(666, 42), Vector2(446, 24), Color(0.95, 0.42, 0.35),
		Color(0.14, 0.08, 0.08))
	opp_hp.fill_mode = ProgressBar.FILL_END_TO_BEGIN
	hud.add_child(player_hp)
	hud.add_child(opp_hp)

	player_hp_text = _label("100", Vector2(40, 42), Vector2(446, 24), 14,
		Color(1, 1, 1), HORIZONTAL_ALIGNMENT_RIGHT)
	opp_hp_text = _label("100", Vector2(666, 42), Vector2(446, 24), 14,
		Color(1, 1, 1), HORIZONTAL_ALIGNMENT_LEFT)
	hud.add_child(player_hp_text)
	hud.add_child(opp_hp_text)

	player_meter = _make_bar(Vector2(40, 70), Vector2(446, 8),
		Color(0.45, 0.75, 1.0), Color(0.06, 0.08, 0.12))
	opp_meter = _make_bar(Vector2(666, 70), Vector2(446, 8),
		Color(0.95, 0.65, 0.3), Color(0.12, 0.09, 0.06))
	hud.add_child(player_meter)
	hud.add_child(opp_meter)

	timer_label = _label("90", Vector2(531, 12), Vector2(90, 54), 40,
		Color(1, 1, 1), HORIZONTAL_ALIGNMENT_CENTER)
	hud.add_child(timer_label)

	round_label = _label("ROUND 1   0 : 0", Vector2(486, 66), Vector2(180, 18), 12,
		Color(0.78, 0.84, 0.95), HORIZONTAL_ALIGNMENT_CENTER)
	hud.add_child(round_label)

	loc_label = _label("LAVA", Vector2(0, 84), Vector2(1152, 20), 13,
		Color(1.0, 0.55, 0.3), HORIZONTAL_ALIGNMENT_CENTER)
	hud.add_child(loc_label)

	combo_label = _label("", Vector2(40, 84), Vector2(500, 24), 18,
		Color(1.0, 0.85, 0.4))
	hud.add_child(combo_label)

	controls_label = _label("A/D move · W jump · S crouch · back guard · J jab · K kick · L mid · I high · Q parry · Shift+Space awaken · Tab move list\nPAD: A jab · B kick · X mid · Y high · LB guard · L2 parry · L2+R2 awaken · COMBOS X+A / X+Y / A+B / B+Y / X+A+Y · ↓+Y uppercut · jump+Y Sky Flash · first to 3 rounds",
		Vector2(24, 600), Vector2(1120, 42), 11, Color(0.62, 0.7, 0.82))
	hud.add_child(controls_label)

	pad_label = _label("", Vector2(820, 596), Vector2(308, 22), 12,
		Color(0.55, 0.65, 0.8), HORIZONTAL_ALIGNMENT_RIGHT)
	hud.add_child(pad_label)

	banner = _label("", Vector2(0, 250), Vector2(1152, 70), 54,
		Color(1, 1, 1), HORIZONTAL_ALIGNMENT_CENTER)
	banner.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	banner.add_theme_constant_override("outline_size", 8)
	banner.modulate.a = 0.0
	hud.add_child(banner)

	flash = ColorRect.new()
	flash.position = Vector2.ZERO
	flash.size = Vector2(1152, 648)
	flash.color = Color(1, 1, 1, 0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(flash)

	move_panel = PanelContainer.new()
	move_panel.position = Vector2(140, 120)
	move_panel.size = Vector2(872, 430)
	move_panel.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.03, 0.06, 0.96)
	sb.set_corner_radius_all(14)
	sb.set_border_width_all(2)
	sb.border_color = Color(0.3, 0.55, 0.9, 0.8)
	move_panel.add_theme_stylebox_override("panel", sb)
	hud.add_child(move_panel)
	var mm := MarginContainer.new()
	mm.add_theme_constant_override("margin_left", 22)
	mm.add_theme_constant_override("margin_top", 16)
	mm.add_theme_constant_override("margin_right", 22)
	mm.add_theme_constant_override("margin_bottom", 16)
	move_panel.add_child(mm)
	move_text = Label.new()
	move_text.add_theme_font_size_override("font_size", 14)
	move_text.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0))
	move_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	move_text.text = _move_list_text()
	mm.add_child(move_text)

	result_layer = Control.new()
	result_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	result_layer.visible = false
	hud.add_child(result_layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.66)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	result_layer.add_child(dim)
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.position = Vector2(326, 196)
	panel.size = Vector2(500, 260)
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.03, 0.04, 0.08, 0.98)
	psb.set_corner_radius_all(16)
	psb.set_border_width_all(2)
	psb.border_color = Color(0.35, 0.65, 1.0, 0.9)
	panel.add_theme_stylebox_override("panel", psb)
	result_layer.add_child(panel)
	var box := VBoxContainer.new()
	box.name = "VBox"
	box.position = Vector2(24, 18)
	box.size = Vector2(452, 224)
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	result_label = Label.new()
	result_label.add_theme_font_size_override("font_size", 34)
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(result_label)
	var reason := Label.new()
	reason.name = "Reason"
	reason.add_theme_font_size_override("font_size", 16)
	reason.add_theme_color_override("font_color", Color(0.65, 0.72, 0.85))
	reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(reason)
	rematch_btn = Button.new()
	rematch_btn.text = "REMATCH"
	rematch_btn.custom_minimum_size = Vector2(0, 48)
	rematch_btn.pressed.connect(_on_restart)
	box.add_child(rematch_btn)
	roster_btn = Button.new()
	roster_btn.text = "CHOOSE FIGHTER"
	roster_btn.custom_minimum_size = Vector2(0, 44)
	roster_btn.pressed.connect(_on_back)
	box.add_child(roster_btn)


func _move_list_text() -> String:
	var lines: Array = []
	lines.append("MOVES — %s" % str(P.stat.name))
	lines.append("")
	lines.append("JAB  J / A       KICK  K / B       MID  L / X       HIGH  I / Y")
	lines.append("PARRY  L2 / Q / RB   GUARD  hold back or LB")
	lines.append("AWAKEN Shift+Space / L2+R2 (once per round)")
	lines.append("")
	lines.append("BUTTON COMBOS (press together)")
	lines.append("X + A       signature special (BLETH: Acid Ball)")
	lines.append("X + Y       launcher (juggle starter)")
	lines.append("B + Y       counter")
	lines.append("A + B       low slide")
	lines.append("X + A + Y   SUPER (needs full meter)")
	lines.append("DOWN + HIGH  uppercut (launches)")
	lines.append("JUMP + HIGH  Sky Flash (air launch, juggle)")
	lines.append("")
	lines.append("MOTION INPUTS (optional)")
	lines.append("B, F + MID   signature special")
	lines.append("B, F + KICK  launcher")
	lines.append("F, F + MID   dash strike")
	lines.append("D, B + KICK  low slide")
	lines.append("B, B + KICK  counter")
	lines.append("")
	lines.append("SPECIALS — %s" % str(P.stat.name))
	var ch: Dictionary = game_state.get_character_by_id(str(P.id))
	for m in ch.get("moves", []):
		lines.append("%s — %s  (%s)" % [str(m["name"]), str(m["input"]), str(m["desc"])])
	lines.append("")
	lines.append("TAB / BACK closes this list.")
	return "\n".join(lines)


func _update_hud() -> void:
	player_hp.value = float(P.hp) / float(P.max_hp) * 100.0
	opp_hp.value = float(E.hp) / float(E.max_hp) * 100.0
	player_hp_text.text = str(int(ceil(float(P.hp))))
	opp_hp_text.text = str(int(ceil(float(E.hp))))
	player_meter.value = float(P.meter)
	opp_meter.value = float(E.meter)
	if round_label != null:
		round_label.text = "ROUND %d   %d : %d" % [round_num, p_wins, e_wins]
	if int(P.combo) >= 2:
		combo_label.text = "%d HIT COMBO" % int(P.combo)
	else:
		combo_label.text = ""
	pad_label.text = game_state.pad_status()
	if game_state.pad_connected():
		if game_state.bridge_connected or game_state.get_window().has_focus():
			pad_label.add_theme_color_override("font_color", Color(0.4, 0.9, 0.55))
		else:
			pad_label.add_theme_color_override("font_color", Color(1.0, 0.65, 0.25))
	else:
		pad_label.add_theme_color_override("font_color", Color(0.95, 0.45, 0.4))


func _show_banner(text: String, hold: float) -> void:
	banner.text = text
	banner.modulate.a = 1.0
	banner.set_meta("hold", hold)
	banner.set_meta("age", 0.0)


func _update_banner(delta: float) -> void:
	if banner == null:
		return
	var age: float = float(banner.get_meta("age", 0.0)) + delta
	banner.set_meta("age", age)
	var hold: float = float(banner.get_meta("hold", 0.0))
	if age > hold:
		banner.modulate.a = maxf(0.0, 1.0 - (age - hold) * 3.0)
	if float(P.combo_t) > 0.0:
		P.combo_t = maxf(0.0, float(P.combo_t) - delta)
	else:
		P.combo = 0
	if float(E.combo_t) > 0.0:
		E.combo_t = maxf(0.0, float(E.combo_t) - delta)
	else:
		E.combo = 0


# ---------------------------------------------------------------- autotest --
func _autotest() -> void:
	await get_tree().create_timer(0.25).timeout
	print("BATTLE ", P.id, " vs ", E.id)
	print("INPUT punch=", InputMap.action_get_events("punch").size(),
		" kick=", InputMap.action_get_events("kick").size(),
		" parry=", InputMap.action_get_events("parry").size(),
		" pad=", game_state.pad_label())
	print("BRIDGE connected=", game_state.bridge_connected,
		" A=", game_state.pad_down(JOY_BUTTON_A))
	print("STATS hp=", P.max_hp, " speed=", P.base_speed)
	for key in ["jab", "punch", "kick", "heavy", "special", "launcher", "rush", "slide", "counter"]:
		P.state = "idle"
		P.attack = {}
		E.state = "idle"
		E.attack = {}
		_start_move(P, key)
		await get_tree().create_timer(0.45).timeout
		E.hp = E.max_hp
	P.state = "idle"
	P.attack = {}
	E.state = "idle"
	E.attack = {}
	P.dir_log.clear()
	_record_dir(P, -1)
	_record_dir(P, 1)
	_try_attack(P, "punch")
	print("MOTION special=", str(P.attack.get("name", "NONE")))
	P.state = "idle"
	P.attack = {}
	P.meter = METER_MAX
	P.dir_log.clear()
	_record_dir(P, 1)
	await get_tree().create_timer(0.2).timeout
	_record_dir(P, 1)
	_try_attack(P, "punch")
	print("MOTION super=", str(P.attack.get("name", "NONE")))
	P.state = "idle"
	P.attack = {}
	P.on_ground = true
	P.y = GROUND_Y
	P.vy = 0.0
	P.x = 330.0
	_start_move(P, "special")
	await get_tree().create_timer(0.55).timeout
	print("PROJECTILES ", projectiles.size(), " state=", P.state,
		" attack=", str(P.attack.get("name", "NONE")))
	P.state = "idle"
	P.attack = {}
	E.state = "idle"
	E.attack = {}
	P.meter = METER_MAX
	_start_move(P, "super")
	await get_tree().create_timer(1.9).timeout
	P.state = "idle"
	P.attack = {}
	P.hp = P.max_hp
	P.awaken_used = false
	_start_unveil(P)
	await get_tree().create_timer(0.95).timeout
	print("AUTOTEST unveiled=", P.unveiled, " anim_dir=", P.stat.dir,
		" hp_player=", P.hp, " hp_enemy=", E.hp)
	P.state = "idle"
	P.attack = {}
	E.state = "idle"
	E.attack = {}
	_start_parry(P)
	await get_tree().create_timer(0.04).timeout
	_apply_hit(E, P, {"dmg": 9.0, "stun": 0.3, "kb": 10.0, "launch": 0.0})
	await get_tree().create_timer(0.05).timeout
	print("PARRY player_state=", P.state, " enemy_state=", E.state,
		" enemy_stun=", E.stun, " hp=", P.hp)
	await get_tree().create_timer(0.4).timeout
	get_tree().quit()
