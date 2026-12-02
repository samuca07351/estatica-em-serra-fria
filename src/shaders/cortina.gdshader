// Cortina de veludo vermelho: os vértices balançam devagar, como se uma
// corrente de ar passasse por baixo (mais perto do chão, mais movimento).
// O veludo fica mais claro nas bordas (efeito de Fresnel) e mais escuro de
// frente, que é o jeito como esse tecido reflete a luz.
shader_type spatial;
render_mode diffuse_lambert_wrap, cull_disabled;

uniform vec3 cor : source_color = vec3(0.42, 0.015, 0.025);
uniform float onda = 0.05;
uniform float altura = 4.2;
uniform float brilho_veludo = 0.7;

varying float sombra_dobra;

void vertex() {
	vec3 mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float perto_do_chao = 1.0 - clamp(VERTEX.y / altura, 0.0, 1.0);
	float d = sin(mundo.x * 1.3 + mundo.z * 1.1 + TIME * 0.7) * 0.6
		+ sin(mundo.x * 2.9 - mundo.z * 2.3 + TIME * 1.3) * 0.4;
	VERTEX += NORMAL * d * onda * perto_do_chao;
	// A cor de cada vértice guarda o quanto ele está no fundo de uma dobra.
	sombra_dobra = COLOR.r;
}

void fragment() {
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	vec3 base = cor * mix(0.45, 1.0, sombra_dobra);
	ALBEDO = base * (0.7 + 0.6 * fresnel);
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
	RIM = 0.9;
	RIM_TINT = 0.7;
	EMISSION = cor * fresnel * brilho_veludo * 0.25;
}
