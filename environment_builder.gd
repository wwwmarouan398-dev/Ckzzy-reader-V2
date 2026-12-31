extends Node3D
class_name EnvironmentBuilder

const GRASS_WIND_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec3 base_color : source_color = vec3(0.14, 0.24, 0.08);
uniform vec3 tip_color : source_color = vec3(0.36, 0.46, 0.16);
uniform float wind_strength = 0.08;
uniform float wind_speed = 1.15;

varying float v_height;

void vertex() {
	v_height = clamp(UV.y, 0.0, 1.0);
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wave = sin(TIME * wind_speed + world_pos.x * 0.55 + world_pos.z * 0.42);
	float sway = wave * wind_strength * (v_height * v_height);
	VERTEX.x += sway;
	VERTEX.z += sway * 0.45;
}

void fragment() {
	ALBEDO = mix(base_color, tip_color, v_height);
	ROUGHNESS = 0.72;
	BACKLIGHT = tip_color * 0.55;
}
"""

const LEAF_WIND_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec3 leaf_color : source_color = vec3(0.20, 0.34, 0.12);
uniform vec3 sss_color : source_color = vec3(0.55, 0.65, 0.20);
uniform float wind_strength = 0.045;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float flutter = sin(TIME * 1.4 + w.x * 0.9 + w.y * 0.7) * wind_strength;
	VERTEX.x += flutter;
	VERTEX.y += flutter * 0.4;
}

void fragment() {
	ALBEDO = leaf_color;
	ROUGHNESS = 0.68;
	BACKLIGHT = sss_color * 0.65;
}
"""

var sun: DirectionalLight3D
var _cloud_time: float = 0.0
var _base_sun_energy: float = 2.4

func build_world(wood_pbr: Dictionary, ground_pbr: Dictionary) -> void:
	_build_terrain(ground_pbr)
	_build_lighting()
	_build_picnic_table(wood_pbr)
	_build_grass_multimesh()
	_build_trees()
	_build_pollen_and_leaves()

func _process(delta: float) -> void:
	# Slow cloud shadow dappling modulating sunlight gently
	if sun:
		_cloud_time += delta * 0.12
		var dapple := 0.86 + 0.14 * sin(_cloud_time) * cos(_cloud_time * 0.63)
		sun.light_energy = _base_sun_energy * dapple

func _build_terrain(ground_pbr: Dictionary) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(46, 46)
	plane.subdivide_width = 24
	plane.subdivide_depth = 24
	var mesh_inst := MeshInstance3D.new()
	mesh_inst.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ground_pbr["albedo"]
	mat.normal_enabled = true
	mat.normal_texture = ground_pbr["normal"]
	mat.uv1_scale = Vector3(12, 12, 12)
	mat.roughness = 0.94
	mesh_inst.material_override = mat
	mesh_inst.receive_shadows = true
	add_child(mesh_inst)

func _build_lighting() -> void:
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-28, 138, 0)
	sun.light_color = Color(1.0, 0.91, 0.74)
	sun.light_energy = _base_sun_energy
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.shadow_bias = 0.02
	sun.shadow_normal_bias = 1.2
	sun.shadow_blur = 1.8
	add_child(sun)

	# Subtle warm GI bounce fill from sunlit grass & cream paper
	var bounce := OmniLight3D.new()
	bounce.position = Vector3(0.0, 0.95, 0.6)
	bounce.light_color = Color(0.95, 0.88, 0.72)
	bounce.light_energy = 0.42
	bounce.omni_range = 6.0
	add_child(bounce)

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var p_sky := ProceduralSkyMaterial.new()
	p_sky.sky_top_color = Color(0.46, 0.64, 0.82)
	p_sky.sky_horizon_color = Color(0.95, 0.88, 0.74)
	p_sky.ground_horizon_color = Color(0.42, 0.45, 0.32)
	sky.sky_material = p_sky
	env.sky = sky
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.02
	env.fog_enabled = true
	env.fog_light_color = Color(0.93, 0.88, 0.76)
	env.fog_density = 0.012
	env.fog_sun_scatter = 0.45
	env.volumetric_fog_enabled = false # Kept off on Mobile Vulkan to guarantee 0 lag; simulated via fog_sun_scatter
	env.glow_enabled = true
	env.glow_intensity = 0.25
	env.glow_bloom = 0.12
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.65

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

