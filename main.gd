extends Node3D

# Self-contained 3D demo. Character and environment are original procedural stand-ins,
# not extracted Resident Evil assets and not a photorealistic likeness.

const SAVE_PATH := "user://alcina_save.cfg"
const MOVE_SPEED := 3.2

var affection: int = 12
var trust: int = 8
var chapter: int = 0
var player: CharacterBody3D
var camera: Camera3D
var alcina: Node3D
var mobile_move := Vector2.ZERO
var dialogue_text: RichTextLabel
var chapter_label: Label
var stats_label: Label
var choices_box: VBoxContainer
var dialogue_panel: PanelContainer
var save_label: Label

const CHAPTERS := [
	{
		"title": "Глава I · Незваная гостья",
		"intro": "*Массивные двери закрываются за вашей спиной. В огромном зале пахнет воском, старым деревом и розами. Высокая хозяйка замка медленно поворачивается к вам.*\n\nАльцина: Добро пожаловать в мой дом. Надеюсь, дорога не слишком утомила вас?",
		"choices": [
			["Ваш замок великолепен, миледи.", 3, 2, "Альцина: Вы умеете делать комплименты. Это хорошее начало."],
			["Здесь довольно мрачно.", -1, 0, "Альцина: Не каждый способен оценить красоту старых стен."],
			["Я немного волнуюсь рядом с вами.", 2, 3, "Альцина: Как трогательно. Не стоит бояться меня… пока."]
		]
	},
	{
		"title": "Глава II · Чай в зимнем саду",
		"intro": "*Дождь тихо стучит по высоким стёклам. Альцина ставит фарфоровую чашку на столик и внимательно смотрит на вас.*\n\nАльцина: Расскажите, что привело вас сюда? Не каждый гость получает приглашение в мои покои.",
		"choices": [
			["Мне хотелось узнать вас поближе.", 4, 3, "Альцина: Смелое признание. Возможно, мне понравится ваша искренность."],
			["Я ищу приключений.", 1, 0, "Альцина: В этом доме приключений более чем достаточно."],
			["Я хочу довериться моменту.", 2, 2, "Альцина: Тогда не будем торопить события."]
		]
	},
	{
		"title": "Глава III · Лунный балкон",
		"intro": "*Ночной ветер колышет тяжёлые портьеры. За балюстрадой серебрится сад. Альцина смотрит вдаль.*\n\nАльцина: Люди так часто обещают остаться. А потом уходят. Почему я должна верить вам?",
		"choices": [
			["Я докажу это поступками.", 4, 5, "Альцина: Поступки… Именно они имеют значение."],
			["Вы не обязаны мне верить сразу.", 2, 4, "Альцина: Разумный ответ. Доверие нельзя требовать."],
			["Потому что я не боюсь вас.", 1, -1, "Альцина: Осторожнее с подобной уверенностью."]
		]
	}
]

func _ready() -> void:
	_build_environment()
	_build_character()
	_build_player()
	_build_ui()
	_load_progress()
	_show_chapter(chapter)

