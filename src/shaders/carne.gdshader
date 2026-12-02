// Pele da criatura: cor de carne velha com veias escuras desenhadas por
// ruído, brilho de borda frio (para a silhueta aparecer no escuro) e
// deformação dos vértices em "quadros" (como animação em stop motion).
// "agitacao" aumenta o tremor e faz faixas do corpo pularem para o lado,
// como um sinal de TV ruim.
shader_type spatial;

uniform vec3 cor_pele : source_color = vec3(0.44, 0.38, 0.31);
uniform vec3 cor_veia : source_color = vec3(0.16, 0.0, 0.03);
uniform float brilho = 0.1;
uniform float agitacao : hint_range(0.0, 1.0) = 0.25;
uniform float rugosidade = 0.5;

varying vec3 pos_local;

float sorteio(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

float sorteio1(float x) {
	return fract(sin(x * 91.17 + 3.1) * 43758.5453);
}

float ruido(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(sorteio(i), sorteio(i + vec3(1, 0, 0)), f.x);
	float b = mix(sorteio(i + vec3(0, 1, 0)), sorteio(i + vec3(1, 1, 0)), f.x);
	float c = mix(sorteio(i + vec3(0, 0, 1)), sorteio(i + vec3(1, 0, 1)), f.x);
	float d = mix(sorteio(i + vec3(0, 1, 1)), sorteio(i + vec3(1, 1, 1)), f.x);
	return mix(mix(a, b, f.y), mix(c, d, f.y), f.z);
}

void vertex() {
	pos_local = VERTEX;
	vec3 mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float quadro = floor(TIME * 10.0);
	vec3 tremor = vec3(
		sorteio(floor(mundo * 20.0) + quadro) - 0.5,
		sorteio(floor(mundo * 20.0) + quadro + 1.3) - 0.5,
		sorteio(floor(mundo * 20.0) + quadro + 2.1) - 0.5);
	VERTEX += tremor * 0.02 * (0.2 + agitacao);
	// Faixas horizontais do corpo que pulam para o lado de vez em quando.
	float faixa = floor(mundo.y * 5.0);
	if (sorteio1(faixa + quadro * 7.0) > 1.0 - agitacao * 0.3) {
		VERTEX.x += (sorteio1(faixa * 3.0 + quadro) - 0.5) * 0.4 * agitacao;
	}
}

void fragment() {
	float n = ruido(pos_local * 11.0) * 0.6 + ruido(pos_local * 27.0) * 0.4;
	float veia = 1.0 - smoothstep(0.0, 0.05, abs(n - 0.5));
	float manchas = ruido(pos_local * 3.5);
	float ferida = smoothstep(0.7, 0.82, ruido(pos_local * 6.0 + 4.0));
	vec3 base = cor_pele * (0.45 + 0.7 * manchas);
	base = mix(base, vec3(0.2, 0.01, 0.02), ferida * 0.85);
	base = mix(base, cor_veia, veia * 0.95);
	float borda = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	ALBEDO = base;
	ROUGHNESS = mix(rugosidade, 0.15, ferida);
	SPECULAR = 0.6;
	EMISSION = base * brilho + vec3(0.45, 0.52, 0.66) * borda * 0.3;
}
