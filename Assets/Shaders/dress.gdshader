shader_type canvas_item;
// Dress room recolouring: mask_tex has the same layout as the hero sheet (R = hair, G = outfit, B = pants).
// A tint with alpha 0 leaves the original colours. Shading of the original sprite is kept (luminance ratio).
uniform sampler2D mask_tex : filter_nearest;
uniform vec4 hair_t = vec4(0.0);
uniform vec4 top_t = vec4(0.0);
uniform vec4 pants_t = vec4(0.0);
uniform vec3 hair_ref = vec3(0.23, 0.15, 0.11);
uniform vec3 top_ref = vec3(0.13, 0.12, 0.18);
uniform vec3 pants_ref = vec3(0.24, 0.23, 0.36);
varying vec4 vmod;

void vertex() {
	vmod = COLOR;
}

float lum(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

void fragment() {
	vec4 tx = texture(TEXTURE, UV);
	vec3 m = texture(mask_tex, UV).rgb;
	vec3 rgb = tx.rgb;
	float l = lum(tx.rgb);
	if (m.r > 0.5 && hair_t.a > 0.5) {
		rgb = clamp(hair_t.rgb * (l / max(lum(hair_ref), 0.03)), 0.0, 1.0);
	} else if (m.g > 0.5 && top_t.a > 0.5) {
		rgb = clamp(top_t.rgb * (l / max(lum(top_ref), 0.03)), 0.0, 1.0);
	} else if (m.b > 0.5 && pants_t.a > 0.5) {
		rgb = clamp(pants_t.rgb * (l / max(lum(pants_ref), 0.03)), 0.0, 1.0);
	}
	COLOR = vec4(rgb * vmod.rgb, tx.a * vmod.a);
}
