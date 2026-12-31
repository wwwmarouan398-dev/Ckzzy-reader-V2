extends RefCounted
class_name ProceduralTextures

static func _make_noise(seed_val: int, freq: float, octaves: int = 4) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed_val
	n.frequency = freq
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.fractal_octaves = octaves
	return n

static func _to_mip_tex(img: Image) -> ImageTexture:
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func create_wood_pbr(size: int = 1024) -> Dictionary:
	var n_grain := _make_noise(101, 0.015, 5)
	var n_fine := _make_noise(202, 0.08, 3)
	var n_moss := _make_noise(303, 0.01, 3)
	var albedo := Image.create(size, size, false, Image.FORMAT_RGB8)
	var normal := Image.create(size, size, false, Image.FORMAT_RGB8)
	var rough := Image.create(size, size, false, Image.FORMAT_L8)

	for y in range(size):
		var plank_idx := int(float(y) / (size / 5.0))
		var plank_edge := absf(fmod(float(y), size / 5.0) / (size / 5.0) - 0.5) * 2.0
		var gap := smoothstep(0.95, 1.0, plank_edge)
		for x in range(size):
			var gx := n_grain.get_noise_2d(x * 0.18 + plank_idx * 37.0, y * 1.8)
			var fx := n_fine.get_noise_2d(x * 0.5, y * 3.0)
			var ring := sin((y * 0.25 + gx * 14.0 + plank_idx * 5.0)) * 0.5 + 0.5
			var v := clampf(ring * 0.55 + fx * 0.25 + 0.2, 0.0, 1.0)
			# Weathered rustic timber palette
			var r := lerpf(0.22, 0.42, v)
			var g := lerpf(0.17, 0.34, v)
			var b := lerpf(0.13, 0.25, v)
			# Subtle lichen/moss near edges
			var m := clampf((n_moss.get_noise_2d(x, y) - 0.32) * 3.0, 0.0, 1.0) * smoothstep(0.6, 1.0, plank_edge)
			r = lerpf(r, 0.20, m * 0.55)
			g = lerpf(g, 0.28, m * 0.55)
			b = lerpf(b, 0.14, m * 0.55)
			# Darken plank gaps
			var occ := 1.0 - gap * 0.78
			albedo.set_pixel(x, y, Color(r * occ, g * occ, b * occ))
			var h_val := v * 0.65 + (1.0 - gap) * 0.35
			rough.set_pixel(x, y, Color(clampf(0.86 - v * 0.22 + m * 0.12, 0.42, 0.96), 0, 0))
			var nx := (n_fine.get_noise_2d(x + 1, y) - n_fine.get_noise_2d(x - 1, y)) * 1.4
			var ny := (n_grain.get_noise_2d(x, y + 1) - n_grain.get_noise_2d(x, y - 1)) * 1.8 - (gap * 0.4)
			var nv := Vector3(nx, ny, 1.0).normalized()
			normal.set_pixel(x, y, Color(nv.x * 0.5 + 0.5, nv.y * 0.5 + 0.5, nv.z * 0.5 + 0.5))

	return {
		"albedo": _to_mip_tex(albedo),
		"normal": _to_mip_tex(normal),
		"rough": _to_mip_tex(rough),
	}

static func create_leather_pbr(size: int = 512) -> Dictionary:
	var n := _make_noise(404, 0.14, 4)
	var albedo := Image.create(size, size, false, Image.FORMAT_RGB8)
	var normal := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in range(size):
		for x in range(size):
			var v := n.get_noise_2d(x, y) * 0.5 + 0.5
			var r := lerpf(0.18, 0.28, v)
			var g := lerpf(0.10, 0.16, v)
			var b := lerpf(0.07, 0.11, v)
			albedo.set_pixel(x, y, Color(r, g, b))
			var dx := (n.get_noise_2d(x + 1, y) - n.get_noise_2d(x - 1, y)) * 2.2
			var dy := (n.get_noise_2d(x, y + 1) - n.get_noise_2d(x, y - 1)) * 2.2
			var nv := Vector3(dx, dy, 1.0).normalized()
			normal.set_pixel(x, y, Color(nv.x * 0.5 + 0.5, nv.y * 0.5 + 0.5, nv.z * 0.5 + 0.5))
	return {"albedo": _to_mip_tex(albedo), "normal": _to_mip_tex(normal)}

static func create_paper_fiber(size: int = 512) -> ImageTexture:
	var n := _make_noise(505, 0.22, 3)
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in range(size):
		for x in range(size):
			var v := n.get_noise_2d(x, y) * 0.04
			img.set_pixel(x, y, Color(0.94 + v, 0.90 + v, 0.81 + v))
	return _to_mip_tex(img)

static func create_ground_pbr(size: int = 512) -> Dictionary:
	var n_soil := _make_noise(606, 0.025, 4)
	var n_moss := _make_noise(707, 0.09, 3)
	var albedo := Image.create(size, size, false, Image.FORMAT_RGB8)
	var normal := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in range(size):
		for x in range(size):
			var s := n_soil.get_noise_2d(x, y) * 0.5 + 0.5
			var m := n_moss.get_noise_2d(x, y) * 0.5 + 0.5
			var r := lerpf(0.16, 0.26, s) * lerpf(0.75, 1.05, m)
			var g := lerpf(0.24, 0.34, m)
			var b := lerpf(0.10, 0.14, s)
			albedo.set_pixel(x, y, Color(r, g, b))
			var dx := (n_moss.get_noise_2d(x + 1, y) - n_moss.get_noise_2d(x - 1, y)) * 1.6
			var dy := (n_moss.get_noise_2d(x, y + 1) - n_moss.get_noise_2d(x, y - 1)) * 1.6
			var nv := Vector3(dx, dy, 1.0).normalized()
			normal.set_pixel(x, y, Color(nv.x * 0.5 + 0.5, nv.y * 0.5 + 0.5, nv.z * 0.5 + 0.5))
	return {"albedo": _to_mip_tex(albedo), "normal": _to_mip_tex(normal)}

static func create_cork_tex(size: int = 256) -> ImageTexture:
	var n := _make_noise(808, 0.28, 3)
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in range(size):
		for x in range(size):
			var v := n.get_noise_2d(x, y) * 0.5 + 0.5
			img.set_pixel(x, y, Color(lerpf(0.45, 0.62, v), lerpf(0.32, 0.46, v), lerpf(0.19, 0.29, v)))
	return _to_mip_tex(img)
