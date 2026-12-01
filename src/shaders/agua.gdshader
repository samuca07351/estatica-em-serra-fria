// Água escura do rio e do lago: a normal é perturbada por ruído que corre
// com o tempo, o que faz as luzes refletirem tremendo na superfície.
shader_type spatial;

uniform vec3 cor = vec3(0.008, 0.014, 0.022);
uniform float velocidade = 0.35;
uniform vec2 direcao = vec2(1.0, 0.15);

varying vec3 posicao_mundo;

float sorteio(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(sorteio(i), sorteio(i + vec2(1.0, 0.0)), f.x),
		mix(sorteio(i + vec2(0.0, 1.0)), sorteio(i + vec2(1.0, 1.0)), f.x), f.y);
}

float ondas(vec2 p) {
	vec2 q = p * 0.8 + direcao * TIME * velocidade;
	return ruido(q) + 0.5 * ruido(q * 2.3 - direcao.yx * TIME * 0.25);
}

void vertex() {
	posicao_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = posicao_mundo.xz;
	float e = 0.08;
	float n = ondas(p);
	float nx = ondas(p + vec2(e, 0.0));
	float nz = ondas(p + vec2(0.0, e));
	vec3 normal_mundo = normalize(vec3((n - nx) * 1.6, 1.0, (n - nz) * 1.6));
	NORMAL = normalize((VIEW_MATRIX * vec4(normal_mundo, 0.0)).xyz);
	ALBEDO = cor;
	ROUGHNESS = 0.06;
	SPECULAR = 0.9;
	METALLIC = 0.0;
}
