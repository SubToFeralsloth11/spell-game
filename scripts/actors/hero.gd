class_name Hero
extends Rig
## The wizard's body. Every pose is a set of limb angles; the limbs chase them, so any move blends into any other.

const REACH := 20.0            # how fast limbs chase a pose
const POSES := {               # spells not listed say so themselves in DB
	"ember": "thrust", "frost": "sweep", "gale": "spin", "stone": "slam", "serpent": "throw", "ward": "cross", "storm": "raise", "mend": "cross", "meteor": "call",
	"time": "cross", "void": "pull", "star": "raise", "tide": "sweep", "guardian": "slam", "dragon": "thrust", "nova": "raise"}
const LENGTH := {"thrust": 0.36, "sweep": 0.46, "spin": 0.55, "slam": 0.55, "throw": 0.42, "cross": 0.6, "raise": 0.75, "call": 0.7, "pull": 0.5, "strike": 0.3}

var staff: MeshInstance3D
var act := ""
var act_t := 0.0               # 0..1 through the current move
var act_dur := 0.4
var side := 1.0                # alternates, so repeated bolts don't look stamped
var mode := ""                 # "", ride, fly, leap, dash, parry, dead
var mode_t := 0.0
var flinch := 0.0
var _ang := {}                 # part -> current angles
var _want := {}
var _lift := 0.0
var _turn := 0.0


static func wear(outfit: String) -> Hero:
	var h := Hero.new()
	h.dress(outfit)
	return h


func dress(outfit: String) -> void:
	build("wizard_" + outfit)
	_ang.clear()
	staff = MeshInstance3D.new()
	staff.material_override = mat
	staff.position = Vector3(0.02, -0.27, 0.06)
	parts["fore_r"].add_child(staff)
	hold(P.staff, P.staff_lv())


func hold(id: String, lv: int) -> void:
	staff.mesh = ModelLib.mesh("staff_" + id)
	staff.scale = Vector3.ONE * (1.0 + mini(lv, 12) * 0.022)


func perform(spell: String) -> void:
	play(DB.SPELLS[spell].get("pose", POSES.get(spell, "thrust")))


func play(what: String) -> void:
	act = what
	act_t = 0.0
	act_dur = LENGTH.get(what, 0.4)
	side = -side


## Where a spell leaves the staff.
func tip() -> Vector3:
	return staff.global_transform * Vector3(0, 0.95, 0)


func _put(part: String, x: float, y := 0.0, z := 0.0) -> void:
	_want[part] = Vector3(x, y, z)


## Rises fast, holds, then lets go.
static func _beat(t: float, rise: float, fall: float) -> float:
	return smoothstep(0.0, rise, t) * (1.0 - smoothstep(fall, 1.0, t))