func _material(color: Color, roughness: float = 0.72, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m

func _mesh_box(parent: Node3D, label: String, pos: Vector3, size: Vector3, color: Color, roughness: float = 0.75) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.name = label
	var m := BoxMesh.new()
	m.size = size
	n.mesh = m
	n.position = pos
	n.material_override = _material(color, roughness)
	parent.add_child(n)
	return n

func _mesh_sphere(parent: Node3D, label: String, pos: Vector3, scale_v: Vector3, color: Color, roughness: float = 0.7) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.name = label
	var m := SphereMesh.new()
	m.radius = 0.5
	m.height = 1.0
	n.mesh = m
	n.position = pos
	n.scale = scale_v
	n.material_override = _material(color, roughness)
	parent.add_child(n)
	return n

func _mesh_cylinder(parent: Node3D, label: String, pos: Vector3, top_r: float, bottom_r: float, height_v: float, color: Color, sides: int = 16) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.name = label
	var m := CylinderMesh.new()
	m.top_radius = top_r
	m.bottom_radius = bottom_r
	m.height = height_v
	m.radial_segments = sides
	n.mesh = m
	n.position = pos
	n.material_override = _material(color, 0.62)
	parent.add_child(n)
	return n

func _add_light(parent: Node3D, pos: Vector3, color: Color, energy: float, radius: float) -> void:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = color
	light.light_energy = energy
	light.omni_range = radius
	light.shadow_enabled = false
	parent.add_child(light)

func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.018, 0.009, 0.018)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.48, 0.36, 0.39)
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = env
	add_child(world)

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-48, -28, 0)
	key.light_color = Color(1.0, 0.78, 0.62)
	key.light_energy = 0.72
	key.shadow_enabled = true
	add_child(key)

	# Main hall shell, raised ceiling and polished dark floor.
	_mesh_box(self, "Floor", Vector3(0, -0.22, 0), Vector3(20, 0.44, 20), Color(0.075, 0.055, 0.06))
	_mesh_box(self, "BackWall", Vector3(0, 4.5, -9.7), Vector3(20, 9, 0.5), Color(0.13, 0.045, 0.065))
	_mesh_box(self, "LeftWall", Vector3(-9.7, 4.5, 0), Vector3(0.5, 9, 20), Color(0.105, 0.035, 0.052))
	_mesh_box(self, "RightWall", Vector3(9.7, 4.5, 0), Vector3(0.5, 9, 20), Color(0.105, 0.035, 0.052))
	_mesh_box(self, "Ceiling", Vector3(0, 9.0, 0), Vector3(20, 0.4, 20), Color(0.055, 0.035, 0.045))
	_mesh_box(self, "Carpet", Vector3(0, 0.012, 0), Vector3(4.8, 0.035, 17), Color(0.25, 0.012, 0.04))
	_mesh_box(self, "CarpetBorderL", Vector3(-2.32, 0.035, 0), Vector3(0.08, 0.02, 17), Color(0.67, 0.48, 0.24))
	_mesh_box(self, "CarpetBorderR", Vector3(2.32, 0.035, 0), Vector3(0.08, 0.02, 17), Color(0.67, 0.48, 0.24))

	# Tall columns with capitals and bases.
	for x in [-7.2, -3.8, 3.8, 7.2]:
		for z in [-7.5, -2.0, 4.0]:
			_mesh_cylinder(self, "StoneColumn", Vector3(x, 3.55, z), 0.28, 0.38, 7.1, Color(0.28, 0.22, 0.22), 12)
			_mesh_box(self, "ColumnBase", Vector3(x, 0.22, z), Vector3(0.95, 0.44, 0.95), Color(0.36, 0.28, 0.25))
			_mesh_box(self, "ColumnCapital", Vector3(x, 7.18, z), Vector3(0.9, 0.32, 0.9), Color(0.48, 0.36, 0.25))

	# Tall gothic-style window recesses and mullions on rear wall.
	for x in [-5.7, 0.0, 5.7]:
		_mesh_box(self, "WindowDarkGlass", Vector3(x, 4.8, -9.42), Vector3(2.2, 5.2, 0.08), Color(0.025, 0.045, 0.09), 0.25)
		_mesh_box(self, "WindowFrameL", Vector3(x - 1.18, 4.8, -9.3), Vector3(0.16, 5.6, 0.18), Color(0.58, 0.42, 0.28), 0.48)
		_mesh_box(self, "WindowFrameR", Vector3(x + 1.18, 4.8, -9.3), Vector3(0.16, 5.6, 0.18), Color(0.58, 0.42, 0.28), 0.48)
		_mesh_box(self, "WindowCross", Vector3(x, 4.8, -9.28), Vector3(2.25, 0.12, 0.2), Color(0.58, 0.42, 0.28), 0.48)
		_mesh_box(self, "WindowMullion", Vector3(x, 4.8, -9.26), Vector3(0.12, 5.3, 0.2), Color(0.58, 0.42, 0.28), 0.48)

	# Dais, throne-like chair and velvet drapes.
	_mesh_box(self, "Dais", Vector3(0, 0.22, -6.2), Vector3(5.2, 0.44, 1.8), Color(0.20, 0.11, 0.10))
	_mesh_box(self, "ThroneSeat", Vector3(0, 0.9, -7.0), Vector3(1.8, 0.28, 0.85), Color(0.30, 0.018, 0.045))
	_mesh_box(self, "ThroneBack", Vector3(0, 1.8, -7.35), Vector3(1.8, 1.9, 0.3), Color(0.30, 0.018, 0.045))
	_mesh_box(self, "ThroneGoldTrim", Vector3(0, 2.8, -7.32), Vector3(1.95, 0.12, 0.4), Color(0.68, 0.48, 0.23), 0.42)
	_mesh_box(self, "LeftDrape", Vector3(-3.5, 4.6, -9.0), Vector3(1.0, 8.0, 0.25), Color(0.22, 0.012, 0.035))
	_mesh_box(self, "RightDrape", Vector3(3.5, 4.6, -9.0), Vector3(1.0, 8.0, 0.25), Color(0.22, 0.012, 0.035))

	# Chandelier: gold ring, arms and warm bulbs.
	_mesh_cylinder(self, "ChandelierCore", Vector3(0, 7.35, -1.0), 0.32, 0.42, 0.55, Color(0.62, 0.43, 0.20), 12)
	_mesh_cylinder(self, "ChandelierRing", Vector3(0, 6.95, -1.0), 1.8, 1.8, 0.12, Color(0.62, 0.43, 0.20), 24)
	for i in range(8):
		var a := TAU * float(i) / 8.0
		var p := Vector3(cos(a) * 1.55, 6.85, -1.0 + sin(a) * 1.55)
		_mesh_cylinder(self, "ChandelierCandle", p + Vector3(0, 0.22, 0), 0.055, 0.07, 0.42, Color(0.84, 0.75, 0.58), 8)
		_add_light(self, p + Vector3(0, 0.5, 0), Color(1.0, 0.62, 0.32), 0.42, 3.2)

	# Floor candelabras along both sides.
	for x in [-8.0, 8.0]:
		for z in [-5.0, -0.5, 4.0]:
			_mesh_cylinder(self, "CandleStand", Vector3(x, 0.9, z), 0.10, 0.16, 1.8, Color(0.55, 0.38, 0.18), 10)
			_mesh_cylinder(self, "CandleWax", Vector3(x, 1.95, z), 0.055, 0.065, 0.38, Color(0.88, 0.79, 0.62), 8)
			_add_light(self, Vector3(x, 2.25, z), Color(1.0, 0.42, 0.16), 0.62, 4.2)

