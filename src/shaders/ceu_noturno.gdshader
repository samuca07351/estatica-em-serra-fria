// Céu noturno procedural: gradiente, estrelas, lua com halo e nuvens de ruído.
shader_type sky;

uniform vec3 cor_topo = vec3(0.004, 0.006, 0.016);
uniform vec3 cor_horizonte = vec3(0.035, 0.042, 0.06);
uniform vec3 direcao_lua = vec3(0.3, 0.45, -0.84);

float sorteio(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float sorteio2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = sorteio2(i);
	float b = sorteio2(i + vec2(1.0, 0.0));
	float c = sorteio2(i + vec2(0.0, 1.0));
	float d = sorteio2(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float soma = 0.0;
	float amplitude = 0.5;
	for (int i = 0; i < 5; i++) {
		soma += ruido(p) * amplitude;
		p *= 2.03;
		amplitude *= 0.5;
	}
	return soma;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = clamp(d.y, 0.0, 1.0);
	vec3 cor = mix(cor_horizonte, cor_topo, pow(h, 0.45));

	// Estrelas: uma célula de uma grade 3D em cada direção, poucas acesas.
	vec3 celula = floor(d * 260.0);
	float s = sorteio(celula);
	float estrela = step(0.997, s) * smoothstep(0.02, 0.2, d.y);
	cor += vec3(0.6, 0.65, 0.8) * estrela * (s - 0.997) * 220.0;

	// Lua com halo.
	vec3 l = normalize(direcao_lua);
	float a = max(dot(d, l), 0.0);
	float disco = smoothstep(0.99935, 0.9996, a);
	float halo = pow(a, 300.0) * 0.35 + pow(a, 14.0) * 0.05;
	cor += vec3(0.85, 0.88, 0.95) * disco * 1.6 + vec3(0.45, 0.5, 0.65) * halo;

	// Nuvens que passam devagar e cobrem estrelas e lua.
	if (d.y > 0.0) {
		vec2 p = d.xz / (d.y + 0.2) * 1.4 + vec2(TIME * 0.006, TIME * 0.002);
		float n = fbm(p);
		float cobertura = smoothstep(0.42, 0.78, n) * smoothstep(0.0, 0.25, d.y);
		vec3 nuvem = vec3(0.03, 0.035, 0.045) + vec3(0.25, 0.27, 0.33) * halo * 3.0;
		cor = mix(cor, nuvem, cobertura * 0.9);
	}
	COLOR = cor;
}
