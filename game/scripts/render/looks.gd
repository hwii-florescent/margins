extends RefCounted
## Materials for the crayon look, all colors from the palette (Palette autoload).
## toon(key): matte toon shading + crayon grain + ink outline. outline_only(): Wren's dotted cue.

const DOTTED_SHADER := preload("res://shaders/dotted_outline.gdshader")
const OUTLINE_GROW := 0.035

static var _cache := {}


static func toon(key: String, outlined := true) -> StandardMaterial3D:
	var cache_key := "toon:%s:%s" % [key, outlined]
	if _cache.has(cache_key):
		return _cache[cache_key]
	var m := StandardMaterial3D.new()
	m.albedo_color = Palette.color(key)
	m.albedo_texture = _crayon_grain()
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.7, 0.7, 0.7)
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.roughness = 1.0
	if outlined:
		m.next_pass = ink_outline()
	_cache[cache_key] = m
	return m


## Unshaded flat color (lava glow, cue markers, notes).
static func flat(key: String, alpha := 1.0) -> StandardMaterial3D:
	var cache_key := "flat:%s:%s" % [key, alpha]
	if _cache.has(cache_key):
		return _cache[cache_key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var c := Palette.color(key)
	c.a = alpha
	m.albedo_color = c
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cache[cache_key] = m
	return m


static func ink_outline() -> StandardMaterial3D:
	if _cache.has("ink"):
		return _cache["ink"]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Palette.color("graphite")
	m.cull_mode = BaseMaterial3D.CULL_FRONT
	m.grow = true
	m.grow_amount = OUTLINE_GROW
	_cache["ink"] = m
	return m


## Wren's cue: faint orange fill + dashed orange outline.
static func outline_only() -> StandardMaterial3D:
	if _cache.has("dotted"):
		return _cache["dotted"]
	var fill := flat("wren", 0.16)
	var dashes := ShaderMaterial.new()
	dashes.shader = DOTTED_SHADER
	dashes.set_shader_parameter("line_color", Palette.color("wrenDeep"))
	var m := fill.duplicate()
	m.next_pass = dashes
	_cache["dotted"] = m
	return m


static func _crayon_grain() -> Texture2D:
	if _cache.has("grain"):
		return _cache["grain"]
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.09
	noise.fractal_octaves = 3
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.80, 0.80, 0.80))
	ramp.set_color(1, Color(1.0, 1.0, 1.0))
	var tex := NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.noise = noise
	tex.color_ramp = ramp
	_cache["grain"] = tex
	return tex
