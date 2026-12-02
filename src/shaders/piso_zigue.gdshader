// Piso em zigue-zague preto e branco, calculado no shader a partir da posição
// no mundo (sem textura): uma onda triangular em X desloca faixas em Z.
shader_type spatial;

uniform vec3 cor_a : source_color = vec3(0.82, 0.8, 0.74);
uniform vec3 cor_b : source_color = vec3(0.025, 0.022, 0.025);
uniform float periodo = 1.2;
uniform float amplitude = 0.45;
uniform float largura = 0.3;

varying vec3 pos_mundo;

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float triangulo = abs(fract(pos_mundo.x / periodo) - 0.5) * 2.0;
	float v = (pos_mundo.z + triangulo * amplitude) / largura;
	float faixa = mod(floor(v), 2.0);
	ALBEDO = mix(cor_a, cor_b, faixa);
	ROUGHNESS = mix(0.3, 0.5, faixa);
	SPECULAR = 0.55;
}