func _build_character() -> void:
	alcina = Node3D.new()
	alcina.name = "Alcina_Procedural_StandIn"
	alcina.position = Vector3(0, 0.0, -4.7)
	add_child(alcina)
	var skin := Color(0.88, 0.72, 0.64)
	var dress := Color(0.91, 0.88, 0.82)
	var black := Color(0.055, 0.045, 0.055)
	var hair := Color(0.16, 0.105, 0.09)
	var gold := Color(0.66, 0.48, 0.24)

	# Flared formal gown, bodice and layered skirt.
	_mesh_cylinder(alcina, "GownSkirt", Vector3(0, 0.95, 0), 0.58, 0.95, 1.9, dress, 24)
	_mesh_cylinder(alcina, "GownHem", Vector3(0, 0.10, 0), 0.94, 0.96, 0.16, Color(0.72, 0.68, 0.64), 24)
	_mesh_sphere(alcina, "Bodice", Vector3(0, 2.0, 0), Vector3(0.68, 0.78, 0.43), dress)
	_mesh_sphere(alcina, "Collar", Vector3(0, 2.42, 0), Vector3(0.62, 0.22, 0.40), Color(0.97, 0.94, 0.89))
	_mesh_cylinder(alcina, "Neck", Vector3(0, 2.55, 0), 0.13, 0.15, 0.38, skin, 12)
	_mesh_sphere(alcina, "Head", Vector3(0, 2.92, 0), Vector3(0.38, 0.52, 0.34), skin)
	_mesh_sphere(alcina, "HairBack", Vector3(0, 2.78, -0.17), Vector3(0.43, 0.66, 0.30), hair)
	_mesh_sphere(alcina, "HairFront", Vector3(0, 3.15, 0.18), Vector3(0.39, 0.20, 0.20), hair)
	# Long hair locks and arms.
	for side in [-1.0, 1.0]:
		_mesh_sphere(alcina, "HairLock", Vector3(side * 0.32, 2.65, 0.02), Vector3(0.14, 0.72, 0.18), hair)
		_mesh_sphere(alcina, "UpperArm", Vector3(side * 0.49, 1.92, 0), Vector3(0.20, 0.62, 0.22), dress)
		_mesh_sphere(alcina, "Forearm", Vector3(side * 0.56, 1.45, 0.08), Vector3(0.15, 0.52, 0.16), skin)
		_mesh_sphere(alcina, "Glove", Vector3(side * 0.57, 1.20, 0.08), Vector3(0.16, 0.22, 0.17), black)
	# Face details: eyes, brows and lips, oriented toward the visitor/camera.
	for side in [-1.0, 1.0]:
		_mesh_sphere(alcina, "Eye", Vector3(side * 0.14, 2.99, 0.292), Vector3(0.055, 0.035, 0.025), Color(0.16, 0.10, 0.10), 0.3)
		_mesh_sphere(alcina, "Brow", Vector3(side * 0.14, 3.08, 0.29), Vector3(0.09, 0.025, 0.025), hair)
	_mesh_sphere(alcina, "Lips", Vector3(0, 2.79, 0.325), Vector3(0.09, 0.035, 0.025), Color(0.48, 0.16, 0.19))
	# Wide-brimmed black hat with gold trim.
	_mesh_cylinder(alcina, "HatBrim", Vector3(0, 3.34, 0), 0.78, 0.78, 0.10, black, 32)
	_mesh_cylinder(alcina, "HatCrown", Vector3(0, 3.57, 0), 0.34, 0.42, 0.42, black, 20)
	_mesh_cylinder(alcina, "HatBand", Vector3(0, 3.48, 0), 0.425, 0.425, 0.07, gold, 24)
	# Small brooch and necklace.
	_mesh_sphere(alcina, "Brooch", Vector3(0, 2.18, 0.22), Vector3(0.09, 0.13, 0.04), gold, 0.35)

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.position = Vector3(0, 0.05, 2.8)
	add_child(player)
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.65
	collision.shape = capsule
	collision.position.y = 0.82
	player.add_child(collision)
	camera = Camera3D.new()
	camera.name = "MainCamera"
	camera.position = Vector3(0, 2.25, 7.0)
	camera.rotation_degrees = Vector3(-8.0, 0, 0)
	camera.current = true
	camera.fov = 58.0
	player.add_child(camera)

