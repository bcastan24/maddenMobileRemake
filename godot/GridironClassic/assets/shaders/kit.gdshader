shader_type spatial;
// One team colour with up to two crisp stripes of a second. The model stores how far each
// point is from its stripe seam in UV.x (valid where UV.y > 0), and baked occlusion in the vertex colour.
uniform vec3 base : source_color = vec3(1.0);
uniform vec3 trim : source_color = vec3(1.0);
uniform vec2 stripe_a = vec2(-9.0);
uniform vec2 stripe_b = vec2(-9.0);
uniform float gloss : hint_range(0.0, 1.0) = 0.3;
uniform float shine : hint_range(0.0, 1.0) = 0.0;

float band(float at, vec2 range) {
	float soft = max(fwidth(at), 0.0005);
	return smoothstep(range.x - soft, range.x + soft, at) * (1.0 - smoothstep(range.y - soft, range.y + soft, at));
}

void fragment() {
	ALBEDO = mix(base, trim, max(band(UV.x, stripe_a), band(UV.x, stripe_b)) * step(0.0, UV.y)) * COLOR.rgb;
	ROUGHNESS = 1.0 - gloss;
	METALLIC = shine;
	SPECULAR = 0.25 + 0.4 * gloss;
	AO = COLOR.r;
}
