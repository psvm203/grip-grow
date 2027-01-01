shader_type spatial;
// 가게 바닥과 벽 무늬. 0 민무늬, 1 체크 타일, 2 나무 판자, 3 벽돌, 4 별무늬, 5 잔디, 6 달 표면, 7 물방울, 8 줄무늬, 9 물결 비늘, 10 과자 가루
uniform int pattern = 0;
uniform vec3 color_a : source_color = vec3(1.0);
uniform vec3 color_b : source_color = vec3(0.9);
uniform vec3 color_line : source_color = vec3(0.8);
uniform float size = 1.0;
uniform float rough = 0.85;
uniform bool wall = false;

varying vec3 world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float star(vec2 p, float r) {
	float a = atan(p.x, p.y);
	float edge = r * (0.72 + 0.28 * cos(a * 5.0));
	return smoothstep(edge + 0.02, edge - 0.02, length(p));
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = (wall ? vec2(world.x + world.z, world.y) : world.xz) / size;
	vec3 c = color_a;
	if (pattern == 1) {
		vec2 cell = floor(uv);
		c = mix(color_a, color_b, mod(cell.x + cell.y, 2.0));
		vec2 f = abs(fract(uv) - 0.5);
		c = mix(c, color_line, smoothstep(0.482, 0.495, max(f.x, f.y)));
	} else if (pattern == 2) {
		float row = floor(uv.y * 2.0);
		float along = uv.x * 0.5 + hash(vec2(row, 3.0)) * 7.0;
		c = mix(color_a, color_b, hash(vec2(row, floor(along))) * 0.8 + 0.2 * noise(vec2(uv.x * 2.0, uv.y * 24.0)));
		float gap = max(smoothstep(0.47, 0.49, abs(fract(uv.y * 2.0) - 0.5)), smoothstep(0.494, 0.498, abs(fract(along) - 0.5)));
		c = mix(c, color_line, gap);
	} else if (pattern == 3) {
		float row = floor(uv.y * 2.0);
		vec2 b = vec2(uv.x + mod(row, 2.0) * 0.5, uv.y * 2.0);
		c = mix(color_a, color_b, hash(floor(b)));
		vec2 f = abs(fract(b) - 0.5);
		c = mix(c, color_line, max(smoothstep(0.465, 0.485, f.x), smoothstep(0.44, 0.47, f.y)));
	} else if (pattern == 4) {
		vec2 cell = floor(uv);
		vec2 offset = vec2(hash(cell), hash(cell + 9.0)) * 0.4 - 0.2;
		c = mix(color_a, mix(color_b, color_line, step(0.5, hash(cell + 4.0))), star(fract(uv) - 0.5 + offset, 0.09 + 0.12 * hash(cell + 2.0)));
	} else if (pattern == 5) {
		c = mix(color_a, color_b, smoothstep(0.35, 0.65, noise(uv * 0.7) * 0.7 + noise(uv * 5.0) * 0.3));
		vec2 cell = floor(uv * 5.0);
		vec2 p = fract(uv * 5.0) - 0.5;
		float petals = 0.30 + 0.10 * cos(atan(p.x, p.y) * 5.0);
		c = mix(c, color_line, step(0.965, hash(cell)) * smoothstep(petals, petals - 0.06, length(p)));
	} else if (pattern == 6) {
		float n = noise(uv * 0.6) * 0.6 + noise(uv * 2.4) * 0.4;
		c = mix(color_a, color_b, n);
		vec2 cell = floor(uv * 0.5);
		vec2 p = fract(uv * 0.5) - 0.5 + vec2(hash(cell), hash(cell + 5.0)) * 0.4 - 0.2;
		float r = 0.08 + 0.17 * hash(cell + 2.0);
		float d = length(p);
		c = mix(c, color_line, smoothstep(r, r - 0.03, d) * 0.75);
		c = mix(c, color_a * 1.08, smoothstep(0.03, 0.0, abs(d - r - 0.01)));
	} else if (pattern == 7) {
		vec2 g = vec2(uv.x + mod(floor(uv.y), 2.0) * 0.5, uv.y);
		c = mix(color_a, color_b, smoothstep(0.2, 0.18, length(fract(g) - 0.5)));
	} else if (pattern == 8) {
		c = mix(color_a, color_b, smoothstep(0.49, 0.51, fract(uv.x)));
	} else if (pattern == 9) {
		// 줄마다 반 칸씩 어긋난 둥근 비늘을 겹친다.
		vec2 p = vec2(uv.x, uv.y * 2.0);
		float row = floor(p.y);
		float d = 9.0;
		for (int i = 0; i < 2; i++) {
			float r = row + float(i);
			vec2 q = vec2(fract(p.x + mod(r, 2.0) * 0.5) - 0.5, (p.y - r) * 0.5);
			float len = length(q);
			if (len < 0.5) {
				d = len;
				break;
			}
		}
		c = mix(color_a, color_b, smoothstep(0.3, 0.32, d));
		c = mix(c, color_line, smoothstep(0.44, 0.46, d));
	} else if (pattern == 10) {
		c = mix(color_a, color_b, smoothstep(0.45, 0.6, noise(uv * 0.35)));
		vec2 cell = floor(uv * 1.7);
		vec2 p = fract(uv * 1.7) - 0.5 + vec2(hash(cell), hash(cell + 5.0)) * 0.5 - 0.25;
		float turn = hash(cell + 3.0) * 6.283;
		p = vec2(p.x * cos(turn) + p.y * sin(turn), -p.x * sin(turn) + p.y * cos(turn));
		float d = length(p - vec2(clamp(p.x, -0.09, 0.09), 0.0));
		float pick = hash(cell + 8.0);
		vec3 candy = pick < 0.25 ? vec3(1.0, 0.55, 0.68) : pick < 0.5 ? vec3(1.0, 0.8, 0.4) : pick < 0.75 ? vec3(0.45, 0.74, 0.95) : color_line;
		c = mix(c, candy, step(0.45, hash(cell + 1.0)) * smoothstep(0.05, 0.035, d));
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = 0.25;
}
