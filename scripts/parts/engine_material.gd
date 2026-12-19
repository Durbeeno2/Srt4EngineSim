## One shader for every engine part: PBR metal/plastic look and a cutaway plane (fragments on the
## -Z side of engine_cut_z are discarded, so the cut opens the intake side). X-ray uses a transparent
## twin of each material (xray_of), swapped in by EngineModel, so the opaque pass stays fast.
class_name EngineMaterial

const SHADER_CODE := """
shader_type spatial;
render_mode %s;
uniform vec4 albedo : source_color = vec4(0.6, 0.6, 0.62, 1.0);
uniform float metallic = 0.8;
uniform float roughness = 0.35;
uniform vec4 emission : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy = 0.0;
uniform bool cuttable = true;
uniform bool head_relief = false;
uniform float grain = 0.0;          // 0 machined/smooth .. 1 rough sand casting
uniform sampler3D visibility_grid : filter_linear, repeat_disable;
uniform sampler3D casting_noise : filter_linear, repeat_enable;
global uniform float engine_visibility;
global uniform float engine_cut_z;
varying vec3 world_pos;
varying vec3 local_pos;
void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	local_pos = VERTEX;
}
void fragment() {
#ifdef SECTION
	if (cuttable && world_pos.z < engine_cut_z) discard;
#endif
#ifdef GHOST
	float edge = 1.0 - min(abs(dot(NORMAL, VIEW)),1.0);
	ALBEDO = mix(albedo.rgb, vec3(0.22,0.54,0.91), 0.72);
	ALPHA = 0.031 + 0.14 * edge * edge;
#else
	// The X-mirrored factory contains both windings, including double-sided shells.
	highp float n2 = dot(NORMAL,NORMAL);
	NORMAL = n2 > 0.0001 ? NORMAL * inversesqrt(n2) : VIEW;
	if (dot(NORMAL, VIEW) < 0.0) NORMAL = -NORMAL;
	// Registered head side walls show a shallow ~7 mm diamond repeat.
	// Restrict the relief to the drafted flanks below the machined rail
	// and filter it away at distance or when seen edge on.
	if (head_relief) {
		highp vec3 mm = local_pos * 1000.0;
		highp float side = sign(mm.z);
		highp float slope = mm.y < 339.0 ? 2.0/18.0 : 7.5/28.45;
		highp float depth = abs(mm.z) - 88.0 - slope*(mm.y-339.0);
		highp float mask = smoothstep(322.0,328.0,mm.y)*(1.0-smoothstep(365.0,368.0,mm.y));
		mask *= 1.0-smoothstep(0.05,0.25,abs(depth));
		mask *= 1.0-smoothstep(0.65,2.5,length(fwidth(mm.xy)));
		highp vec2 phase = vec2(mm.x+mm.y,mm.x-mm.y)*0.897598;
		highp vec2 grad = sin(phase)*smoothstep(vec2(-0.5),vec2(0.9),cos(phase));
		vec3 tangent = mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*vec3(grad.x+grad.y,grad.x-grad.y,side*slope*(grad.x-grad.y));
		NORMAL = normalize(NORMAL + 0.092*mask*tangent);
	}
	float visibility = 1.0;
	if (engine_visibility > 0.0) {
		vec3 normal_world = mat3(INV_VIEW_MATRIX) * NORMAL;
		vec3 cell = (world_pos + normal_world * 0.006 + vec3(0.384,0.256,0.576)) / vec3(0.768,0.768,1.024);
		float sky = texture(visibility_grid, cell).r;
		visibility = mix(1.0, smoothstep(0.06,0.71,sky), engine_visibility);
	}
	float g = 0.0;
	if (grain > 0.0) {
		// Two trilinear samples replace 16 hashes. Filter speckle at wider angles.
		float fine = texture(casting_noise,local_pos * 25.0).r;
		float broad = texture(casting_noise,local_pos * 1.9).r;
		g = grain * (0.43*(broad-0.5) + 0.78*(fine-0.5)*(1.0-smoothstep(0.0007,0.003,length(fwidth(local_pos)))));
	}
	// White on unpainted meshes. The manifold core carries a baked cavity factor.
	ALBEDO = albedo.rgb * COLOR.rgb * (1.0 + 0.39*g) * mix(0.45, 1.0, visibility);
	AO = mix(0.38, 1.0, visibility);
	AO_LIGHT_AFFECT = 0.42;
	METALLIC = metallic;
	ROUGHNESS = clamp(roughness + g * 0.35 + 0.05 * grain, 0.07, 1.0);
	EMISSION = emission.rgb * emission_energy;
#endif
}

// Mobile renderer issue godotengine/godot#124969. A pan can align the
// view with a light behind the engine. Avoid the undefined halfway vector
// there, including on Adreno devices with half precision light inputs.
// Keep the sky reflection and the directional lights' metal highlights.
#ifndef GHOST
void light() {
	highp float nl = clamp(dot(NORMAL,LIGHT),0.0,1.0);
	highp vec3 sum = VIEW + LIGHT;
	highp float h2 = dot(sum,sum);
	if (nl > 0.0 && h2 > 0.0001 && ATTENUATION > 0.0) {
		highp vec3 h = sum * inversesqrt(max(h2,0.0001));
		highp float nh = clamp(dot(NORMAL,h),0.0,1.0);
		highp float lh = clamp(dot(LIGHT,h),0.0,1.0);
		highp float nv = clamp(dot(NORMAL,VIEW),0.0001,1.0);
		highp float a = max(ROUGHNESS * ROUGHNESS,0.01);
		highp float a2 = a*a;
		highp float den = (1.0 - nh*nh) + nh*nh*a2;
		highp float d = a2 / max(den*den,0.00000001);
		highp float vis = 0.5 / max(mix(2.0*nl*nv,nl+nv,a),0.0001);
		highp vec3 f0 = mix(vec3(0.04),ALBEDO,METALLIC);
		highp float m = 1.0-lh;
		highp vec3 fresnel = mix(f0,vec3(1.0),m*m*m*m*m);
		highp vec3 incoming = LIGHT_COLOR * (ATTENUATION * nl / PI);
		DIFFUSE_LIGHT += incoming * (1.0 - METALLIC);
		SPECULAR_LIGHT += incoming * fresnel * (d * vis * SPECULAR_AMOUNT);
	}
}
#endif
"""