func _style_panel(panel: PanelContainer, color: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color(0.62, 0.43, 0.25, 0.9)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", style)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)

	var top := PanelContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 54
	_style_panel(top, Color(0.035, 0.018, 0.028, 0.92))
	layer.add_child(top)
	var top_row := HBoxContainer.new()
	top.add_child(top_row)
	var title := Label.new()
	title.text = "ALCINA DATING  ·  CRIMSON MANOR"
	title.add_theme_color_override("font_color", Color(0.91, 0.78, 0.62))
	title.add_theme_font_size_override("font_size", 18)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(title)
	stats_label = Label.new()
	stats_label.add_theme_color_override("font_color", Color(0.94, 0.83, 0.75))
	top_row.add_child(stats_label)

	dialogue_panel = PanelContainer.new()
	dialogue_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	dialogue_panel.anchor_top = 1.0
	dialogue_panel.anchor_bottom = 1.0
	dialogue_panel.offset_top = -270
	dialogue_panel.offset_bottom = -8
	_style_panel(dialogue_panel, Color(0.035, 0.018, 0.028, 0.94))
	layer.add_child(dialogue_panel)
	var content := VBoxContainer.new()
	dialogue_panel.add_child(content)
	chapter_label = Label.new()
	chapter_label.add_theme_color_override("font_color", Color(0.88, 0.67, 0.43))
	chapter_label.add_theme_font_size_override("font_size", 16)
	content.add_child(chapter_label)
	dialogue_text = RichTextLabel.new()
	dialogue_text.bbcode_enabled = true
	dialogue_text.fit_content = false
	dialogue_text.scroll_active = true
	dialogue_text.custom_minimum_size = Vector2(0, 105)
	dialogue_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dialogue_text.add_theme_color_override("default_color", Color(0.94, 0.89, 0.84))
	content.add_child(dialogue_text)
	choices_box = VBoxContainer.new()
	content.add_child(choices_box)

	var bottom_row := HBoxContainer.new()
	bottom_row.alignment = BoxContainer.ALIGNMENT_END
	content.add_child(bottom_row)
	save_label = Label.new()
	save_label.text = "WASD / стрелки · Сохранение автоматически"
	save_label.add_theme_color_override("font_color", Color(0.66, 0.58, 0.55))
	save_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom_row.add_child(save_label)
	for item in [["◀", Vector2(-1, 0)], ["▲", Vector2(0, -1)], ["▼", Vector2(0, 1)], ["▶", Vector2(1, 0)]]:
		var b := Button.new()
		b.text = item[0]
		b.custom_minimum_size = Vector2(48, 40)
		var dir: Vector2 = item[1]
		b.button_down.connect(func(): mobile_move = dir)
		b.button_up.connect(func(): mobile_move = Vector2.ZERO)
		bottom_row.add_child(b)
	_refresh_stats()

func _show_chapter(index: int) -> void:
	chapter = clampi(index, 0, CHAPTERS.size() - 1)
	chapter_label.text = CHAPTERS[chapter].title
	dialogue_text.text = CHAPTERS[chapter].intro
	_clear_choices()
	for i in range(CHAPTERS[chapter].choices.size()):
		var option: Array = CHAPTERS[chapter].choices[i]
		var button := Button.new()
		button.text = str(option[0])
		button.custom_minimum_size.y = 40
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_choose.bind(i))
		choices_box.add_child(button)
	_save_progress()