func _build_picnic_table(wood_pbr: Dictionary) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = wood_pbr["albedo"]
	mat.normal_enabled = true
	mat.normal_texture = wood_pbr["normal"]
	mat.normal_scale = 1.35
	mat.roughness_texture = wood_pbr["rough"]
	mat.roughness = 0.88

	# Table top at y = 0.75
	for i in range(5):
		var plank := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.65, 0.048, 0.175)
		plank.mesh = bm
		plank.material_override = mat
		plank.position = Vector3(0.0, 0.726, (i - 2) * 0.185)
		plank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(plank)

	# Legs embedded 0.05m into terrain (no floating)
	for sx in [-0.62, 0.62]:
		for sz in [-0.34, 0.34]:
			var leg := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.085, 0.78, 0.085)
			leg.mesh = bm
			leg.material_override = mat
			leg.position = Vector3(sx, 0.34, sz)
			add_child(leg)

	# Benches embedded 0.05m
	for side in [-0.76, 0.76]:
		var bench := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.65, 0.045, 0.28)
		bench.mesh = bm
		bench.material_override = mat
		bench.position = Vector3(0.0, 0.44, side)
		add_child(bench)
		for sx in [-0.58, 0.58]:
			var bleg := MeshInstance3D.new()
			var bbm := BoxMesh.new()
			bbm.size = Vector3(0.07, 0.49, 0.07)
			bleg.mesh = bbm
			bleg.material_override = mat
			bleg.position = Vector3(sx, 0.195, side)
			add_child(bleg)

func _build_grass_multimesh() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = 950

	var blade := QuadMesh.new()
	blade.size = Vector2(0.09, 0.28)
	blade.center_offset = Vector3(0, 0.14, 0)
	mm.mesh = blade

	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in range(mm.instance_count):
		var x := rng.randf_range(-10.5, 10.5)
		var z := rng.randf_range(-10.5, 10.5)
		# Avoid dense overlap directly in the center under the table top, cluster around legs
		var dist := Vector2(x, z).length()
		if dist < 0.35:
			x += 0.9
		var s := rng.randf_range(0.65, 1.45)
		var t := Transform3D()
		t = t.rotated(Vector3.UP, rng.randf_range(0, TAU))
		t = t.scaled(Vector3(s, s, s))
		t.origin = Vector3(x, -0.02, z)
		mm.set_instance_transform(i, t)

	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = GRASS_WIND_SHADER
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)

func _build_trees() -> void:
	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.22, 0.17, 0.13)
	trunk_mat.roughness = 0.95

	var leaf_mat := ShaderMaterial.new()
	leaf_mat.shader = Shader.new()
	leaf_mat.shader.code = LEAF_WIND_SHADER

	var positions := [
		Vector3(-5.2, 0, -4.8), Vector3(5.8, 0, -5.6),
		Vector3(-7.4, 0, 2.2), Vector3(8.2, 0, -1.5),
		Vector3(0.8, 0, -9.2), Vector3(-2.6, 0, -8.5)
	]
	for p in positions:
		var trunk := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.22
		cm.bottom_radius = 0.36
		cm.height = 4.6
		trunk.mesh = cm
		trunk.material_override = trunk_mat
		trunk.position = p + Vector3(0, 2.2, 0)
		add_child(trunk)

		var crown := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 2.1
		sm.height = 3.2
		sm.radial_segments = 14
		sm.rings = 10
		crown.mesh = sm
		crown.material_override = leaf_mat
		crown.position = p + Vector3(0, 5.2, 0)
		add_child(crown)

func _build_pollen_and_leaves() -> void:
	# Max 24 floating sunlit pollen motes
	var pollen := CPUParticles3D.new()
	pollen.amount = 24
	pollen.lifetime = 6.0
	pollen.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	pollen.emission_box_extents = Vector3(4.5, 2.2, 4.5)
	pollen.position = Vector3(0, 2.2, 0)
	pollen.gravity = Vector3(0.08, -0.02, 0.04)
	pollen.initial_velocity_min = 0.05
	pollen.initial_velocity_max = 0.15
	var pm := SphereMesh.new()
	pm.radius = 0.012
	pm.height = 0.024
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(1.0, 0.94, 0.72, 0.7)
	pmat.emission_enabled = true
	pmat.emission = Color(1.0, 0.88, 0.55)
	pmat.emission_energy_multiplier = 1.6
	pm.material = pmat
	pollen.mesh = pm
	add_child(pollen)

	# Max 10 drifting fallen leaves
	var leaves := CPUParticles3D.new()
	leaves.amount = 10
	leaves.lifetime = 8.0
	leaves.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	leaves.emission_box_extents = Vector3(5.0, 0.5, 5.0)
	leaves.position = Vector3(0, 4.0, 0)
	leaves.gravity = Vector3(0.18, -0.22, 0.10)
	var lm := QuadMesh.new()
	lm.size = Vector2(0.09, 0.05)
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color(0.68, 0.44, 0.18)
	lmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	lm.material = lmat
	leaves.mesh = lm
	add_child(leaves)
