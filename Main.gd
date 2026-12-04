extends Node3D

# --- Hero & Camera ---
var hero: CharacterBody3D
var cam_pivot: Node3D
var camera: Camera3D
var sky_mat: ProceduralSkyMaterial
var hud_label: Label

# --- Movement & Flight ---
var walk_speed: float = 10.0
var jump_velocity: float = 14.0
var flight_speed: float = 35.0
var boost_speed: float = 110.0
var gravity: float = 30.0
var is_flying: bool = false
var is_boosting: bool = false

# --- Touch Controls ---
var joy_index: int = -1
var joy_origin: Vector2 = Vector2.ZERO
var joy_input: Vector2 = Vector2.ZERO
var cam_index: int = -1

func _ready() -> void:
	_setup_environment()
	_setup_city()
	_setup_hero()
	_setup_hud()

func _setup_environment() -> void:
	var world_env: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	var sky: Sky = Sky.new()
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.12, 0.42, 0.85)
	sky_mat.sky_horizon_color = Color(0.55, 0.75, 0.95)
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	world_env.environment = env
	add_child(world_env)

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45.0, 35.0, 0.0)
	sun.shadow_enabled = true
	add_child(sun)

func _setup_city() -> void:
	# Ground
	var ground: StaticBody3D = StaticBody3D.new()
	var g_mesh: MeshInstance3D = MeshInstance3D.new()
	var g_box: BoxMesh = BoxMesh.new()
	g_box.size = Vector3(500.0, 1.0, 500.0)
	var g_mat: StandardMaterial3D = StandardMaterial3D.new()
	g_mat.albedo_color = Color(0.18, 0.19, 0.22)
	g_box.material = g_mat
	g_mesh.mesh = g_box
	ground.add_child(g_mesh)

	var g_col: CollisionShape3D = CollisionShape3D.new()
	var g_shape: BoxShape3D = BoxShape3D.new()
	g_shape.size = Vector3(500.0, 1.0, 500.0)
	g_col.shape = g_shape
	ground.add_child(g_col)
	ground.position = Vector3(0.0, -0.5, 0.0)
	add_child(ground)

	# Procedural Skyscrapers
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 42
	for x in range(-160, 161, 40):
		for z in range(-160, 161, 40):
			if abs(x) < 35 and abs(z) < 35:
				continue
			var h: float = rng.randf_range(25.0, 95.0)
			var w: float = rng.randf_range(14.0, 22.0)
			var b: StaticBody3D = StaticBody3D.new()
			var b_mesh: MeshInstance3D = MeshInstance3D.new()
			var box: BoxMesh = BoxMesh.new()
			box.size = Vector3(w, h, w)
			var mat: StandardMaterial3D = StandardMaterial3D.new()
			var shade: float = rng.randf_range(0.25, 0.55)
			mat.albedo_color = Color(shade, shade + 0.03, shade + 0.08)
			box.material = mat
			b_mesh.mesh = box
			b.add_child(b_mesh)

			var b_col: CollisionShape3D = CollisionShape3D.new()
			var shape: BoxShape3D = BoxShape3D.new()
			shape.size = Vector3(w, h, w)
			b_col.shape = shape
			b.add_child(b_col)

			b.position = Vector3(float(x), h / 2.0, float(z))
			add_child(b)

func _setup_hero() -> void:
	hero = CharacterBody3D.new()
	hero.position = Vector3(0.0, 2.0, 0.0)

	var h_mesh: MeshInstance3D = MeshInstance3D.new()
	var cap: CapsuleMesh = CapsuleMesh.new()
	cap.radius = 0.45
	cap.height = 1.8
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.85, 0.12, 0.15)
	cap.material = mat
	h_mesh.mesh = cap
	hero.add_child(h_mesh)

	var h_col: CollisionShape3D = CollisionShape3D.new()
	var shape: CapsuleShape3D = CapsuleShape3D.new()
	shape.radius = 0.45
	shape.height = 1.8
	h_col.shape = shape
	hero.add_child(h_col)

	cam_pivot = Node3D.new()
	cam_pivot.position = Vector3(0.0, 1.4, 0.0)
	hero.add_child(cam_pivot)

	var spring: SpringArm3D = SpringArm3D.new()
	spring.spring_length = 6.5
	cam_pivot.add_child(spring)

	camera = Camera3D.new()
	camera.fov = 72.0
	spring.add_child(camera)

	add_child(hero)