func _clear_choices() -> void:
	for child in choices_box.get_children():
		child.queue_free()

func _choose(index: int) -> void:
	var option: Array = CHAPTERS[chapter].choices[index]
	affection = clampi(affection + int(option[1]), 0, 100)
	trust = clampi(trust + int(option[2]), 0, 100)
	dialogue_text.text += "\n\n[color=#d9b7a3]Вы:[/color] " + str(option[0]) + "\n\n[color=#e7c89f]Альцина:[/color] " + str(option[3])
	_refresh_stats()
	_clear_choices()
	var next := Button.new()
	next.text = "Продолжить"
	next.custom_minimum_size.y = 42
	next.pressed.connect(_next_chapter)
	choices_box.add_child(next)
	_save_progress()

func _next_chapter() -> void:
	if chapter < CHAPTERS.size() - 1:
		_show_chapter(chapter + 1)
	else:
		_finish_story()

func _finish_story() -> void:
	chapter_label.text = "Финал · Конец первой главы"
	if affection >= 20 and trust >= 18:
		dialogue_text.text = "Альцина: Вы сумели заслужить моё доверие. Возможно, эта история только начинается…\n\n[color=#d9b77d]Финал: Доверие хозяйки[/color]"
	elif affection >= 16:
		dialogue_text.text = "Альцина: Мне было приятно провести с вами этот вечер. Не заставляйте меня долго ждать следующей встречи.\n\n[color=#d9b77d]Финал: Тёплая симпатия[/color]"
	else:
		dialogue_text.text = "Альцина: Наш вечер подошёл к концу. Быть может, судьба ещё сведёт нас.\n\n[color=#d9b77d]Финал: Загадочное прощание[/color]"
	_clear_choices()
	var restart := Button.new()
	restart.text = "Начать заново"
	restart.pressed.connect(_restart_story)
	choices_box.add_child(restart)
	_save_progress()

func _refresh_stats() -> void:
	if stats_label != null:
		stats_label.text = "♥ Симпатия: %d    ◆ Доверие: %d" % [affection, trust]

func _save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("story", "affection", affection)
	cfg.set_value("story", "trust", trust)
	cfg.set_value("story", "chapter", chapter)
	cfg.save(SAVE_PATH)

func _load_progress() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		affection = int(cfg.get_value("story", "affection", affection))
		trust = int(cfg.get_value("story", "trust", trust))
		chapter = clampi(int(cfg.get_value("story", "chapter", chapter)), 0, CHAPTERS.size() - 1)

func _restart_story() -> void:
	affection = 12
	trust = 8
	chapter = 0
	_save_progress()
	_refresh_stats()
	_show_chapter(0)

func _physics_process(delta: float) -> void:
	if player == null:
		return
	var keyboard := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := Vector3(keyboard.x + mobile_move.x, 0.0, keyboard.y + mobile_move.y)
	if direction.length() > 1.0:
		direction = direction.normalized()
	player.velocity.x = direction.x * MOVE_SPEED
	player.velocity.z = direction.z * MOVE_SPEED
	player.velocity.y -= 18.0 * delta
	player.move_and_slide()
	player.position.x = clampf(player.position.x, -7.8, 7.8)
	player.position.z = clampf(player.position.z, -8.0, 7.8)
