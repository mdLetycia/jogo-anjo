extends Node3D
## Menu principal 100% por script (Godot 4.2+).
## Cena: apartamento à noite, homem de asas enormes largado no sofá,
## título flutuando e botões na lateral esquerda. Novo Jogo / Continuar abrem a tela de slots.
## Uso: cena vazia com um Node3D na raiz + este script, definida como Main Scene.

const PROLOGUE_SCRIPT := "res://prologue.gd"
const GAME_TITLE := "MEU JOGO"

var cam: Camera3D
var title_label: Label3D
var torso: MeshInstance3D
var wing_l: Node3D
var wing_r: Node3D
var main_box: VBoxContainer
var options_box: VBoxContainer
var slots_box: VBoxContainer
var slots_title: Label
var continue_button: Button
var slot_buttons: Array[Button] = []
var slot_delete_buttons: Array[Button] = []
var slot_mode := "new"
var confirm: ConfirmationDialog
var pending_action := Callable()
var time := 0.0


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build_apartment()
	_build_man_on_sofa()
	_build_ui()
	_refresh_continue()


func _process(delta: float) -> void:
	time += delta
	title_label.position.y = 3.55 + sin(time * 1.4) * 0.1
	title_label.rotation.y = sin(time * 0.6) * 0.12
	var b := sin(time * 1.6) * 0.015
	torso.scale = Vector3(1.0 + b, 1.0, 1.0 + b)
	wing_r.rotation.z = sin(time * 0.8) * 0.025
	wing_l.rotation.z = -sin(time * 0.8) * 0.025
	cam.position.x = 0.6 + sin(time * 0.25) * 0.2
	cam.look_at(Vector3(1.0, 1.5, -2.0))


