// Céu espacial procedural (shader de céu do Godot).
// Para cada direção de olhar (EYEDIR): fundo escuro + nebulosa feita com ruído fractal
// (fBm) + estrelas fixas sorteadas numa grade 3D.
shader_type sky;

uniform vec3 cor_fundo : source_color = vec3(0.004, 0.006, 0.018);
uniform vec3 cor_nebulosa_a : source_color = vec3(0.38, 0.08, 0.48);
uniform vec3 cor_nebulosa_b : source_color = vec3(0.04, 0.24, 0.52);
uniform float forca_nebulosa = 0.55;
uniform float densidade_estrelas = 0.0045;

float sorteio(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float ruido(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = sorteio(i);
	float b = sorteio(i + vec3(1.0, 0.0, 0.0));
	float c = sorteio(i + vec3(0.0, 1.0, 0.0));
	float d = sorteio(i + vec3(1.0, 1.0, 0.0));
	float e = sorteio(i + vec3(0.0, 0.0, 1.0));
	float g = sorteio(i + vec3(1.0, 0.0, 1.0));
	float h = sorteio(i + vec3(0.0, 1.0, 1.0));
	float k = sorteio(i + vec3(1.0, 1.0, 1.0));
	return mix(mix(mix(a, b, f.x), mix(c, d, f.x), f.y), mix(mix(e, g, f.x), mix(h, k, f.x), f.y), f.z);
}

float fbm(vec3 p) {
	float valor = 0.0;
	float amplitude = 0.5;
	for (int i = 0; i < 5; i++) {
		valor += amplitude * ruido(p);
		p *= 2.03;
		amplitude *= 0.5;
	}
	return valor;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	vec3 cor = cor_fundo;

	// Nebulosa: duas camadas de ruído, uma decide onde aparece e a outra mistura as cores.
	float forma = fbm(dir * 2.4 + vec3(3.1, 1.7, 0.4));
	float mistura = fbm(dir * 4.5 - vec3(1.3, 4.2, 2.0));
	float nebulosa = smoothstep(0.42, 0.85, forma) * forca_nebulosa;
	cor += mix(cor_nebulosa_a, cor_nebulosa_b, mistura) * nebulosa;

	// Estrelas: a direção é ampliada e dividida em células; poucas células ganham uma estrela.
	vec3 p = dir * 220.0;
	vec3 celula = floor(p);
	if (sorteio(celula) > 1.0 - densidade_estrelas) {
		vec3 deslocamento = vec3(sorteio(celula + 1.7), sorteio(celula + 5.3), sorteio(celula + 9.1)) - 0.5;
		vec3 centro = celula + 0.5 + deslocamento * 0.6;
		float distancia = length(p - centro);
		float brilho = smoothstep(0.38, 0.0, distancia) * (0.6 + 2.2 * sorteio(celula + 3.3));
		vec3 tom = mix(vec3(1.0, 0.85, 0.7), vec3(0.7, 0.85, 1.0), sorteio(celula + 7.7));
		cor += tom * brilho;
	}

	COLOR = cor;
}
