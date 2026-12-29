shader_type spatial;
// 서랍장 칸의 벽지. pattern 번호는 Data.WALLPAPERS 순서와 같다.
instance uniform int pattern = 0;
instance uniform vec4 paper : source_color = vec4(1.0);

float heart(vec2 p) {
	p *= 1.25;
	p.y -= sqrt(abs(p.x)) * 0.55;
	return smoothstep(0.30, 0.26, length(p));
}

float star(vec2 p) {
	float edge = 0.26 * (0.72 + 0.28 * cos(atan(p.x, p.y) * 5.0));
	return smoothstep(edge + 0.02, edge - 0.02, length(p));
}

void fragment() {
	vec3 light = mix(paper.rgb, vec3(1.0), 0.55);
	vec2 uv = vec2(UV.x, 1.0 - UV.y);
	vec2 grid = uv * 5.0;
	vec2 shifted = vec2(grid.x + mod(floor(grid.y), 2.0) * 0.5, grid.y);
	vec2 cell = fract(shifted) - 0.5;
	float mask = 0.0;
	if (pattern == 1) {
		mask = smoothstep(0.48, 0.52, fract(uv.x * 6.0));
	} else if (pattern == 2) {
		mask = smoothstep(0.24, 0.20, length(cell));
	} else if (pattern == 3) {
		mask = (step(0.5, fract(uv.x * 4.0)) + step(0.5, fract(uv.y * 4.0))) * 0.5;
	} else if (pattern == 4) {
		mask = heart(cell);
	} else if (pattern == 5) {
		mask = star(cell);
	}
	ALBEDO = mix(paper.rgb, light, mask);
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
}
