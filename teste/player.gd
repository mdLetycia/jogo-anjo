class_name Player
extends CharacterBody3D
## Jogador em primeira pessoa: movimento, câmera, raio de interação e braços visíveis.

const WALK_SPEED := 3.2
const CARRY_SPEED := 1.8
const GRAVITY := 18.0
const MOUSE_SENS := 0.0022
const HEAD_HEIGHT := 1.62

const SKIN_COLOR := Color(0.78, 0.58, 0.44)
const SHIRT_COLOR := Color(0.55, 0.68, 0.85)
const PAJAMA_COLOR := Color(0.38, 0.30, 0.62)

var locked := false      # true = sem movimento/olhar (cenas)
var carrying := false    # carregando o homem (anda mais devagar)
var shake := 0.0         # intensidade do tremor de câmera
var look_id := ""        # id do objeto interativo que está na mira

var head: Node3D
var camera: Camera3D
var ray: RayCast3D
var arms: Node3D
var arm_l: Node3D
var arm_r: Node3D
var held_holder: Node3D
var skin_mat: StandardMaterial3D
var sleeve_mat: StandardMaterial3D

var pitch := 0.0
var bob_t := 0.0
var reach_amount := 0.0
var rest_r := Vector3.ZERO
var _reach_tween: Tween


func _ready() -> void:
	collision_layer = 8
	collision_mask = 1

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.75
	col.shape = cap
	col.position.y = 0.875
	add_child(col)

	head = Node3D.new()
	head.position.y = HEAD_HEIGHT
	add_child(head)

	camera = Camera3D.new()
	camera.fov = 72.0
	camera.near = 0.02
	head.add_child(camera)
	camera.make_current()

	ray = RayCast3D.new()
	ray.target_position = Vector3(0, 0, -2.4)
	ray.collision_mask = 3
	ray.collide_with_areas = false
	camera.add_child(ray)

	_build_arms()


func _unhandled_input(event: InputEvent) -> void:
	if locked:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * MOUSE_SENS)
		pitch = clampf(pitch - event.relative.y * MOUSE_SENS, -1.45, 1.45)


func _physics_process(delta: float) -> void:
	var dir := Vector3.ZERO
	if not locked:
		var x := int(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) \
			- int(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))
		var z := int(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) \
			- int(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))
		dir = (global_transform.basis * Vector3(x, 0, z)).normalized()

	var speed := CARRY_SPEED if carrying else WALK_SPEED
	velocity.x = lerpf(velocity.x, dir.x * speed, 12.0 * delta)
	velocity.z = lerpf(velocity.z, dir.z * speed, 12.0 * delta)
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()

	look_id = ""
	if not locked and ray.is_colliding():
		var c := ray.get_collider()
		if c != null and c.has_meta("id"):
			look_id = str(c.get_meta("id"))


func _process(delta: float) -> void:
	var moving := clampf(Vector2(velocity.x, velocity.z).length() / WALK_SPEED, 0.0, 1.0)
	bob_t += delta * (2.0 + 8.0 * moving)
	camera.position.y = sin(bob_t) * 0.03 * moving
	camera.position.x = cos(bob_t * 0.5) * 0.02 * moving
	var k := 0.25 + moving
	arms.position = Vector3(cos(bob_t * 0.5) * 0.008 * k, sin(bob_t) * 0.01 * k, 0.0)
	arm_r.position = rest_r + Vector3(0.0, 0.05, -0.18) * reach_amount
	arm_r.rotation_degrees.x = 14.0 + 20.0 * reach_amount
	camera.h_offset = randf_range(-1.0, 1.0) * shake
	camera.v_offset = randf_range(-1.0, 1.0) * shake
	head.rotation.x = pitch


## Chamado pelo prólogo quando o jogador aperta E / clique.
func try_interact() -> String:
	if locked or look_id == "":
		return ""
	reach()
	return look_id


func reach() -> void:
	if _reach_tween and _reach_tween.is_valid():
		_reach_tween.kill()
	_reach_tween = create_tween()
	_reach_tween.tween_property(self, "reach_amount", 1.0, 0.12)
	_reach_tween.tween_property(self, "reach_amount", 0.0, 0.25)


func set_sleeve_color(c: Color) -> void:
	sleeve_mat.albedo_color = c


func hold_item(item: Node3D) -> void:
	clear_item()
	held_holder.add_child(item)


func clear_item() -> void:
	for c in held_holder.get_children():
		c.queue_free()


func lie_down(pos: Vector3, yaw: float, instant := false) -> Tween:
	locked = true
	global_position = pos
	velocity = Vector3.ZERO
	rotation.y = yaw
	arms.visible = false
	var d := 0.01 if instant else 1.2
	var t := create_tween().set_parallel(true)
	t.tween_property(head, "position:y", 0.28, d)
	t.tween_property(self, "pitch", 1.25, d)
	return t


func stand_up(pos: Vector3, yaw: float) -> Tween:
	global_position = pos
	velocity = Vector3.ZERO
	rotation.y = yaw
	arms.visible = true
	var t := create_tween().set_parallel(true)
	t.tween_property(head, "position:y", HEAD_HEIGHT, 1.0)
	t.tween_property(self, "pitch", 0.0, 1.0)
	return t


func face(yaw: float, dur := 0.8) -> Tween:
	var start := rotation.y
	var t := create_tween()
	t.tween_method(func(v: float) -> void: rotation.y = lerp_angle(start, yaw, v), 0.0, 1.0, dur)
	return t


# ------------------------------------------------------------ Braços
func _mesh(parent: Node, mesh: Mesh, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	m.rotation_degrees = rot
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


func _capsule(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	return c


func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


func _build_arms() -> void:
	skin_mat = StandardMaterial3D.new()
	skin_mat.albedo_color = SKIN_COLOR
	skin_mat.roughness = 0.7
	sleeve_mat = StandardMaterial3D.new()
	sleeve_mat.albedo_color = SHIRT_COLOR
	sleeve_mat.roughness = 0.9

	arms = Node3D.new()
	camera.add_child(arms)
	arm_r = _make_arm(1.0)
	arm_l = _make_arm(-1.0)
	rest_r = arm_r.position

	held_holder = Node3D.new()
	held_holder.position = Vector3(0.03, -0.2, -0.55)
	arms.add_child(held_holder)


func _make_arm(side: float) -> Node3D:
	var a := Node3D.new()
	a.position = Vector3(0.22 * side, -0.34, -0.16)
	a.rotation_degrees = Vector3(14.0, 9.0 * side, 0.0)
	arms.add_child(a)

	_mesh(a, _capsule(0.042, 0.55), Vector3(0, 0, -0.275), skin_mat, Vector3(90, 0, 0))   # antebraço
	_mesh(a, _capsule(0.056, 0.34), Vector3(0, 0, -0.12), sleeve_mat, Vector3(90, 0, 0))  # manga
	_mesh(a, _box(Vector3(0.085, 0.028, 0.09)), Vector3(0, 0, -0.60), skin_mat)           # palma
	for fx in [-0.03, -0.01, 0.01, 0.03]:
		_mesh(a, _box(Vector3(0.017, 0.02, 0.065)), Vector3(fx, -0.004, -0.69), skin_mat, Vector3(-12, 0, 0))
	_mesh(a, _capsule(0.014, 0.06), Vector3(-0.055 * side, 0.0, -0.62), skin_mat, Vector3(90, 0, 25.0 * side))  # polegar
	return a
