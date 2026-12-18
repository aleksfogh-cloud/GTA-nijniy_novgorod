extends Node3D

const CITY_SIZE := 7
const BLOCK_GAP := 22.0

var player: CharacterBody3D
var car: CharacterBody3D
var camera: Camera3D
var driving := false
var touch := {"forward": false, "back": false, "left": false, "right": false}
var speed := 0.0
var car_heading := 0.0
var hud_label: Label
var prompt_label: Label

func _ready() -> void:
    _make_world()
    _make_city()
    _make_player()
    _make_car()
    _make_camera()
    _make_hud()

func _make_world() -> void:
    var env := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_COLOR
    environment.background_color = Color(0.48, 0.70, 0.88)
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.72, 0.75, 0.82)
    environment.ambient_light_energy = 0.8
    env.environment = environment
    add_child(env)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-52, -30, 0)
    sun.light_energy = 1.25
    sun.shadow_enabled = true
    add_child(sun)

    var ground := StaticBody3D.new()
    ground.position = Vector3(0, -0.35, 0)
    var ground_shape := CollisionShape3D.new()
    var ground_box := BoxShape3D.new()
    ground_box.size = Vector3(340, 0.5, 340)
    ground_shape.shape = ground_box
    ground.add_child(ground_shape)
    add_child(ground)
    _box(self, Vector3(0, -0.35, 0), Vector3(340, 0.5, 340), Color(0.20, 0.34, 0.22))

func _make_city() -> void:
    var rng := RandomNumberGenerator.new()
    rng.randomize()
    for x in range(-CITY_SIZE, CITY_SIZE + 1):
        for z in range(-CITY_SIZE, CITY_SIZE + 1):
            var px := float(x) * BLOCK_GAP
            var pz := float(z) * BLOCK_GAP
            # Roads form a simple city grid.
            if x % 2 == 0:
                _box(self, Vector3(px, -0.06, pz), Vector3(8.5, 0.12, 21.5), Color(0.12, 0.13, 0.15))
            if z % 2 == 0:
                _box(self, Vector3(px, -0.05, pz), Vector3(21.5, 0.12, 8.5), Color(0.12, 0.13, 0.15))
            if abs(x) % 2 == 1 and abs(z) % 2 == 1:
                var h := rng.randf_range(7.0, 25.0)
                var w := rng.randf_range(9.0, 13.0)
                var d := rng.randf_range(9.0, 13.0)
                var palette := [Color(0.58,0.52,0.45), Color(0.68,0.62,0.52), Color(0.43,0.49,0.55), Color(0.72,0.69,0.61)]
                var c: Color = palette[rng.randi_range(0, palette.size()-1)]
                _box(self, Vector3(px, h * 0.5, pz), Vector3(w, h, d), c)
                # Dark windows on the street-facing side.
                for floor_i in range(1, int(h / 3.5)):
                    for win_i in range(2):
                        _box(self, Vector3(px - 2.5 + win_i * 5.0, floor_i * 3.3, pz - d * 0.501), Vector3(1.5, 1.2, 0.08), Color(0.12,0.22,0.30))

    # Landmark-like broad riverfront strip at the edge of the playable area.
    _box(self, Vector3(0, -0.08, -158), Vector3(330, 0.15, 18), Color(0.10, 0.28, 0.42))
    _box(self, Vector3(0, 0.02, -146), Vector3(330, 0.25, 3), Color(0.65, 0.62, 0.53))

func _make_player() -> void:
    player = CharacterBody3D.new()
    player.name = "Player"
    player.position = Vector3(0, 1.1, 5)
    add_child(player)

    var collision := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.42
    capsule.height = 1.8
    collision.shape = capsule
    player.add_child(collision)

    var body := MeshInstance3D.new()
    var mesh := CapsuleMesh.new()
    mesh.radius = 0.42
    mesh.height = 1.8
    body.mesh = mesh
    body.position.y = 0.0
    body.material_override = _mat(Color(0.12, 0.30, 0.78))
    player.add_child(body)

    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.22
    head_mesh.height = 0.44
    head.mesh = head_mesh
    head.position.y = 0.85
    head.material_override = _mat(Color(0.83, 0.66, 0.50))
    player.add_child(head)

func _make_car() -> void:
    car = CharacterBody3D.new()
    car.name = "Focus"
    car.position = Vector3(4.0, 0.8, 5.0)
    add_child(car)

    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(2.1, 1.2, 4.2)
    collision.shape = shape
    car.add_child(collision)

    _box(car, Vector3(0, 0, 0), Vector3(2.1, 0.8, 4.2), Color(0.72, 0.12, 0.08))
    _box(car, Vector3(0, 0.65, -0.25), Vector3(1.75, 0.75, 2.0), Color(0.13, 0.20, 0.25))
    _box(car, Vector3(0, 0.58, 1.75), Vector3(1.7, 0.22, 0.12), Color(0.95, 0.88, 0.66))
    _box(car, Vector3(0, 0.58, -2.08), Vector3(1.7, 0.22, 0.12), Color(0.75, 0.05, 0.04))
    for side in [-1.0, 1.0]:
        for front in [-1.0, 1.0]:
            var wheel := MeshInstance3D.new()
            var wheel_mesh := CylinderMesh.new()
            wheel_mesh.top_radius = 0.42
            wheel_mesh.bottom_radius = 0.42
            wheel_mesh.height = 0.24
            wheel.mesh = wheel_mesh
            wheel.rotation_degrees.z = 90
            wheel.position = Vector3(side * 1.05, -0.22, front * 1.35)
            wheel.material_override = _mat(Color(0.045, 0.045, 0.05))
            car.add_child(wheel)

