// Pós-processamento no estilo dos consoles antigos: a imagem 3D é lida em
// baixa resolução (480x270), as cores são reduzidas com pontilhado ordenado
// (matriz de Bayer 4x4) e entram vinheta, linhas de varredura e granulado.
// O parâmetro "estatica" mistura chiado de TV nos momentos de susto.
shader_type canvas_item;

uniform sampler2D tela : hint_screen_texture, filter_nearest;
uniform vec2 resolucao = vec2(480.0, 270.0);
uniform float niveis = 28.0;
uniform float estatica : hint_range(0.0, 1.0) = 0.0;
uniform float vinheta = 0.6;
uniform float granulado = 0.02;

float sorteio(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float bayer4(ivec2 p) {
	int i = (p.x & 3) + (p.y & 3) * 4;
	float m[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return m[i] / 16.0 - 0.5;
}

void fragment() {
	vec2 celula = floor(SCREEN_UV * resolucao);
	float quadro = floor(TIME * 12.0);

	// Faixas horizontais deslocadas quando há estática.
	float faixa = step(1.0 - estatica * 0.4, sorteio(vec2(floor(celula.y / 4.0), quadro)));
	vec2 deslocamento = vec2((sorteio(vec2(celula.y, quadro)) - 0.5) * 0.08 * estatica * faixa, 0.0);
	vec2 uv = (celula + 0.5) / resolucao + deslocamento;

	vec3 cor = texture(tela, uv).rgb;
	if (estatica > 0.01) {
		float r = texture(tela, uv + vec2(0.004 * estatica, 0.0)).r;
		float b = texture(tela, uv - vec2(0.004 * estatica, 0.0)).b;
		cor = vec3(r, cor.g, b);
	}

	float n = sorteio(celula + quadro * 1.37);
	cor = mix(cor, vec3(n * 0.8), estatica * 0.6);
	cor += (n - 0.5) * granulado;

	vec2 d = SCREEN_UV - 0.5;
	cor *= clamp(1.0 - dot(d, d) * vinheta * 2.0, 0.0, 1.0);
	cor *= 0.93 + 0.07 * mod(celula.y, 2.0);

	float b4 = bayer4(ivec2(celula));
	cor = floor(max(cor, vec3(0.0)) * niveis + 0.5 + b4) / niveis;
	COLOR = vec4(cor, 1.0);
}
