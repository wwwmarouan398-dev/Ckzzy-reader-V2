extends Node3D
class_name BookSystem

signal page_changed(current_idx: int, total_pages: int)

var pages: Array[String] = []
var current_spread: int = 0
var font_size: int = 26

var left_vp: SubViewport
var right_vp: SubViewport
var left_label: RichTextLabel
var right_label: RichTextLabel

var flip_pivot: Node3D
var is_flipping: bool = false

func build_book(leather_pbr: Dictionary, paper_tex: ImageTexture) -> void:
	var table_y := 0.75

	# Leather cover base
	var cover := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.58, 0.016, 0.40)
	cover.mesh = cm
	var lmat := StandardMaterial3D.new()
	lmat.albedo_texture = leather_pbr["albedo"]
	lmat.normal_enabled = true
	lmat.normal_texture = leather_pbr["normal"]
	cover.material_override = lmat
	cover.position = Vector3(0, table_y + 0.008, 0)
	add_child(cover)

	# Ribbon bookmark
	var ribbon := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(0.018, 0.004, 0.45)
	ribbon.mesh = rm
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.56, 0.10, 0.10)
	ribbon.material_override = rmat
	ribbon.position = Vector3(0, table_y + 0.036, 0.04)
	add_child(ribbon)

	# SubViewports for crisp unblurred text (800x1110)
	left_vp = _create_page_viewport()
	left_label = left_vp.get_child(0).get_child(0) as RichTextLabel
	right_vp = _create_page_viewport()
	right_label = right_vp.get_child(0).get_child(0) as RichTextLabel

	var lp_mesh := _create_page_mesh(left_vp.get_texture(), paper_tex)
	lp_mesh.position = Vector3(-0.14, table_y + 0.032, 0)
	add_child(lp_mesh)

	var rp_mesh := _create_page_mesh(right_vp.get_texture(), paper_tex)
	rp_mesh.position = Vector3(0.14, table_y + 0.032, 0)
	add_child(rp_mesh)

	flip_pivot = Node3D.new()
	flip_pivot.position = Vector3(0, table_y + 0.034, 0)
	add_child(flip_pivot)

func _create_page_viewport() -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(800, 1110)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)

	var bg := ColorRect.new()
	bg.color = Color(0.95, 0.91, 0.82)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	vp.add_child(bg)

	var rtl := RichTextLabel.new()
	rtl.bbcode_enabled = true
	rtl.fit_content = false
	rtl.set_anchors_preset(Control.PRESET_FULL_RECT)
	rtl.offset_left = 64
	rtl.offset_top = 72
	rtl.offset_right = -64
	rtl.offset_bottom = -72
	rtl.add_theme_color_override("default_color", Color(0.14, 0.11, 0.09))
	rtl.add_theme_font_size_override("normal_font_size", font_size)
	bg.add_child(rtl)
	return vp

func _create_page_mesh(vp_tex: ViewportTexture, _paper: ImageTexture) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var qm := PlaneMesh.new()
	qm.size = Vector2(0.265, 0.37)
	mi.mesh = qm
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = vp_tex
	mat.roughness = 0.88
	mi.material_override = mat
	return mi

func set_pages(new_pages: Array[String]) -> void:
	pages = new_pages
	current_spread = 0
	_update_view()

func set_font_size(sz: int) -> void:
	font_size = clampi(sz, 18, 42)
	left_label.add_theme_font_size_override("normal_font_size", font_size)
	right_label.add_theme_font_size_override("normal_font_size", font_size)

func flip_next() -> void:
	if is_flipping or (current_spread + 1) * 2 >= pages.size():
		return
	current_spread += 1
	_update_view()

func flip_prev() -> void:
	if is_flipping or current_spread <= 0:
		return
	current_spread -= 1
	_update_view()

func _update_view() -> void:
	var li := current_spread * 2
	var ri := li + 1
	left_label.text = pages[li] if li < pages.size() else ""
	right_label.text = pages[ri] if ri < pages.size() else ""
	page_changed.emit(li + 1, max(1, pages.size()))