func _make_camera() -> void:
    camera = Camera3D.new()
    camera.current = true
    camera.fov = 72
    add_child(camera)
    _update_camera(1.0)

func _make_hud() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)

    hud_label = Label.new()
    hud_label.position = Vector2(20, 18)
    hud_label.add_theme_font_size_override("font_size", 24)
    hud_label.add_theme_color_override("font_color", Color.WHITE)
    hud_label.text = "GTA: НИЖНИЙ НОВГОРОД  |  ПРОТОТИП"
    layer.add_child(hud_label)

    prompt_label = Label.new()
    prompt_label.position = Vector2(20, 55)
    prompt_label.add_theme_font_size_override("font_size", 18)
    prompt_label.add_theme_color_override("font_color", Color(1, 0.92, 0.65))
    layer.add_child(prompt_label)

    _add_touch_button(layer, "▲", Vector2(35, -175), "forward")
    _add_touch_button(layer, "▼", Vector2(35, -85), "back")
    _add_touch_button(layer, "◀", Vector2(125, -85), "left")
    _add_touch_button(layer, "▶", Vector2(215, -85), "right")

    var interact := Button.new()
    interact.text = "СЕСТЬ / ВЫЙТИ"
    interact.position = Vector2(-210, -115)
    interact.size = Vector2(185, 70)
    interact.anchor_left = 1.0
    interact.anchor_right = 1.0
    interact.anchor_top = 1.0
    interact.anchor_bottom = 1.0
    interact.add_theme_font_size_override("font_size", 18)
    interact.pressed.connect(_toggle_vehicle)
    layer.add_child(interact)

func _add_touch_button(layer: CanvasLayer, caption: String, offset: Vector2, action: String) -> void:
    var b := Button.new()
    b.text = caption
    b.size = Vector2(78, 78)
    b.position = Vector2(25, -100) + offset
    b.anchor_top = 1.0
    b.anchor_bottom = 1.0
    b.add_theme_font_size_override("font_size", 27)
    b.button_down.connect(_set_touch.bind(action, true))
    b.button_up.connect(_set_touch.bind(action, false))
    layer.add_child(b)

func _set_touch(action: String, value: bool) -> void:
    touch[action] = value

func _toggle_vehicle() -> void:
    if not driving:
        if player.global_position.distance_to(car.global_position) < 5.0:
            driving = true
            player.visible = false
            player.set_physics_process(false)
            speed = 0.0
    else:
        driving = false
        player.global_position = car.global_position + car.global_basis.x * 2.2 + Vector3.UP * 0.2
        player.visible = true
        player.set_physics_process(true)
        player.velocity = Vector3.ZERO

func _physics_process(delta: float) -> void:
    var f := Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or touch.forward
    var b := Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or touch.back
    var l := Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or touch.left
    var r := Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or touch.right

    if driving:
        var throttle := float(f) - float(b)
        var steering := float(r) - float(l)
        speed = move_toward(speed, throttle * 19.0, 12.0 * delta)
        car_heading -= steering * delta * clamp(abs(speed) / 7.0, 0.15, 1.0) * 1.8
        car.rotation.y = car_heading
        var forward_dir := -car.global_basis.z
        car.velocity = forward_dir * speed
        car.move_and_slide()
        prompt_label.text = "В машине: газ/тормоз и поворот. Подъедь к персонажу и нажми СЕСТЬ / ВЫЙТИ."
    else:
        var direction := Vector3.ZERO
        direction.x = float(r) - float(l)
        direction.z = float(b) - float(f)
        if direction.length() > 0.1:
            direction = direction.normalized()
            player.velocity.x = direction.x * 6.0
            player.velocity.z = direction.z * 6.0
            player.rotation.y = atan2(-direction.x, -direction.z)
        else:
            player.velocity.x = move_toward(player.velocity.x, 0.0, 25.0 * delta)
            player.velocity.z = move_toward(player.velocity.z, 0.0, 25.0 * delta)
        player.velocity.y -= 22.0 * delta
        player.move_and_slide()
        if player.is_on_floor():
            player.velocity.y = 0.0
        var near_car := player.global_position.distance_to(car.global_position) < 5.0
        prompt_label.text = "Подойди к красной машине и нажми СЕСТЬ / ВЫЙТИ." if near_car else "Найди красный универсал. WASD / стрелки или кнопки на экране."

    _update_camera(delta)

func _process(_delta: float) -> void:
    if driving:
        hud_label.text = "GTA: НИЖНИЙ НОВГОРОД  |  СКОРОСТЬ: %d" % int(abs(speed) * 5.0)
    else:
        hud_label.text = "GTA: НИЖНИЙ НОВГОРОД  |  СВОБОДНЫЙ РЕЖИМ"

func _update_camera(delta: float) -> void:
    var target: Vector3 = car.global_position if driving else player.global_position
    var behind: Vector3
    if driving:
        behind = car.global_basis.z * 9.0 + Vector3(0, 5.2, 0)
    else:
        behind = Vector3(0, 5.0, 9.0)
    var desired := target + behind
    camera.global_position = camera.global_position.lerp(desired, clamp(delta * 5.0, 0.0, 1.0))
    camera.look_at(target + Vector3(0, 1.0, 0), Vector3.UP)

func _mat(color: Color) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = 0.85
    return m

func _box(parent: Node, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
    var body := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    body.mesh = mesh
    body.position = pos
    body.material_override = _mat(color)
    parent.add_child(body)
    return body
