extends Node3D

const CosmeticDB = preload("res://scripts/Cosmetics.gd")

# Procedural original 3D environment. No Buckshot Roulette models or textures.
var camera: Camera3D
var dealer_head: Node3D
var dealer_left_arm: Node3D
var dealer_right_arm: Node3D
var effect_light: OmniLight3D
var dealer_root: Node3D
var idle_tween: Tween
var breath_tween: Tween
var shell_visuals: Array[MeshInstance3D] = []
var player_turn_light: OmniLight3D
var dealer_turn_light: OmniLight3D
var state_tween: Tween
var sfx_players: Array[AudioStreamPlayer3D] = []
var sfx_cache: Dictionary = {}
var audio_enabled := true
var player_hands: Node3D
var gun_root: Node3D
var dealer_accessory_root: Node3D
var current_gun_skin := ""
var current_dealer_accessory := "__none__"

func _ready() -> void:
	_build_world()
	_build_table()
	_build_dealer()
	_build_props()
	_build_item_showcase()
	_build_lighting()
	_build_state_indicators()
	_build_audio()
	_build_player_hands()
	_build_player_gun()
	_start_dealer_idle()

func _mat(color: Color, roughness: float = 0.82, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m

func _box(parent: Node3D, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	node.material_override = material
	parent.add_child(node)
	return node

func _sphere(parent: Node3D, radius: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	node.material_override = material
	parent.add_child(node)
	return node

func _cylinder(parent: Node3D, radius: float, height: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	node.material_override = material
	parent.add_child(node)
	return node

func _build_world() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#100e0e")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#74645c")
	env.ambient_light_energy = 0.38
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = env
	add_child(world)

	camera = Camera3D.new()
	camera.position = Vector3(0, 1.48, 4.1)
	camera.current = true
	camera.fov = 58.0
	add_child(camera)
	camera.look_at(Vector3(0, 1.05, -0.75), Vector3.UP)

	var floor_mat := _mat(Color("#171313"))
	_box(self, Vector3(14, 0.12, 14), Vector3(0, -0.12, 0), floor_mat)
	var back_mat := _mat(Color("#211b1a"))
	_box(self, Vector3(14, 5, 0.18), Vector3(0, 2.35, -4.8), back_mat)

func _build_table() -> void:
	var wood := _mat(Color("#38251f"), 0.48)
	var edge := _mat(Color("#171211"), 0.38)
	var felt := _mat(Color("#202a25"), 0.96)
	_box(self, Vector3(4.4, 0.22, 2.55), Vector3(0, 0.82, -0.72), wood)
	_box(self, Vector3(4.42, 0.07, 2.57), Vector3(0, 0.94, -0.72), edge)
	_box(self, Vector3(4.12, 0.025, 2.27), Vector3(0, 0.985, -0.72), felt)
	for x in [-1.85, 1.85]:
		for z in [-1.72, 0.28]:
			_box(self, Vector3(0.16, 0.82, 0.16), Vector3(x, 0.38, z), edge)
	# Brass-colored trim along the far edge.
	var brass := _mat(Color("#8c6840"), 0.3, 0.55)
	_box(self, Vector3(4.0, 0.035, 0.045), Vector3(0, 1.015, -1.82), brass)

func _build_dealer() -> void:
	var coat := _mat(Color("#171719"), 0.92)
	var skin := _mat(Color("#9a7864"), 0.95)
	var mask := _mat(Color("#090909"), 0.6)
	dealer_root = Node3D.new()
	dealer_root.name = "Dealer"
	dealer_root.position = Vector3(0, 0, -2.35)
	add_child(dealer_root)

	# Layered shoulders and coat give the Dealer a clearer seated silhouette.
	_box(dealer_root, Vector3(1.42, 0.34, 0.56), Vector3(0, 1.78, 0.02), coat)
	_box(dealer_root, Vector3(0.82, 0.88, 0.48), Vector3(0, 1.38, 0.02), coat)
	var lapel := _mat(Color("#29272a"), 0.72)
	_box(dealer_root, Vector3(0.12, 0.62, 0.035), Vector3(-0.16, 1.49, 0.27), lapel)
	_box(dealer_root, Vector3(0.12, 0.62, 0.035), Vector3(0.16, 1.49, 0.27), lapel)
	# Burgundy tie and brass coat buttons add readable silhouette detail.
	var tie_mat := _mat(Color("#542b2c"), 0.58)
	_box(dealer_root, Vector3(0.12, 0.31, 0.035), Vector3(0, 1.48, 0.285), tie_mat)
	_box(dealer_root, Vector3(0.18, 0.10, 0.045), Vector3(0, 1.64, 0.29), tie_mat)
	var button_mat := _mat(Color("#a9824f"), 0.3, 0.62)
	for button_y in [1.31, 1.48]:
		_sphere(dealer_root, 0.025, Vector3(0.24, button_y, 0.275), button_mat)

	dealer_head = Node3D.new()
	dealer_head.name = "HeadPivot"
	dealer_head.position = Vector3(0, 2.16, -0.02)
	dealer_root.add_child(dealer_head)
	_sphere(dealer_head, 0.34, Vector3.ZERO, skin)
	_box(dealer_head, Vector3(0.48, 0.2, 0.12), Vector3(0, -0.03, 0.30), mask)
	_sphere(dealer_head, 0.045, Vector3(-0.13, 0.03, 0.31), mask)
	_sphere(dealer_head, 0.045, Vector3(0.13, 0.03, 0.31), mask)
	# Original brimmed hat and a subtle metallic pin.
	var hat := _mat(Color("#080809"), 0.42)
	_cylinder(dealer_head, 0.39, 0.09, Vector3(0, 0.31, 0), hat)
	_cylinder(dealer_head, 0.25, 0.25, Vector3(0, 0.43, 0), hat)
	var pin := _mat(Color("#9b7447"), 0.28, 0.7)
	_sphere(dealer_head, 0.035, Vector3(0.16, 0.43, 0.22), pin)

	dealer_left_arm = Node3D.new()
	dealer_left_arm.position = Vector3(-0.57, 1.76, 0.10)
	dealer_root.add_child(dealer_left_arm)
	_box(dealer_left_arm, Vector3(0.22, 0.65, 0.24), Vector3(-0.06, -0.30, 0.08), coat)
	_sphere(dealer_left_arm, 0.13, Vector3(-0.06, -0.65, -0.08), skin)

	dealer_right_arm = Node3D.new()
	dealer_right_arm.position = Vector3(0.57, 1.76, 0.10)
	dealer_root.add_child(dealer_right_arm)
	_box(dealer_right_arm, Vector3(0.22, 0.65, 0.24), Vector3(0.06, -0.30, 0.08), coat)
	_sphere(dealer_right_arm, 0.13, Vector3(0.06, -0.65, -0.08), skin)

func _start_dealer_idle() -> void:
	if dealer_head == null or dealer_root == null:
		return
	idle_tween = create_tween().set_loops()
	idle_tween.tween_property(dealer_head, "rotation:y", deg_to_rad(5.0), 1.8)
	idle_tween.tween_property(dealer_head, "rotation:y", deg_to_rad(-5.0), 2.1)
	idle_tween.tween_property(dealer_head, "rotation:y", 0.0, 1.4)
	# Very subtle breathing keeps the seated Dealer from looking static.
	breath_tween = create_tween().set_loops()
	breath_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	breath_tween.tween_property(dealer_root, "position:y", 0.022, 1.35)
	breath_tween.tween_property(dealer_root, "position:y", 0.0, 1.35)

func play_player_turn() -> void:
	_play_sfx("turn")
	_animate_player_action("item")

func play_dealer_turn() -> void:
	_play_sfx("turn")
	if dealer_head == null:
		return
	var t := create_tween()
	t.tween_property(dealer_head, "rotation:x", deg_to_rad(-10.0), 0.18)
	t.parallel().tween_property(dealer_right_arm, "rotation:x", deg_to_rad(-38.0), 0.2)
	t.tween_property(dealer_right_arm, "rotation:x", 0.0, 0.28)
	t.parallel().tween_property(dealer_head, "rotation:x", 0.0, 0.25)

func play_shot_effect() -> void:
	_play_sfx("shot")
	_animate_player_action("shot")
	if camera == null:
		return
	var flash := OmniLight3D.new()
	flash.light_color = Color("#ffbd78")
	flash.light_energy = 2.8
	flash.omni_range = 3.2
	flash.position = Vector3(0, 1.32, -0.55)
	add_child(flash)
	var t := create_tween()
	t.tween_property(flash, "light_energy", 0.0, 0.22)
	t.tween_callback(flash.queue_free)
	var original := camera.position
	var shake := create_tween()
	shake.tween_property(camera, "position", original + Vector3(0.018, 0.012, 0.0), 0.035)
	shake.tween_property(camera, "position", original + Vector3(-0.012, -0.008, 0.0), 0.045)
	shake.tween_property(camera, "position", original, 0.06)

func play_item_effect() -> void:
	_play_sfx("item")
	_animate_player_action("item")
	var glow := OmniLight3D.new()
	glow.light_color = Color("#c59b67")
	glow.light_energy = 1.6
	glow.omni_range = 2.4
	glow.position = Vector3(0, 1.35, 0.05)
	add_child(glow)
	var t := create_tween()
	t.tween_property(glow, "light_energy", 0.0, 0.38)
	t.tween_callback(glow.queue_free)

func _build_props() -> void:
	var dark_metal := _mat(Color("#343333"), 0.35, 0.72)
	var paper := _mat(Color("#b8aa91"), 0.94)
	# Shell tray; the live shell meshes are built and updated separately.
	_box(self, Vector3(1.15, 0.055, 0.42), Vector3(0, 1.045, -0.82), dark_metal)
	# Small item cards at the player's side of the table.
	for i in range(3):
		var card := _box(self, Vector3(0.34, 0.035, 0.48), Vector3(-1.05 + float(i) * 0.55, 1.055, 0.12), paper)
		card.rotation.y = deg_to_rad(-8.0 + float(i) * 8.0)
		var inset := _box(self, Vector3(0.23, 0.008, 0.31), Vector3(-1.05 + float(i) * 0.55, 1.078, 0.12), dark_metal)
		inset.rotation.y = card.rotation.y

func _build_lighting() -> void:
	# Visible hanging brass lamp gives the table a grounded light source.
	var lamp_dark := _mat(Color("#211b18"), 0.42, 0.25)
	var lamp_brass := _mat(Color("#8c6840"), 0.3, 0.62)
	_cylinder(self, 0.025, 0.62, Vector3(0, 4.12, -1.3), lamp_dark)
	_cylinder(self, 0.34, 0.12, Vector3(0, 3.78, -1.3), lamp_brass)
	_cylinder(self, 0.24, 0.025, Vector3(0, 3.70, -1.3), _mat(Color("#e1bd87"), 0.35))
	var key := SpotLight3D.new()
	key.position = Vector3(0, 4.3, -1.3)
	key.rotation_degrees = Vector3(-90, 0, 0)
	key.light_color = Color("#e0c29a")
	key.light_energy = 1050.0
	key.spot_range = 9.0
	key.spot_angle = 62.0
	key.shadow_enabled = true
	add_child(key)
	var fill := OmniLight3D.new()
	fill.position = Vector3(-3.2, 2.4, 1.0)
	fill.light_color = Color("#657b79")
	fill.light_energy = 170.0
	fill.omni_range = 7.0
	add_child(fill)


func play_dealer_item_effect() -> void:
	_play_sfx("item")
	if dealer_right_arm == null:
		return
	var reach := create_tween()
	reach.tween_property(dealer_right_arm, "rotation:x", deg_to_rad(-48.0), 0.2)
	reach.parallel().tween_property(dealer_right_arm, "rotation:z", deg_to_rad(-12.0), 0.2)
	reach.tween_interval(0.12)
	reach.tween_property(dealer_right_arm, "rotation:x", 0.0, 0.24)
	reach.parallel().tween_property(dealer_right_arm, "rotation:z", 0.0, 0.24)
	var glow := OmniLight3D.new()
	glow.light_color = Color("#d9ad70")
	glow.light_energy = 1.35
	glow.omni_range = 1.8
	glow.position = Vector3(0.48, 1.18, -1.42)
	add_child(glow)
	var light_tween := create_tween()
	light_tween.tween_property(glow, "light_energy", 0.0, 0.5)
	light_tween.tween_callback(glow.queue_free)

func play_dealer_shot_effect() -> void:
	_play_sfx("shot")
	if dealer_right_arm == null:
		return
	var arm_tween := create_tween()
	arm_tween.tween_property(dealer_right_arm, "rotation:x", deg_to_rad(-52.0), 0.12)
	arm_tween.tween_property(dealer_right_arm, "rotation:x", deg_to_rad(8.0), 0.08)
	arm_tween.tween_property(dealer_right_arm, "rotation:x", 0.0, 0.2)
	var flash := OmniLight3D.new()
	flash.light_color = Color("#ffc58a")
	flash.light_energy = 2.2
	flash.omni_range = 2.6
	flash.position = Vector3(0.42, 1.42, -1.72)
	add_child(flash)
	var flash_tween := create_tween()
	flash_tween.tween_property(flash, "light_energy", 0.0, 0.16)
	flash_tween.tween_callback(flash.queue_free)
	var original := camera.position
	var shake := create_tween()
	shake.tween_property(camera, "position", original + Vector3(0.009, -0.006, 0.0), 0.035)
	shake.tween_property(camera, "position", original, 0.075)

func play_dealer_hit() -> void:
	_play_sfx("hit")
	if dealer_root == null:
		return
	var original_x := dealer_root.position.x
	var t := create_tween()
	t.tween_property(dealer_root, "position:x", original_x + 0.075, 0.045)
	t.tween_property(dealer_root, "position:x", original_x - 0.045, 0.05)
	t.tween_property(dealer_root, "position:x", original_x, 0.07)


func _build_item_showcase() -> void:
	# Nine original, low-poly item silhouettes arranged along the Dealer's side.
	var brass := _mat(Color("#a9824f"), 0.32, 0.58)
	var steel := _mat(Color("#55585a"), 0.3, 0.72)
	var ivory := _mat(Color("#c5b69d"), 0.82)
	var glass := _mat(Color("#789b9a"), 0.18, 0.25)
	var base := _mat(Color("#151718"), 0.52)
	for i in range(9):
		var x := -1.72 + float(i) * 0.43
		_box(self, Vector3(0.34, 0.045, 0.34), Vector3(x, 1.045, -1.43), base)
		match i:
			0: # Magnifying glass
				var ring := _torus(self, 0.105, 0.025, Vector3(x, 1.13, -1.43), brass)
				_box(self, Vector3(0.035, 0.035, 0.15), Vector3(x + 0.11, 1.12, -1.52), brass)
			1: # Screwdriver
				_box(self, Vector3(0.045, 0.045, 0.23), Vector3(x, 1.12, -1.43), steel)
				_box(self, Vector3(0.09, 0.06, 0.09), Vector3(x, 1.16, -1.33), ivory)
			2: # Handsaw token
				_box(self, Vector3(0.22, 0.035, 0.09), Vector3(x, 1.12, -1.43), steel)
				_box(self, Vector3(0.07, 0.05, 0.12), Vector3(x - 0.12, 1.13, -1.43), brass)
			3: # Handcuffs
				_torus(self, 0.075, 0.018, Vector3(x - 0.055, 1.13, -1.43), steel)
				_torus(self, 0.075, 0.018, Vector3(x + 0.055, 1.13, -1.43), steel)
			4: # Cigarettes
				for j in range(3):
					_box(self, Vector3(0.035, 0.035, 0.19), Vector3(x - 0.07 + float(j) * 0.07, 1.12, -1.43), ivory)
			5: # Inverter
				_cylinder(self, 0.09, 0.055, Vector3(x, 1.13, -1.43), brass)
				_sphere(self, 0.035, Vector3(x, 1.18, -1.43), glass)
			6: # Burner phone
				_box(self, Vector3(0.12, 0.035, 0.21), Vector3(x, 1.12, -1.43), steel)
				_box(self, Vector3(0.075, 0.008, 0.13), Vector3(x, 1.143, -1.43), glass)
			7: # Expired medicine
				_cylinder(self, 0.065, 0.17, Vector3(x, 1.20, -1.43), ivory)
				_cylinder(self, 0.07, 0.035, Vector3(x, 1.30, -1.43), brass)
			8: # Adrenaline
				_cylinder(self, 0.045, 0.22, Vector3(x, 1.21, -1.43), glass)
				_cylinder(self, 0.055, 0.045, Vector3(x, 1.34, -1.43), brass)

func _torus(parent: Node3D, radius: float, tube_radius: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = maxf(0.01, radius - tube_radius)
	mesh.outer_radius = radius + tube_radius
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	node.material_override = material
	parent.add_child(node)
	return node


func _build_state_indicators() -> void:
	# Small physical shell display and subtle turn lamps make state readable in 3D.
	var brass := _mat(Color("#b18a52"), 0.28, 0.62)
	for i in range(8):
		var shell := _cylinder(self, 0.047, 0.17, Vector3(-0.31 + float(i) * 0.09, 1.16, -0.82), brass)
		shell.rotation.x = deg_to_rad(90)
		shell_visuals.append(shell)
	player_turn_light = OmniLight3D.new()
	player_turn_light.light_color = Color("#d2a66f")
	player_turn_light.light_energy = 0.0
	player_turn_light.omni_range = 1.8
	player_turn_light.position = Vector3(0, 1.25, 0.2)
	add_child(player_turn_light)
	dealer_turn_light = OmniLight3D.new()
	dealer_turn_light.light_color = Color("#9b7770")
	dealer_turn_light.light_energy = 0.0
	dealer_turn_light.omni_range = 1.8
	dealer_turn_light.position = Vector3(0, 1.25, -1.65)
	add_child(dealer_turn_light)

func set_game_state(turn: String, shell_count: int, active: bool) -> void:
	for i in range(shell_visuals.size()):
		shell_visuals[i].visible = active and i < mini(shell_count, shell_visuals.size())
	if state_tween and state_tween.is_running():
		state_tween.kill()
	state_tween = create_tween()
	var player_energy := 0.75 if active and turn == "player" else 0.0
	var dealer_energy := 0.75 if active and turn == "dealer" else 0.0
	state_tween.tween_property(player_turn_light, "light_energy", player_energy, 0.22)
	state_tween.parallel().tween_property(dealer_turn_light, "light_energy", dealer_energy, 0.22)
	if dealer_root:
		var target_y := 0.0 if turn == "player" else deg_to_rad(-3.0)
		var posture := create_tween()
		posture.tween_property(dealer_root, "rotation:y", target_y, 0.25)


func _build_audio() -> void:
	# Original synthesized one-shot sounds: no external copyrighted audio.
	for i in range(4):
		var player := AudioStreamPlayer3D.new()
		player.name = "SFXPlayer%d" % i
		player.position = Vector3(0, 1.25, -0.5)
		player.volume_db = -8.0
		player.max_distance = 18.0
		add_child(player)
		sfx_players.append(player)

func _make_sfx(kind: String) -> AudioStreamWAV:
	var rate := 22050
	var duration := 0.18
	if kind == "shot":
		duration = 0.24
	elif kind == "item":
		duration = 0.32
	elif kind == "turn":
		duration = 0.20
	elif kind == "hit":
		duration = 0.16
	var count := int(rate * duration)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in range(count):
		var t := float(i) / float(rate)
		var envelope := pow(maxf(0.0, 1.0 - float(i) / float(count)), 2.0)
		var sample := 0.0
		match kind:
			"shot":
				var noise := sin(t * 17321.0) * 0.42 + sin(t * 9311.0) * 0.25
				sample = (noise + sin(TAU * (105.0 - 65.0 * t) * t) * 0.33) * envelope
			"item":
				sample = (sin(TAU * 660.0 * t) + 0.55 * sin(TAU * 990.0 * t)) * 0.22 * envelope
			"turn":
				sample = sin(TAU * (390.0 + 150.0 * t) * t) * 0.22 * envelope
			"hit":
				sample = (sin(TAU * 82.0 * t) * 0.65 + sin(TAU * 47.0 * t) * 0.25) * envelope
		var value := int(clampf(sample, -1.0, 1.0) * 26000.0)
		bytes.encode_s16(i * 2, value)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = bytes
	return stream

func set_audio_enabled(enabled: bool) -> void:
	audio_enabled = enabled
	for player in sfx_players:
		if not enabled:
			player.stop()

func _play_sfx(kind: String) -> void:
	if not audio_enabled or sfx_players.is_empty():
		return
	var player: AudioStreamPlayer3D = null
	for candidate in sfx_players:
		if not candidate.playing:
			player = candidate
			break
	if player == null:
		player = sfx_players[0]
	if not sfx_cache.has(kind):
		sfx_cache[kind] = _make_sfx(kind)
	player.stream = sfx_cache[kind]
	player.play()


func _build_player_hands() -> void:
	if camera == null:
		return
	player_hands = Node3D.new()
	player_hands.name = "FirstPersonHands"
	camera.add_child(player_hands)
	var sleeve := _mat(Color("#242326"), 0.9)
	var cuff := _mat(Color("#8c6840"), 0.38, 0.35)
	var skin := _mat(Color("#9a7864"), 0.95)
	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.name = "LeftHand" if side < 0.0 else "RightHand"
		arm.position = Vector3(side * 0.43, -0.48, -0.88)
		player_hands.add_child(arm)
		var forearm := _box(arm, Vector3(0.19, 0.22, 0.52), Vector3(0, -0.03, 0), sleeve)
		forearm.rotation.x = deg_to_rad(-12.0)
		_box(arm, Vector3(0.2, 0.045, 0.06), Vector3(0, 0.07, -0.17), cuff)
		_sphere(arm, 0.105, Vector3(0, -0.02, -0.29), skin)


func _build_player_gun() -> void:
	if camera == null:
		return
	gun_root = Node3D.new()
	gun_root.name = "CosmeticShotgun"
	gun_root.position = Vector3(0.34, -0.39, -0.76)
	gun_root.rotation_degrees = Vector3(-4, -7, 0)
	camera.add_child(gun_root)
	var main_mat := _mat(Color("#51483e"), 0.42, 0.25)
	var accent_mat := _mat(Color("#8c6840"), 0.3, 0.55)
	var receiver := _box(gun_root, Vector3(0.16, 0.15, 0.54), Vector3(0, 0, 0), main_mat)
	receiver.name = "GunBody"
	var pump := _box(gun_root, Vector3(0.13, 0.12, 0.3), Vector3(0, -0.015, -0.36), accent_mat)
	pump.name = "GunPump"
	var grip := _box(gun_root, Vector3(0.13, 0.22, 0.18), Vector3(0, -0.16, -0.22), main_mat)
	grip.name = "GunGrip"
	var barrel := _cylinder(gun_root, 0.045, 0.72, Vector3(0, 0.025, -0.72), accent_mat)
	barrel.name = "Barrel"
	barrel.rotation.x = deg_to_rad(-90.0)
	var muzzle := _cylinder(gun_root, 0.052, 0.045, Vector3(0, 0.025, -1.08), main_mat)
	muzzle.name = "Muzzle"
	muzzle.rotation.x = deg_to_rad(-90.0)
	var stock := _box(gun_root, Vector3(0.07, 0.08, 0.2), Vector3(0, -0.12, 0.42), accent_mat)
	stock.name = "GunStock"
	set_gun_skin("classic")

func set_gun_skin(skin_id: String) -> void:
	if gun_root == null or current_gun_skin == skin_id:
		return
	current_gun_skin = skin_id
	var data: Dictionary = CosmeticDB.GUN_SKINS.get(skin_id, CosmeticDB.GUN_SKINS["classic"])
	var body := Color(str(data.get("color", "#51483e")))
	var accent := Color(str(data.get("accent", "#8c6840")))
	for child in gun_root.get_children():
		if child is MeshInstance3D:
			var material := _mat(accent if child.name == "Barrel" or child.name == "Muzzle" else body, 0.38, 0.32)
			child.material_override = material

func set_dealer_accessory(accessory_id: String) -> void:
	if dealer_root == null or current_dealer_accessory == accessory_id:
		return
	current_dealer_accessory = accessory_id
	if dealer_accessory_root:
		dealer_accessory_root.queue_free()
	dealer_accessory_root = Node3D.new()
	dealer_accessory_root.name = "EquippedDealerAccessory"
	dealer_root.add_child(dealer_accessory_root)
	if accessory_id == "":
		return
	var dark := _mat(Color("#111114"), 0.5, 0.12)
	var gold := _mat(Color("#d8b45b"), 0.28, 0.68)
	var red := _mat(Color("#a51f2b"), 0.5)
	var neon := _mat(Color("#56e6d5"), 0.25, 0.2)
	match accessory_id:
		"eyepatch":
			_box(dealer_accessory_root, Vector3(0.2, 0.16, 0.035), Vector3(-0.13, 2.19, 0.36), dark)
		"shades", "visor":
			_box(dealer_accessory_root, Vector3(0.58, 0.13, 0.045), Vector3(0, 2.19, 0.37), neon if accessory_id == "visor" else dark)
		"mustache":
			_sphere(dealer_accessory_root, 0.105, Vector3(-0.1, 2.02, 0.36), dark)
			_sphere(dealer_accessory_root, 0.105, Vector3(0.1, 2.02, 0.36), dark)
		"bowtie":
			_box(dealer_accessory_root, Vector3(0.18, 0.11, 0.08), Vector3(-0.1, 1.28, 0.30), red)
			_box(dealer_accessory_root, Vector3(0.18, 0.11, 0.08), Vector3(0.1, 1.28, 0.30), red)
		"cigar":
			var cigar := _cylinder(dealer_accessory_root, 0.035, 0.32, Vector3(0.22, 2.0, 0.37), _mat(Color("#85502e")))
			cigar.rotation.z = deg_to_rad(65.0)
		"tophat", "beanie", "partyhat", "cowboy", "halo", "horns", "viking", "crown":
			var hat_mat: Material = gold if accessory_id in ["halo", "crown", "viking"] else (red if accessory_id == "partyhat" else dark)
			if accessory_id == "halo":
				for i in range(16):
					var angle := TAU * float(i) / 16.0
					_sphere(dealer_accessory_root, 0.035, Vector3(cos(angle) * 0.36, 2.67, 0.0 + sin(angle) * 0.36), gold)
			elif accessory_id in ["horns", "viking"]:
				for side in [-1.0, 1.0]:
					var horn := _cylinder(dealer_accessory_root, 0.075, 0.42, Vector3(side * 0.25, 2.57, 0.0), hat_mat)
					horn.rotation.z = deg_to_rad(side * 32.0)
			else:
				var brim := _cylinder(dealer_accessory_root, 0.4 if accessory_id == "cowboy" else 0.32, 0.07, Vector3(0, 2.51, 0.0), hat_mat)
				if accessory_id != "cowboy":
					_cylinder(dealer_accessory_root, 0.22, 0.28, Vector3(0, 2.67, 0.0), hat_mat)
				if accessory_id == "crown":
					for i in range(6):
						var angle := TAU * float(i) / 6.0
						_sphere(dealer_accessory_root, 0.06, Vector3(cos(angle) * 0.26, 2.86, 0.0 + sin(angle) * 0.26), gold)
		"monocle":
			for i in range(12):
				var angle := TAU * float(i) / 12.0
				_sphere(dealer_accessory_root, 0.025, Vector3(0.14 + cos(angle) * 0.13, 2.18 + sin(angle) * 0.13, 0.37), gold)
		"headphones":
			for side in [-1.0, 1.0]:
				_sphere(dealer_accessory_root, 0.13, Vector3(side * 0.35, 2.15, 0.0), dark)
			_box(dealer_accessory_root, Vector3(0.5, 0.07, 0.08), Vector3(0, 2.48, 0.0), dark)
		"chain":
			for i in range(13):
				var x := -0.36 + float(i) * 0.06
				_sphere(dealer_accessory_root, 0.035, Vector3(x, 1.08 + abs(x) * 0.22, 0.33), gold)
		"gasmask":
			_sphere(dealer_accessory_root, 0.22, Vector3(0, 2.0, 0.36), dark)
			var filter := _cylinder(dealer_accessory_root, 0.11, 0.13, Vector3(0, 1.94, 0.57), gold)
			filter.rotation.x = deg_to_rad(90.0)

func set_cosmetics(gun_skin_id: String, accessory_id: String) -> void:
	set_gun_skin(gun_skin_id)
	set_dealer_accessory(accessory_id)

func _animate_player_action(kind: String) -> void:
	if player_hands == null:
		return
	var is_shot := kind == "shot"
	var distance := 0.10 if is_shot else 0.055
	var duration := 0.07 if is_shot else 0.14
	var start := player_hands.position
	var tween := create_tween()
	tween.tween_property(player_hands, "position", start + Vector3(0, -distance, distance * 0.45), duration)
	tween.tween_property(player_hands, "position", start, duration * 1.7)
	if gun_root:
		var gun_start := gun_root.position
		var gun_rotation := gun_root.rotation_degrees
		var gun_tween := create_tween()
		gun_tween.tween_property(gun_root, "position", gun_start + Vector3(0, -distance * 0.55, distance), duration)
		gun_tween.parallel().tween_property(gun_root, "rotation_degrees", gun_rotation + Vector3(-5.0 if is_shot else -2.0, 0, 0), duration)
		gun_tween.tween_property(gun_root, "position", gun_start, duration * 1.7)
		gun_tween.parallel().tween_property(gun_root, "rotation_degrees", gun_rotation, duration * 1.7)
