// AMD FSR 1.0 RCAS. The negative lobe is limited across all channels to
// preserve dark and bright edges. Defined denominators handle flat black
// and white at the ends of the tonemapped range.
shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "res://scripts/graphics/fsr_license.gdshaderinc"

const float SHARPNESS_STOPS = 0.5;

void fragment() {
	vec2 step_uv = TEXTURE_PIXEL_SIZE;
	vec2 center = FRAGCOORD.xy * step_uv;
	vec3 b = textureLod(TEXTURE, center - vec2(0, step_uv.y), 0.0).rgb;
	vec3 d = textureLod(TEXTURE, center - vec2(step_uv.x, 0), 0.0).rgb;
	vec3 e = textureLod(TEXTURE, center, 0.0).rgb;
	vec3 f = textureLod(TEXTURE, center + vec2(step_uv.x, 0), 0.0).rgb;
	vec3 h = textureLod(TEXTURE, center + vec2(0, step_uv.y), 0.0).rgb;
	vec3 lo = min(min(b, d), min(f, h));
	vec3 hi = max(max(b, d), max(f, h));
	vec3 dark = min(lo, e) / max(4.0 * hi, vec3(0.00001));
	vec3 light = (1.0 - max(hi, e)) / max(4.0 * (1.0 - lo), vec3(0.00001));
	vec3 limit = min(dark, light);
	float lobe = -min(0.1875, min(limit.r, min(limit.g, limit.b))) * exp2(-SHARPNESS_STOPS);
	COLOR = vec4((e + lobe * (b + d + f + h)) / (1.0 + 4.0 * lobe), 1.0);
}