const OPAQUE_MODE := "blend_mix, depth_draw_opaque, cull_disabled"
const XRAY_MODE := "blend_mix, depth_draw_never, cull_back, unshaded"

static var _shaders := {}
static var _section := false
static var _cache := {}
static var _xray_cache := {}
static var _noise: ImageTexture3D


static func ensure_globals() -> void:
	if _noise != null: return
	var rng := RandomNumberGenerator.new()
	rng.seed = 853
	var layers: Array[Image] = []
	for z in 32:
		var plane := PackedByteArray()
		for i in 1024:
			plane.append(rng.randi() & 255)
		layers.append(Image.create_from_data(32,32,false,Image.FORMAT_R8,plane))
	_noise = ImageTexture3D.new()
	_noise.create(Image.FORMAT_R8,32,32,32,false,layers)


static func _variant(ghost: bool) -> Shader:
	# No discard instruction in normal view, so early depth rejection stays available.
	var key := int(ghost) + 2 * int(_section)
	if not _shaders.has(key):
		var flags := "#define GHOST\n" if ghost else ""
		if _section: flags += "#define SECTION\n"
		var shader := Shader.new()
		shader.code = flags + SHADER_CODE % (XRAY_MODE if ghost else OPAQUE_MODE)
		_shaders[key] = shader
	return _shaders[key]


static func make(color: Color, metallic := 0.8, roughness := 0.35, cuttable := true, grain := -1.0, head_relief := false) -> ShaderMaterial:
	# castings get grain automatically (rough, cuttable parts); machined moving parts stay smooth
	if grain < 0.0:
		grain = clampf((roughness - 0.3) * 2.2, 0.0, 1.0) if cuttable else clampf((roughness - 0.3) * 1.2, 0.0, 0.4)
	var key := "%s|%.2f|%.2f|%s|%.2f|%s" % [color.to_html(), metallic, roughness, cuttable, grain, head_relief]
	if _cache.has(key):
		return _cache[key]
	ensure_globals()
	var m := ShaderMaterial.new()
	m.shader = _variant(false)
	m.set_shader_parameter("visibility_grid", preload("res://assets/visibility.res"))
	m.set_shader_parameter("casting_noise", _noise)
	m.set_shader_parameter("albedo", color)
	m.set_shader_parameter("metallic", metallic)
	m.set_shader_parameter("roughness", roughness)
	m.set_shader_parameter("cuttable", cuttable)
	m.set_shader_parameter("grain", grain)
	m.set_shader_parameter("head_relief",head_relief)
	_cache[key] = m
	return m


## Transparent glowing twin of an opaque engine material, for x-ray view.
static func xray_of(m: ShaderMaterial) -> ShaderMaterial:
	if _xray_cache.has(m):
		return _xray_cache[m]
	var x := ShaderMaterial.new()
	x.shader = _variant(true)
	x.set_shader_parameter("albedo", m.get_shader_parameter("albedo"))
	x.set_shader_parameter("cuttable", m.get_shader_parameter("cuttable"))
	_xray_cache[m] = x
	return x


## A fresh (uncached) material, for parts that glow individually (combustion chambers).
static func make_unique(color: Color, metallic := 0.2, roughness := 0.5) -> ShaderMaterial:
	var m := make(color, metallic, roughness).duplicate() as ShaderMaterial
	return m


static func set_cut(on: bool, z_m := 0.0) -> void:
	ensure_globals()
	if _section != on:
		_section = on
		for mat in _cache.values(): mat.shader = _variant(false)
		for mat in _xray_cache.values(): mat.shader = _variant(true)
	RenderingServer.global_shader_parameter_set("engine_cut_z", z_m)


# Palette (real finishes): cast iron block, cast aluminium head/manifold, machined steel,
# Ni-Resist turbine housing, anodised/painted covers.
const CAST_IRON := Color(0.32, 0.32, 0.33)
const CAST_ALU := Color(0.72, 0.72, 0.70)
const MACHINED_STEEL := Color(0.80, 0.80, 0.82)
const FORGED_STEEL := Color(0.45, 0.46, 0.48)
const PISTON_ALU := Color(0.78, 0.77, 0.74)
const VALVE_STEEL := Color(0.62, 0.60, 0.58)
const SPRING_STEEL := Color(0.25, 0.27, 0.30)
const NI_RESIST := Color(0.36, 0.30, 0.27)
const COMPRESSOR_ALU := Color(0.85, 0.85, 0.83)
const BELT_RUBBER := Color(0.08, 0.08, 0.09)
const BLACK_PLASTIC := Color(0.10, 0.10, 0.11)
const INTERCOOLER_FIN := Color(0.60, 0.62, 0.64)
const SILICONE_HOSE := Color(0.08, 0.20, 0.55)
const COPPER := Color(0.80, 0.45, 0.25)