func _setup_hud() -> void:
	var canvas: CanvasLayer = CanvasLayer.new()
	add_child(canvas)

	hud_label = Label.new()
	hud_label.position = Vector2(30.0, 25.0)
	hud_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_label.add_theme_font_size_override("font_size", 26)
	hud_label.text = "ALT: 0m | GROUND"
	canvas.add_child(hud_label)

	# FLY Button
	var fly_btn: Button = _make_btn("FLY", Vector2(1060.0, 420.0), Vector2(170.0, 80.0))
	fly_btn.pressed.connect(func() -> void:
		is_flying = not is_flying
		if is_flying:
			hero.velocity.y = 8.0
		else:
			is_boosting = false
	)
	canvas.add_child(fly_btn)

	# BOOST Button
	var boost_btn: Button = _make_btn("BOOST", Vector2(1060.0, 520.0), Vector2(170.0, 80.0))
	boost_btn.button_down.connect(func() -> void:
		if is_flying:
			is_boosting = true
	)
	boost_btn.button_up.connect(func() -> void:
		is_boosting = false
	)
	canvas.add_child(boost_btn)

	# JUMP Button
	var jump_btn: Button = _make_btn("JUMP", Vector2(870.0, 520.0), Vector2(160.0, 80.0))
	jump_btn.pressed.connect(func() -> void:
		if not is_flying and hero.is_on_floor():
			hero.velocity.y = jump_velocity
	)
	canvas.add_child(jump_btn)

func _make_btn(txt: String, pos: Vector2, sz: Vector2) -> Button:
	var b: Button = Button.new()
	b.text = txt
	b.position = pos
	b.size = sz
	b.add_theme_font_size_override("font_size", 24)
	return b

func _unhandled_input(event: InputEvent) -> void:
	var half_w: float = get_viewport().get_visible_rect().size.x * 0.5
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if touch.pressed:
			if touch.position.x < half_w and joy_index == -1:
				joy_index = touch.index
				joy_origin = touch.position
			elif touch.position.x >= half_w and cam_index == -1:
				cam_index = touch.index
		else:
			if touch.index == joy_index:
				joy_index = -1
				joy_input = Vector2.ZERO
			elif touch.index == cam_index:
				cam_index = -1
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event as InputEventScreenDrag
		if drag.index == joy_index:
			var diff: Vector2 = drag.position - joy_origin
			joy_input = diff.limit_length(90.0) / 90.0
		elif drag.index == cam_index:
			hero.rotate_y(-drag.relative.x * 0.005)
			cam_pivot.rotate_x(-drag.relative.y * 0.005)
			cam_pivot.rotation.x = clampf(cam_pivot.rotation.x, deg_to_rad(-80.0), deg_to_rad(80.0))

func _physics_process(delta: float) -> void:
	var cam_basis: Basis = camera.global_transform.basis
	var forward: Vector3 = -cam_basis.z
	var right: Vector3 = cam_basis.x

	if is_flying:
		var dir: Vector3 = (forward * -joy_input.y + right * joy_input.x).normalized()
		var spd: float = boost_speed if is_boosting else flight_speed
		hero.velocity = hero.velocity.lerp(dir * spd, 6.0 * delta)
	else:
		forward.y = 0.0
		right.y = 0.0
		var dir: Vector3 = (forward.normalized() * -joy_input.y + right.normalized() * joy_input.x).normalized()
		if not hero.is_on_floor():
			hero.velocity.y -= gravity * delta
		hero.velocity.x = lerpf(hero.velocity.x, dir.x * walk_speed, 10.0 * delta)
		hero.velocity.z = lerpf(hero.velocity.z, dir.z * walk_speed, 10.0 * delta)

	hero.move_and_slide()

	# Supersonic FOV & Space Transition
	var target_fov: float = 98.0 if (is_flying and is_boosting) else 72.0
	camera.fov = lerpf(camera.fov, target_fov, 8.0 * delta)

	var alt: float = maxf(0.0, hero.global_position.y)
	var space_f: float = clampf((alt - 60.0) / 280.0, 0.0, 1.0)
	sky_mat.sky_top_color = Color(0.12, 0.42, 0.85).lerp(Color(0.0, 0.0, 0.02), space_f)
	sky_mat.sky_horizon_color = Color(0.55, 0.75, 0.95).lerp(Color(0.02, 0.04, 0.1), space_f)

	var mode_txt: String = "SPACE" if space_f > 0.8 else ("BOOST" if is_boosting else ("FLYING" if is_flying else "GROUND"))
	hud_label.text = "ALT: %dm | %s" % [int(alt), mode_txt]
