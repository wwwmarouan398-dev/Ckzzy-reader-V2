extends Node3D

var env_builder: EnvironmentBuilder
var props: BookProps
var book: BookSystem
var audio: AudioSynth

var cam_pivot: Node3D
var camera: Camera3D
var yaw: float = 0.0
var pitch: float = -38.0
var zoom: float = 1.15
var target_yaw: float = 0.0
var target_pitch: float = -38.0
var target_zoom: float = 1.15

var status_label: Label
var _dragging: bool = false
var _last_pos: Vector2

func _ready() -> void:
	PostFX.configure_sharp_viewport(get_viewport())

	var wood_pbr := ProceduralTextures.create_wood_pbr(1024)
	var leather_pbr := ProceduralTextures.create_leather_pbr(512)
	var ground_pbr := ProceduralTextures.create_ground_pbr(512)
	var paper_tex := ProceduralTextures.create_paper_fiber(512)
	var cork_tex := ProceduralTextures.create_cork_tex(256)

	env_builder = EnvironmentBuilder.new()
	add_child(env_builder)
	env_builder.build_world(wood_pbr, ground_pbr)

	props = BookProps.new()
	add_child(props)
	props.build_props(cork_tex, leather_pbr)

	book = BookSystem.new()
	add_child(book)
	book.build_book(leather_pbr, paper_tex)
	book.page_changed.connect(_on_page_changed)
	book.set_pages(EpubParser.load_sample_book())

	audio = AudioSynth.new()
	add_child(audio)
	audio.setup()

	cam_pivot = Node3D.new()
	cam_pivot.position = Vector3(0, 0.78, 0)
	add_child(cam_pivot)

	camera = Camera3D.new()
	camera.fov = 48.0
	camera.position = Vector3(0, 0, zoom)
	cam_pivot.add_child(camera)

	_build_ui()

func _process(delta: float) -> void:
	yaw = lerpf(yaw, target_yaw, clampf(delta * 8.0, 0.0, 1.0))
	pitch = lerpf(pitch, target_pitch, clampf(delta * 8.0, 0.0, 1.0))
	zoom = lerpf(zoom, target_zoom, clampf(delta * 8.0, 0.0, 1.0))
	cam_pivot.rotation_degrees = Vector3(pitch, yaw, 0)
	camera.position = Vector3(0, 0, zoom)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				var w := get_viewport().get_visible_rect().size.x
				# Instant Page-Edge Click (outer 15%)
				if event.position.x < w * 0.15:
					book.flip_prev()
					audio.play_flip()
					return
				elif event.position.x > w * 0.85:
					book.flip_next()
					audio.play_flip()
					return
				_dragging = true
				_last_pos = event.position
			else:
				_dragging = false
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			target_zoom = clampf(target_zoom - 0.12, 0.55, 3.6)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			target_zoom = clampf(target_zoom + 0.12, 0.55, 3.6)
	elif event is InputEventMouseMotion and _dragging:
		var d := event.position - _last_pos
		_last_pos = event.position
		target_yaw -= d.x * 0.25
		target_pitch = clampf(target_pitch - d.y * 0.22, -82.0, -8.0)

func _build_ui() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)

	var pill := PanelContainer.new()
	pill.position = Vector2(18, 16)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.09, 0.07, 0.72)
	sb.corner_radius_top_left = 18
	sb.corner_radius_top_right = 18
	sb.corner_radius_bottom_left = 18
	sb.corner_radius_bottom_right = 18
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	pill.add_theme_stylebox_override("panel", sb)
	cl.add_child(pill)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	pill.add_child(row)

	for lbl in ["Open Book", "Chapters", "A-", "A+", "View", "Graphics", "Close"]:
		var b := Button.new()
		b.text = lbl
		b.flat = true
		match lbl:
			"A-": b.pressed.connect(func(): book.set_font_size(book.font_size - 2))
			"A+": b.pressed.connect(func(): book.set_font_size(book.font_size + 2))
			"View": b.pressed.connect(func():
				target_yaw = 0.0
				target_pitch = -48.0 if absf(target_pitch + 38.0) < 5.0 else -38.0
				target_zoom = 0.85 if target_pitch < -42.0 else 1.15)
			"Close": b.pressed.connect(func(): get_tree().quit())
		row.add_child(b)

	status_label = Label.new()
	status_label.position = Vector2(22, 680)
	status_label.add_theme_color_override("font_color", Color(0.95, 0.92, 0.85, 0.9))
	cl.add_child(status_label)

func _on_page_changed(curr: int, total: int) -> void:
	if status_label:
		status_label.text = "CozyEpubReader3D v2  •  p.%d / %d" % [curr, total]