func update(dt: float, spd: float, lean := 0.0) -> void:
	_flash = maxf(_flash - dt * 7.0, 0.0)
	if _flash != _last_flash:
		mat.set_shader_parameter("flash", _flash)
		_last_flash = _flash
	flinch = maxf(flinch - dt * 4.0, 0.0)
	mode_t += dt
	phase += dt * (2.0 + minf(spd, 13.0) * 1.45)
	var mv := clampf(spd / 5.0, 0.0, 1.0)
	var s := sin(phase)
	var c := cos(phase)
	var slow := Time.get_ticks_msec() * 0.001
	var tilt := 0.10                                    # how far the staff leans, forward is positive
	var body := Vector3(mv * 0.17 + absf(lean) * 0.1, s * 0.10 * mv, -lean * 0.16)
	var lift := absf(c) * 0.09 * mv
	# walking, or standing and breathing
	_put("leg_l", -s * 1.0 * mv)
	_put("leg_r", s * 1.0 * mv)
	_put("shin_l", maxf(c, 0.0) * 1.35 * mv)
	_put("shin_r", maxf(-c, 0.0) * 1.35 * mv)
	_put("arm_l", s * 0.85 * mv + sin(slow * 1.7) * 0.05 * (1.0 - mv), 0.0, -0.10 - 0.05 * mv)
	_put("arm_r", -s * 0.45 * mv - 0.28, 0.0, 0.14)
	_put("fore_l", -0.18 - 0.65 * mv)
	_put("fore_r", -0.55 - 0.25 * mv)
	_put("head", -body.x * 0.7 + sin(slow * 1.7) * 0.02, (sin(slow * 0.55) * 0.35 if mv < 0.1 else 0.0), s * 0.03 * mv)
	_put("hat", -mv * 0.28 + sin(phase * 0.9) * 0.05, 0.0, -s * 0.12 * mv + sin(slow * 1.1) * 0.05)
	_put("skirt", mv * 0.20 + c * 0.06 * mv, s * 0.12 * mv)
	_put("cape", mv * 0.85 + sin(phase * 1.1) * 0.07 + 0.05, s * 0.05 * mv)
	_put("cape2", mv * 0.30 + sin(phase * 1.1 - 1.1) * (0.10 + 0.12 * mv))
	match mode:
		"ride":
			body = Vector3(0.30, 0.0, -lean * 0.35)
			for sd in ["l", "r"]:
				_put("leg_" + sd, -0.9)
				_put("shin_" + sd, 1.5)
			_put("arm_l", -1.0, 0.0, 0.25)
			_put("fore_l", -0.35)
			_put("cape", 1.25 + sin(slow * 9.0) * 0.12)
			_put("cape2", 0.2 + sin(slow * 9.0 - 1.0) * 0.25)
			_put("skirt", 0.45)
		"fly":
			body = Vector3(0.95, 0.0, -lean * 0.5)
			_put("leg_l", 0.25 + sin(slow * 5.0) * 0.12)
			_put("leg_r", 0.25 - sin(slow * 5.0) * 0.12)
			_put("shin_l", 0.2)
			_put("shin_r", 0.35)
			_put("arm_l", 0.5, 0.0, -1.45 + sin(slow * 7.0) * 0.16)
			_put("arm_r", 0.5, 0.0, 1.45 - sin(slow * 7.0) * 0.16)
			_put("fore_l", -0.15)
			_put("fore_r", -0.15)
			_put("head", -0.75)
			_put("cape", 0.9 + sin(slow * 8.0) * 0.10)
			_put("skirt", 0.35 + sin(slow * 8.0) * 0.05)
			tilt = 1.3
		"leap":
			# tuck on the way up, then staff overhead for the drop
			var up := 1.0 - smoothstep(0.30, 0.55, mode_t)
			body = Vector3(lerpf(0.5, -0.35, up), 0.0, 0.0)
			_put("leg_l", lerpf(-0.3, -1.5, up))
			_put("leg_r", lerpf(0.5, -0.9, up))
			_put("shin_l", lerpf(0.4, 1.9, up))
			_put("shin_r", lerpf(0.9, 1.5, up))
			_put("arm_l", -2.7, 0.0, 0.25)
			_put("arm_r", -2.7, 0.0, -0.25)
			_put("fore_l", -0.4)
			_put("fore_r", -0.4)
			_put("cape", lerpf(1.9, 0.6, up))
			_put("cape2", 0.4)
			tilt = lerpf(0.2, -0.7, up)
		"dash":
			body = Vector3(0.62, mode_t * 37.0 * side if mode_t < 0.17 else 0.0, 0.0)
			_put("leg_l", -0.9)
			_put("leg_r", 0.7)
			_put("shin_l", 1.2)
			_put("shin_r", 0.9)
			_put("arm_l", 0.9, 0.0, -0.5)
			_put("arm_r", 0.8, 0.0, 0.5)
			_put("cape", 1.35)
			_put("cape2", 0.45)
			_put("hat", -0.6)
			tilt = -1.0
		"parry":
			body.y = -0.45
			_put("arm_r", -1.45, 0.45, -0.2)
			_put("fore_r", -0.75)
			_put("arm_l", -1.35, -0.4, 0.2)
			_put("fore_l", -0.95)
			_put("leg_l", -0.45)
			_put("leg_r", 0.45)
			tilt = 0.0
	if act != "" and mode != "dead":
		act_t += dt / act_dur
		var t := act_t
		if t >= 1.0:
			act = ""
		var hit := _beat(t, 0.22, 0.62)
		match act:
			"thrust":
				var back := _beat(t, 0.08, 0.16)
				_put("arm_r", lerpf(_want.arm_r.x, -1.5, hit) + back * 0.8, 0.0, lerpf(0.14, -0.12, hit))
				_put("fore_r", lerpf(_want.fore_r.x, -0.05, hit))
				_put("arm_l", lerpf(_want.arm_l.x, 0.7, hit), 0.0, -0.45 * hit - 0.1)
				body.y += lerpf(0.0, 0.42, hit) - back * 0.4
				body.x += 0.16 * hit
				tilt = lerpf(tilt, 1.35, hit)
			"throw":
				var up := _beat(t, 0.15, 0.36)
				_put("arm_l", lerpf(_want.arm_l.x, -2.8, up) - 1.3 * hit * (1.0 - up), 0.0, -0.3 * hit)
				_put("fore_l", lerpf(-1.2, -0.1, smoothstep(0.25, 0.5, t)))
				body.y += lerpf(0.5, -0.4, smoothstep(0.2, 0.5, t)) * hit
				body.x += 0.25 * smoothstep(0.25, 0.5, t) * hit
			"sweep":
				var k := smoothstep(0.1, 0.6, t)
				_put("arm_r", -1.45 * hit, 0.0, lerpf(-0.9, 1.3, k) * side * hit)
				_put("fore_r", -0.1)
				_put("arm_l", -1.1 * hit, 0.0, lerpf(0.7, -1.2, k) * side * hit)
				body.y += lerpf(-0.8, 0.8, k) * side * hit
				tilt = lerpf(tilt, 1.2, hit)
			"spin":
				body.y += smoothstep(0.0, 0.85, t) * TAU
				_put("arm_l", -0.2, 0.0, -1.45 * hit)
				_put("arm_r", -0.2, 0.0, 1.45 * hit)
				_put("fore_l", 0.0)
				_put("fore_r", 0.0)
				_put("cape", 1.2 * hit + 0.1)
				_put("skirt", 0.0, 0.0, 0.0)
				lift += 0.35 * hit
				tilt = lerpf(tilt, 0.0, hit)
			"slam":
				var up := _beat(t, 0.16, 0.34)
				var down := _beat(maxf(t - 0.28, 0.0) / 0.72, 0.12, 0.6)
				for sd in ["l", "r"]:
					_put("arm_" + sd, -2.9 * up - 0.75 * down, 0.0, (-0.25 if sd == "r" else 0.25) * maxf(up, down))
					_put("fore_" + sd, -0.35 * up - 0.2 * down)
					_put("leg_" + sd, -0.75 * down)
					_put("shin_" + sd, 1.2 * down)
				body.x += -0.28 * up + 0.55 * down
				lift += 0.45 * up - 0.12 * down
				tilt = lerpf(0.0, 0.15, down)
			"raise", "call":
				_put("arm_r", -2.95 * hit, 0.0, 0.10)
				_put("fore_r", -0.15 * hit)
				_put("arm_l", (-2.3 if act == "raise" else 0.4) * hit, 0.0, -0.55 * hit)
				_put("fore_l", -0.2)
				_put("head", -0.55 * hit)
				_put("cape", 0.55 * hit + sin(slow * 16.0) * 0.12 * hit)
				body.x -= 0.16 * hit
				lift += (0.42 if act == "raise" else 0.1) * hit
				tilt = 0.0
				if act == "call" and t > 0.55:
					_put("arm_r", -1.3 * (1.0 - smoothstep(0.85, 1.0, t)))
					body.x += 0.35
					tilt = 0.8
			"cross":
				var k := smoothstep(0.35, 0.55, t)
				_put("arm_l", -1.5 * hit, 0.0, lerpf(0.75, -1.1, k) * hit)
				_put("arm_r", -1.5 * hit, 0.0, lerpf(-0.75, 1.1, k) * hit)
				_put("fore_l", lerpf(-1.1, 0.0, k) * hit)
				_put("fore_r", lerpf(-1.1, 0.0, k) * hit)
				_put("head", lerpf(0.4, -0.25, k) * hit)
				lift += 0.18 * hit
				tilt = 0.0
			"pull":
				var k := smoothstep(0.3, 0.6, t)
				_put("arm_l", lerpf(-1.55, 0.5, k) * hit, 0.0, -0.1)
				_put("fore_l", lerpf(0.0, -1.7, k) * hit)
				body.x += lerpf(0.3, -0.25, k) * hit
				body.y += lerpf(-0.4, 0.4, k) * hit
			"strike":
				_put("arm_r", lerpf(-2.6, 0.2, smoothstep(0.1, 0.5, t)))
				body.y += lerpf(-0.6, 0.6, smoothstep(0.1, 0.5, t))
				tilt = lerpf(-0.6, 1.8, smoothstep(0.1, 0.5, t))
	if flinch > 0.0:
		body.x -= flinch * 0.35
		_put("head", 0.4 * flinch)
		_put("arm_l", -0.8 * flinch, 0.0, -0.6 * flinch)
	if mode == "dead":
		body = Vector3(-1.5, 0.0, 0.25)
		lift = -0.1
		for sd in ["l", "r"]:
			_put("arm_" + sd, 0.0, 0.0, (-1.3 if sd == "l" else 1.3))
			_put("leg_" + sd, -0.25)
			_put("shin_" + sd, 0.3)
		_put("cape", 0.0)
	var k := 1.0 - exp(-dt * (REACH if mode != "dead" else 7.0))
	for id in _want:
		var a: Vector3 = _ang.get(id, _want[id]).lerp(_want[id], k)
		_ang[id] = a
		parts[id].rotation = a
	_lift = lerpf(_lift, lift, k)
	# whole turns must not be smoothed, or a spin would unwind
	var spin := act == "spin" or mode == "dash"
	_turn = body.y if spin else lerp_angle(_turn, body.y, k)
	pose.position.y = _lift
	pose.rotation = Vector3(lerpf(pose.rotation.x, body.x, k), _turn, lerpf(pose.rotation.z, body.z, k))
	staff.rotation.x = lerpf(staff.rotation.x, tilt - _ang.arm_r.x - _ang.fore_r.x, k)
	if parts.has("ring"):
		parts["ring"].rotation.y += dt * 1.6


func set_mode(m: String) -> void:
	if m != mode:
		mode = m
		mode_t = 0.0
