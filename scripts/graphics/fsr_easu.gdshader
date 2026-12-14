// AMD FSR 1.0 EASU. Adapted for Godot canvas items using 12 nearest,
// edge-clamped RGB samples and full precision division in place of gathers
// and reciprocal estimates. Input and output are display-referred SDR.
shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "res://scripts/graphics/fsr_license.gdshaderinc"

float luma(vec3 rgb) {
	return dot(rgb, vec3(0.5, 1.0, 0.5));
}

// Derivative and squared directional agreement at the four central texels.
vec2 edge(vec4 neg, vec4 mid, vec4 pos, vec4 weights) {
	vec4 delta = pos - neg;
	vec4 change = max(abs(mid - neg), abs(pos - mid));
	vec4 agreement = min(abs(delta) / max(change, vec4(0.00001)), vec4(1.0));
	return vec2(dot(weights, delta), dot(weights, agreement * agreement));
}

// AMD's two-polynomial Lanczos approximation with an adaptive negative lobe.
vec4 tap(vec3 rgb, vec2 offset, mat2 kernel, float lobe, float radius2) {
	vec2 v = kernel * offset;
	float d2 = min(dot(v, v), radius2);
	float base = 0.4 * d2 - 1.0;
	float window = lobe * d2 - 1.0;
	float weight = (1.5625 * base * base - 0.5625) * window * window;
	return vec4(rgb, 1.0) * weight;
}

void fragment() {
	vec2 step_uv = TEXTURE_PIXEL_SIZE;
	vec2 p = FRAGCOORD.xy * SCREEN_PIXEL_SIZE / step_uv - 0.5;
	vec2 frac = fract(p);
	vec2 center = (floor(p) + 0.5) * step_uv;
	//     b c
	//   e f g h
	//   i j k l
	//     n o
	vec3 b = textureLod(TEXTURE, center + vec2( 0, -1) * step_uv, 0.0).rgb;
	vec3 c = textureLod(TEXTURE, center + vec2( 1, -1) * step_uv, 0.0).rgb;
	vec3 e = textureLod(TEXTURE, center + vec2(-1,  0) * step_uv, 0.0).rgb;
	vec3 f = textureLod(TEXTURE, center, 0.0).rgb;
	vec3 g = textureLod(TEXTURE, center + vec2( 1,  0) * step_uv, 0.0).rgb;
	vec3 h = textureLod(TEXTURE, center + vec2( 2,  0) * step_uv, 0.0).rgb;
	vec3 i = textureLod(TEXTURE, center + vec2(-1,  1) * step_uv, 0.0).rgb;
	vec3 j = textureLod(TEXTURE, center + vec2( 0,  1) * step_uv, 0.0).rgb;
	vec3 k = textureLod(TEXTURE, center + vec2( 1,  1) * step_uv, 0.0).rgb;
	vec3 l = textureLod(TEXTURE, center + vec2( 2,  1) * step_uv, 0.0).rgb;
	vec3 n = textureLod(TEXTURE, center + vec2( 0,  2) * step_uv, 0.0).rgb;
	vec3 o = textureLod(TEXTURE, center + vec2( 1,  2) * step_uv, 0.0).rgb;

	vec4 weights = vec4(1.0 - frac.x, frac.x, 1.0 - frac.x, frac.x)
			* vec4(1.0 - frac.y, 1.0 - frac.y, frac.y, frac.y);
	vec4 mid = vec4(luma(f), luma(g), luma(j), luma(k));
	vec2 dx = edge(vec4(luma(e), mid.x, luma(i), mid.z), mid,
			vec4(mid.y, luma(h), mid.w, luma(l)), weights);
	vec2 dy = edge(vec4(luma(b), luma(c), mid.xy), mid,
			vec4(mid.zw, luma(n), luma(o)), weights);
	vec2 dir = vec2(dx.x, dy.x);
	float norm2 = dot(dir, dir);
	dir = norm2 < (1.0 / 32768.0) ? vec2(1.0, dir.y) : dir * inversesqrt(norm2);
	float strength = 0.5 * (dx.y + dy.y);
	strength *= strength;
	float stretch = dot(dir, dir) / max(abs(dir.x), abs(dir.y));
	vec2 axes = mix(vec2(1.0), vec2(stretch, 0.5), strength);
	mat2 kernel = mat2(axes * vec2(dir.x, -dir.y), axes * dir.yx);
	float lobe = mix(0.5, 0.21, strength);
	float radius2 = 1.0 / lobe;
	vec4 sum = tap(b, vec2( 0, -1) - frac, kernel, lobe, radius2)
			+ tap(c, vec2( 1, -1) - frac, kernel, lobe, radius2)
			+ tap(e, vec2(-1,  0) - frac, kernel, lobe, radius2)
			+ tap(f, -frac, kernel, lobe, radius2)
			+ tap(g, vec2( 1,  0) - frac, kernel, lobe, radius2)
			+ tap(h, vec2( 2,  0) - frac, kernel, lobe, radius2)
			+ tap(i, vec2(-1,  1) - frac, kernel, lobe, radius2)
			+ tap(j, vec2( 0,  1) - frac, kernel, lobe, radius2)
			+ tap(k, vec2( 1,  1) - frac, kernel, lobe, radius2)
			+ tap(l, vec2( 2,  1) - frac, kernel, lobe, radius2)
			+ tap(n, vec2( 0,  2) - frac, kernel, lobe, radius2)
			+ tap(o, vec2( 1,  2) - frac, kernel, lobe, radius2);
	vec3 lo = min(min(f, g), min(j, k));
	vec3 hi = max(max(f, g), max(j, k));
	COLOR = vec4(clamp(sum.rgb / sum.a, lo, hi), 1.0);
}
