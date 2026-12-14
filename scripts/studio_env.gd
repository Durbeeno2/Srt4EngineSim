## Studio lighting for the engine: dark backdrop, but reflections and ambient light come from a
## softbox studio HDRI (Poly Haven "Studio Small 09", CC0), so metal reads as metal. Plus a key
## light and a rim light. Add one to the scene; nothing else is needed.
class_name StudioEnv
extends Node3D

const HDRI := "res://env/studio_small_09_1k.hdr"

@export var backdrop := Color(0.085, 0.112, 0.155)


func _ready() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = backdrop
	e.background_energy_multiplier = 1.0
	var tex := load(HDRI) as Texture2D
	if tex:
		var sky := Sky.new()
		# Keep the photographic reflection map independent of the studio backdrop.
		var pano := ShaderMaterial.new()
		pano.shader = Shader.new()
		pano.shader.code = """
shader_type sky;
uniform sampler2D panorama : source_color, filter_linear, repeat_enable;
void sky() {
	if (AT_CUBEMAP_PASS) {
		vec3 radiance = texture(panorama, SKY_COORDS).rgb * 0.76;
		COLOR = radiance / (1.0+radiance*0.095);
	} else {
		vec2 offset = (SCREEN_UV - vec2(0.49,0.39)) * vec2(1.25,1.0);
		float vignette = 1.0 - smoothstep(0.0, 0.74, length(offset));
		COLOR = mix(vec3(0.002,0.003,0.006),vec3(0.029,0.047,0.075),vignette*vignette);
		float dither = fract(52.982 * fract(dot(SCREEN_UV / max(fwidth(SCREEN_UV),vec2(0.00001)),vec2(0.06711,0.00584))))-0.5;
		COLOR += dither*0.002;
	}
}
"""
		pano.set_shader_parameter("panorama",tex)
		e.background_mode = Environment.BG_SKY
		sky.process_mode = Sky.PROCESS_MODE_QUALITY
		sky.sky_material = pano
		e.sky = sky
		e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
		e.ambient_light_energy = 0.42
		e.sky_rotation = Vector3(0, 0.9, 0)
	else:
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color(0.5, 0.52, 0.58)
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.90
	e.glow_enabled = false
	we.environment = e
	add_child(we)
	var key := DirectionalLight3D.new()
	key.name = "Key"
	# Keep the studio lights in the camera mask when Inspect isolates a part.
	key.layers |= OrbitCamera.DETAIL_LAYER
	key.shadow_enabled = true
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	key.directional_shadow_max_distance = 4.0
	key.shadow_opacity = 0.78
	key.shadow_bias = 0.035
	key.shadow_normal_bias = 0.9
	key.shadow_blur = 1.25
	key.rotation_degrees = Vector3(-49, -39, 0)
	key.light_energy = 1.38
	key.light_color = Color(1.0,0.925,0.82)
	add_child(key)
	var rim := DirectionalLight3D.new()
	rim.layers |= OrbitCamera.DETAIL_LAYER
	rim.rotation_degrees = Vector3(-23, 138, 0)
	rim.light_energy = 1.30
	rim.light_color = Color(0.58, 0.79, 1.0)
	add_child(rim)
