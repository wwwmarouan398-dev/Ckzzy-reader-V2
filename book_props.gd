extends Node3D
class_name BookProps

func build_props(cork_tex: ImageTexture, leather_pbr: Dictionary) -> void:
	var table_y := 0.75

	# Woven cork coaster
	var coaster := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.068
	cm.bottom_radius = 0.068
	cm.height = 0.008
	coaster.mesh = cm
	var cmat := StandardMaterial3D.new()
	cmat.albedo_texture = cork_tex
	cmat.roughness = 0.92
	coaster.material_override = cmat
	coaster.position = Vector3(0.46, table_y + 0.004, -0.14)
	add_child(coaster)

	# Ivory porcelain cup
	var cup := MeshInstance3D.new()
	var cup_m := CylinderMesh.new()
	cup_m.top_radius = 0.048
	cup_m.bottom_radius = 0.036
	cup_m.height = 0.092
	cup.mesh = cup_m
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.95, 0.92, 0.86)
	pmat.roughness = 0.14
	pmat.clearcoat_enabled = true
	pmat.clearcoat = 0.85
	cup.material_override = pmat
	cup.position = Vector3(0.46, table_y + 0.054, -0.14)
	add_child(cup)

	# Rising coffee steam (lightweight CPUParticles3D)
	var steam := CPUParticles3D.new()
	steam.amount = 14
	steam.lifetime = 2.8
	steam.position = Vector3(0.46, table_y + 0.105, -0.14)
	steam.gravity = Vector3(0.03, 0.18, -0.02)
	steam.initial_velocity_min = 0.04
	steam.initial_velocity_max = 0.09
	var sm := QuadMesh.new()
	sm.size = Vector2(0.08, 0.08)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(1, 1, 1, 0.22)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.material = smat
	steam.mesh = sm
	add_child(steam)

	# Vintage closed leather journal
	var journal := MeshInstance3D.new()
	var jm := BoxMesh.new()
	jm.size = Vector3(0.16, 0.026, 0.22)
	journal.mesh = jm
	var jmat := StandardMaterial3D.new()
	jmat.albedo_texture = leather_pbr["albedo"]
	jmat.normal_enabled = true
	jmat.normal_texture = leather_pbr["normal"]
	journal.material_override = jmat
	journal.position = Vector3(-0.48, table_y + 0.013, -0.08)
	journal.rotation_degrees = Vector3(0, -14, 0)
	add_child(journal)

	# Reading pen
	var pen := MeshInstance3D.new()
	var penm := CylinderMesh.new()
	penm.top_radius = 0.005
	penm.bottom_radius = 0.005
	penm.height = 0.145
	pen.mesh = penm
	var pen_mat := StandardMaterial3D.new()
	pen_mat.albedo_color = Color(0.12, 0.15, 0.24)
	pen_mat.metallic = 0.65
	pen_mat.roughness = 0.28
	pen.material_override = pen_mat
	pen.position = Vector3(0.39, table_y + 0.005, 0.14)
	pen.rotation_degrees = Vector3(90, 28, 0)
	add_child(pen)
