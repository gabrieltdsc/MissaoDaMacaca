shader_type canvas_item;
// Pós-processamento estilo HD-2D: desfoque de profundidade (tilt-shift) em cima e embaixo,
// bloom nas partes claras e um leve ajuste de cor. Fica numa camada acima do mundo e abaixo do HUD.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform vec2 base_px = vec2(0.0020833, 0.0037037);  // 1 pixel da resolução base (480x270)
uniform float blur_top = 0.24;        // fração da tela, no topo, que fica desfocada
uniform float blur_bottom = 0.20;     // idem, embaixo
uniform float blur_radius = 2.2;      // em pixels da resolução base
uniform float bloom_strength = 0.55;
uniform float bloom_threshold = 0.62;
uniform float saturation = 1.12;
uniform float contrast = 1.06;
uniform vec3 tint = vec3(1.0, 1.0, 1.0);

const vec2 TAPS[12] = vec2[](
	vec2(1.0, 0.0), vec2(0.5, 0.866), vec2(-0.5, 0.866), vec2(-1.0, 0.0), vec2(-0.5, -0.866), vec2(0.5, -0.866),
	vec2(0.0, 0.5), vec2(0.433, 0.25), vec2(0.433, -0.25), vec2(0.0, -0.5), vec2(-0.433, -0.25), vec2(-0.433, 0.25)
);

vec3 blur(vec2 uv, float r) {
	vec3 sum = texture(screen_tex, uv).rgb;
	for (int i = 0; i < 12; i++) {
		sum += texture(screen_tex, uv + TAPS[i] * base_px * r).rgb;
	}
	return sum / 13.0;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 base = texture(screen_tex, uv).rgb;
	vec3 col = base;

	// profundidade de campo: topo e base da tela desfocados
	float t = 0.0;
	if (blur_top > 0.0) { t = max(t, smoothstep(blur_top, 0.0, uv.y)); }
	if (blur_bottom > 0.0) { t = max(t, smoothstep(1.0 - blur_bottom, 1.0, uv.y)); }
	if (t > 0.01) {
		col = mix(base, blur(uv, blur_radius * (0.5 + t)), t);
	}

	// bloom: espalha o brilho das partes claras
	vec3 glow = vec3(0.0);
	for (int i = 0; i < 12; i++) {
		vec3 a = texture(screen_tex, uv + TAPS[i] * base_px * 7.0).rgb;
		vec3 b = texture(screen_tex, uv + TAPS[i] * base_px * 15.0).rgb;
		glow += max(a - bloom_threshold, vec3(0.0)) + 0.6 * max(b - bloom_threshold, vec3(0.0));
	}
	col += glow / 12.0 * bloom_strength * 2.0;

	// cor
	float l = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(l), col, saturation);
	col = (col - 0.5) * contrast + 0.5;
	col *= tint;
	COLOR = vec4(col, 1.0);
}