# ------------------------------------------------------------ Helpers 3D
func _add(parent: Node, mesh: Mesh, pos: Vector3, color: Color,
		rot := Vector3.ZERO, emit := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	if emit > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = emit
	m.material_override = mat
	m.position = pos
	m.rotation_degrees = rot
	parent.add_child(m)
	return m


func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


func _capsule(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	return c


func _sphere(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	return s


func _cyl(top: float, bottom: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	return c


func _omni(pos: Vector3, color: Color, energy: float, rng: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = true
	add_child(l)
	return l


# ------------------------------------------------------------ Apartamento
func _build_apartment() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.02, 0.02, 0.05)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.35, 0.33, 0.45)
	e.ambient_light_energy = 0.5
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	we.environment = e
	add_child(we)

	cam = Camera3D.new()
	cam.fov = 55
	cam.position = Vector3(0.6, 1.5, 2.5)
	add_child(cam)
	cam.look_at(Vector3(1.0, 1.5, -2.0))

	_add(self, _box(Vector3(10, 0.1, 8)), Vector3(0, -0.05, 0), Color(0.34, 0.21, 0.13))
	_add(self, _box(Vector3(10, 4, 0.1)), Vector3(0, 2, -3), Color(0.26, 0.22, 0.30))
	_add(self, _box(Vector3(0.1, 4, 8)), Vector3(-5, 2, 0), Color(0.24, 0.21, 0.28))
	_add(self, _box(Vector3(0.1, 4, 8)), Vector3(5, 2, 0), Color(0.24, 0.21, 0.28))
	_add(self, _box(Vector3(10, 0.1, 8)), Vector3(0, 4.05, 0), Color(0.2, 0.19, 0.24))
	_add(self, _box(Vector3(10, 0.12, 0.04)), Vector3(0, 0.06, -2.93), Color(0.12, 0.1, 0.12))

	# Janela com a cidade à noite
	var wx := -2.6
	_add(self, _box(Vector3(2.3, 1.9, 0.04)), Vector3(wx, 2.0, -2.94), Color(0.03, 0.05, 0.14), Vector3.ZERO, 0.6)
	_add(self, _box(Vector3(2.5, 0.1, 0.08)), Vector3(wx, 3.0, -2.93), Color(0.9, 0.9, 0.9))
	_add(self, _box(Vector3(2.5, 0.1, 0.08)), Vector3(wx, 1.0, -2.93), Color(0.9, 0.9, 0.9))
	_add(self, _box(Vector3(0.1, 2.1, 0.08)), Vector3(wx - 1.2, 2.0, -2.93), Color(0.9, 0.9, 0.9))
	_add(self, _box(Vector3(0.1, 2.1, 0.08)), Vector3(wx + 1.2, 2.0, -2.93), Color(0.9, 0.9, 0.9))
	_add(self, _box(Vector3(0.06, 1.9, 0.08)), Vector3(wx, 2.0, -2.93), Color(0.9, 0.9, 0.9))
	_add(self, _sphere(0.12), Vector3(wx + 0.7, 2.7, -2.9), Color(0.95, 0.95, 1.0), Vector3.ZERO, 2.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 45:
		var p := Vector3(wx + rng.randf_range(-1.05, 1.05), rng.randf_range(1.1, 2.1), -2.9)
		_add(self, _box(Vector3(0.04, 0.05, 0.01)), p, Color(1.0, 0.85, 0.5), Vector3.ZERO, 1.5)

	# Tapete e mesinha
	_add(self, _box(Vector3(4.2, 0.02, 3.0)), Vector3(1.6, 0.01, -0.3), Color(0.45, 0.15, 0.17))
	_add(self, _box(Vector3(1.3, 0.05, 0.6)), Vector3(1.6, 0.4, 0.35), Color(0.2, 0.13, 0.09))
	for sx in [-0.55, 0.55]:
		for sz in [-0.22, 0.22]:
			_add(self, _box(Vector3(0.06, 0.38, 0.06)), Vector3(1.6 + sx, 0.19, 0.35 + sz), Color(0.12, 0.08, 0.06))
	_add(self, _cyl(0.05, 0.04, 0.09), Vector3(1.9, 0.475, 0.35), Color(0.9, 0.9, 0.85))

	# Abajur de chão com luz quente
	_add(self, _cyl(0.02, 0.02, 1.6), Vector3(4.3, 0.8, -2.2), Color(0.1, 0.1, 0.1))
	_add(self, _cyl(0.15, 0.26, 0.35), Vector3(4.3, 1.7, -2.2), Color(1.0, 0.75, 0.45), Vector3.ZERO, 2.0)
	_omni(Vector3(4.3, 1.6, -2.0), Color(1.0, 0.75, 0.45), 2.2, 8.0)
	_omni(Vector3(wx, 2.0, -2.3), Color(0.4, 0.55, 1.0), 1.2, 6.0)

	# Planta
	_add(self, _cyl(0.25, 0.2, 0.4), Vector3(-4.2, 0.2, -2.4), Color(0.5, 0.3, 0.2))
	for i in 6:
		var o := Vector3(rng.randf_range(-0.2, 0.2), 0.7 + rng.randf() * 0.7, rng.randf_range(-0.2, 0.2))
		_add(self, _sphere(0.25), Vector3(-4.2, 0, -2.4) + o, Color(0.15, 0.45, 0.2))

	# Título flutuante
	title_label = Label3D.new()
	title_label.text = GAME_TITLE
	title_label.font_size = 160
	title_label.pixel_size = 0.004
	title_label.outline_size = 24
	title_label.modulate = Color(1.0, 0.88, 0.5)
	title_label.outline_modulate = Color(0.12, 0.04, 0.0)
	title_label.position = Vector3(1.6, 3.55, -1.2)
	title_label.shaded = false
	add_child(title_label)


# ------------------------------------------------------------ Sofá + homem alado
func _build_man_on_sofa() -> void:
	var sofa := Node3D.new()
	sofa.position = Vector3(1.6, 0, -1.8)
	add_child(sofa)

	var fabric := Color(0.28, 0.33, 0.42)
	_add(sofa, _box(Vector3(2.4, 0.4, 1.0)), Vector3(0, 0.2, 0), fabric)
	_add(sofa, _box(Vector3(2.0, 0.2, 0.85)), Vector3(0, 0.5, 0.05), fabric.lightened(0.08))
	_add(sofa, _box(Vector3(2.4, 0.75, 0.28)), Vector3(0, 0.85, -0.36), fabric.darkened(0.1))
	_add(sofa, _box(Vector3(0.25, 0.55, 1.0)), Vector3(-1.2, 0.55, 0), fabric.darkened(0.05))
	_add(sofa, _box(Vector3(0.25, 0.55, 1.0)), Vector3(1.2, 0.55, 0), fabric.darkened(0.05))

	var skin := Color(0.33, 0.2, 0.14)
	var shirt := Color(0.9, 0.88, 0.82)
	var pants := Color(0.55, 0.52, 0.48)
	var hair := Color(0.07, 0.05, 0.05)

	wing_r = _build_wing(sofa, 1.0)
	wing_l = _build_wing(sofa, -1.0)

	torso = _add(sofa, _capsule(0.2, 0.75), Vector3(0, 1.0, -0.02), shirt)
	_add(sofa, _sphere(0.14), Vector3(0, 1.58, 0.03), skin)
	var cap := _add(sofa, _sphere(0.15), Vector3(0, 1.64, 0.0), hair)
	cap.scale = Vector3(1.0, 0.7, 1.0)
	# Dreads em volta da cabeça
	for i in 12:
		var a := TAU * i / 12.0
		var d := _add(sofa, _capsule(0.022, 0.34), Vector3(cos(a) * 0.13, 1.45, sin(a) * 0.13 + 0.02), hair)
		d.rotation_degrees = Vector3(sin(a) * 12.0, 0, -cos(a) * 12.0)

	for s in [-1.0, 1.0]:
		_add(sofa, _capsule(0.06, 0.42), Vector3(0.3 * s, 1.1, 0.04), shirt)
		_add(sofa, _capsule(0.055, 0.36), Vector3(0.3 * s, 0.84, 0.22), skin, Vector3(90, 0, 0))
		_add(sofa, _capsule(0.1, 0.56), Vector3(0.13 * s, 0.72, 0.28), pants, Vector3(90, 0, 0))
		_add(sofa, _capsule(0.09, 0.5), Vector3(0.13 * s, 0.37, 0.58), pants)
		_add(sofa, _box(Vector3(0.13, 0.07, 0.26)), Vector3(0.13 * s, 0.04, 0.66), Color(0.2, 0.12, 0.08))


func _build_wing(parent: Node3D, side: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = Vector3(0.28 * side, 1.3, -0.3)
	parent.add_child(pivot)
	for layer in 2:
		var n := 9 if layer == 0 else 7
		for i in n:
			var t := float(i) / (n - 1)
			var ang := lerpf(40.0, 100.0, t)
			var length := 1.5 + 0.9 * sin(t * PI)
			var width := 0.22
			if layer == 1:
				length *= 0.6
				width = 0.17
			var fp := Node3D.new()
			fp.rotation_degrees.z = -ang * side
			fp.position.z = 0.015 * i + (0.12 if layer == 1 else 0.0)
			pivot.add_child(fp)
			var col := Color(0.96, 0.94, 0.9).lerp(Color(0.8, 0.82, 0.9), t * 0.6)
			if layer == 1:
				col = col.darkened(0.05)
			_add(fp, _box(Vector3(width, length, 0.025)), Vector3(0, length / 2.0, 0), col)
	return pivot


# ------------------------------------------------------------ Interface
func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	# Degradê escuro na esquerda para dar leitura aos botões
	var grad := Gradient.new()
	grad.set_color(0, Color(0, 0, 0, 0.8))
	grad.set_color(1, Color(0, 0, 0, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.width = 256
	gt.height = 8
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0.5, 0)
	var shade := TextureRect.new()
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	margin.add_theme_constant_override("margin_left", 70)
	margin.add_theme_constant_override("margin_right", 20)
	margin.custom_minimum_size.x = 480
	root.add_child(margin)

	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(column)

	# --- Menu principal
	main_box = VBoxContainer.new()
	main_box.add_theme_constant_override("separation", 10)
	column.add_child(main_box)
	_add_button(main_box, "Novo Jogo", _on_new_game)
	continue_button = _add_button(main_box, "Continuar", _on_continue)
	_add_button(main_box, "Opções", _on_options)
	_add_button(main_box, "Sair", _on_quit)

	# --- Slots (usado por Novo Jogo e Continuar)
	slots_box = VBoxContainer.new()
	slots_box.add_theme_constant_override("separation", 10)
	slots_box.visible = false
	column.add_child(slots_box)
	slots_title = Label.new()
	slots_title.add_theme_font_size_override("font_size", 24)
	slots_title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.5))
	slots_box.add_child(slots_title)
	for i in SaveManager.SLOT_COUNT:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		slots_box.add_child(row)
		var sb := _add_button(row, "", _on_slot_pressed.bind(i))
		sb.custom_minimum_size = Vector2(340, 84)
		sb.add_theme_font_size_override("font_size", 16)
		sb.clip_text = true
		slot_buttons.append(sb)
		var db := _add_button(row, "Apagar", _on_slot_delete.bind(i))
		db.custom_minimum_size = Vector2(90, 84)
		db.add_theme_font_size_override("font_size", 16)
		slot_delete_buttons.append(db)
	_add_button(slots_box, "Voltar", _on_back)

	# --- Opções
	options_box = VBoxContainer.new()
	options_box.add_theme_constant_override("separation", 12)
	options_box.visible = false
	column.add_child(options_box)

	var vol_label := Label.new()
	vol_label.text = "Volume"
	options_box.add_child(vol_label)

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = db_to_linear(AudioServer.get_bus_volume_db(0))
	slider.custom_minimum_size = Vector2(280, 24)
	slider.value_changed.connect(_on_volume_changed)
	options_box.add_child(slider)

	var fs := CheckButton.new()
	fs.text = "Tela cheia"
	fs.button_pressed = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	fs.toggled.connect(_on_fullscreen_toggled)
	options_box.add_child(fs)

	_add_button(options_box, "Voltar", _on_back)

	# --- Diálogo de confirmação
	confirm = ConfirmationDialog.new()
	confirm.ok_button_text = "Sim"
	confirm.cancel_button_text = "Não"
	confirm.title = "Confirmar"
	confirm.confirmed.connect(_on_confirmed)
	add_child(confirm)


func _add_button(parent: Control, text: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(280, 50)
	b.add_theme_font_size_override("font_size", 22)
	b.add_theme_color_override("font_color", Color(0.95, 0.95, 1.0))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.88, 0.5))
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.25))
	b.add_theme_stylebox_override("normal", _btn_style(Color(1, 1, 1, 0.0)))
	b.add_theme_stylebox_override("hover", _btn_style(Color(1, 1, 1, 0.12)))
	b.add_theme_stylebox_override("pressed", _btn_style(Color(1, 1, 1, 0.2)))
	b.add_theme_stylebox_override("disabled", _btn_style(Color(1, 1, 1, 0.0)))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(callback)
	parent.add_child(b)
	return b


func _btn_style(bg: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_width_left = 3
	s.border_color = Color(1.0, 0.88, 0.5, 0.0 if bg.a == 0.0 else 1.0)
	s.content_margin_left = 18
	s.corner_radius_top_right = 6
	s.corner_radius_bottom_right = 6
	return s


# ------------------------------------------------------------ Slots
func _refresh_continue() -> void:
	continue_button.disabled = not SaveManager.any_save()


func _slot_text(i: int) -> String:
	var info := SaveManager.get_info(i)
	if info.is_empty():
		return "Slot %d\nVazio" % (i + 1)
	var mins := int(float(info["play_time"]) / 60.0)
	return "Slot %d  -  Prólogo\n%s\n%s  |  %d min jogados" % [i + 1, info["objective"], info["saved_at"], mins]


func _refresh_slots() -> void:
	for i in SaveManager.SLOT_COUNT:
		var exists := SaveManager.slot_exists(i)
		slot_buttons[i].text = _slot_text(i)
		slot_buttons[i].disabled = (slot_mode == "continue" and not exists)
		slot_delete_buttons[i].disabled = not exists


func _show_slots(mode: String) -> void:
	slot_mode = mode
	slots_title.text = "NOVO JOGO - escolha um slot" if mode == "new" else "CONTINUAR - escolha um slot"
	_refresh_slots()
	main_box.visible = false
	options_box.visible = false
	slots_box.visible = true


func _ask(text: String, action: Callable) -> void:
	pending_action = action
	confirm.dialog_text = text
	confirm.popup_centered(Vector2i(460, 140))


func _on_confirmed() -> void:
	if pending_action.is_valid():
		pending_action.call()
	pending_action = Callable()


func _on_slot_pressed(i: int) -> void:
	if slot_mode == "new":
		if SaveManager.slot_exists(i):
			_ask("Sobrescrever o Slot %d? O progresso atual será perdido." % (i + 1), func(): _start_new(i))
		else:
			_start_new(i)
	else:
		if SaveManager.load_game(i):
			_go_prologue()


func _on_slot_delete(i: int) -> void:
	_ask("Apagar o Slot %d? Isso não pode ser desfeito." % (i + 1), func():
		SaveManager.delete_slot(i)
		_refresh_slots()
		_refresh_continue()
	)


func _start_new(i: int) -> void:
	SaveManager.new_game(i)
	_go_prologue()


func _go_prologue() -> void:
	var tree := get_tree()
	var scene := Node3D.new()
	scene.set_script(load(PROLOGUE_SCRIPT))
	tree.root.add_child(scene)
	tree.current_scene = scene
	queue_free()


# ------------------------------------------------------------ Callbacks
func _on_new_game() -> void:
	_show_slots("new")


func _on_continue() -> void:
	_show_slots("continue")


func _on_options() -> void:
	main_box.visible = false
	slots_box.visible = false
	options_box.visible = true


func _on_back() -> void:
	options_box.visible = false
	slots_box.visible = false
	main_box.visible = true
	_refresh_continue()


func _on_quit() -> void:
	get_tree().quit()


func _on_volume_changed(value: float) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(value))


func _on_fullscreen_toggled(on: bool) -> void:
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED
	)
