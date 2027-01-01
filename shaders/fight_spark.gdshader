shader_type spatial;
// 격투 기계의 타격 이펙트. 늘 화면을 향하는 판에 그린다.
// kind: 0 타격 불꽃, 1 막았을 때의 불꽃, 2 번개가 퍼지는 불꽃, 3 바닥의 먼지, 4 금빛 소용돌이 고리, 5 분노의 불길.
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled;

instance uniform vec4 tint : source_color = vec4(1.0);
instance uniform float kind = 0.0;
// 터진 뒤 지난 정도(0~1).
instance uniform float age = 0.0;
instance uniform float seed = 0.0;

float hash(float n) {
	return fract(sin(n * 127.1 + seed * 31.7) * 43758.5453);
}

float noise(float x) {
	float i = floor(x);
	float f = fract(x);
	return mix(hash(i), hash(i + 1.0), f * f * (3.0 - 2.0 * f));
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i.x + i.y * 57.0), hash(i.x + 1.0 + i.y * 57.0), f.x), mix(hash(i.x + i.y * 57.0 + 57.0), hash(i.x + i.y * 57.0 + 58.0), f.x), f.y);
}

// 가운데에서 뻗는 뾰족한 살. count개가 저마다 다른 길이로 뻗었다가 가운데부터 사라진다.
float spikes(float r, float turn, float count, float thin, float grow) {
	float place = (turn / 6.28318 + 0.5) * count;
	float n = floor(place);
	float across = abs(fract(place) - 0.5 + (hash(n + 3.0) - 0.5) * 0.3) * 2.0;
	float reach = mix(0.4, 1.0, hash(n)) * grow;
	float inner = reach * smoothstep(0.15, 1.0, age);
	float body = thin * (1.0 - r / max(reach, 0.001)) * smoothstep(0.0, 0.12, r);
	return step(inner, r) * step(r, reach) * smoothstep(body, body * 0.35, across);
}

void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size.x, INV_VIEW_MATRIX[1] * size.y, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	// 불꽃은 선수에게 가리지 않게 맨 앞에, 분노의 불길은 몸 뒤에 그린다.
	if (kind < 4.5) {
		POSITION.z = POSITION.w * 0.97;
	}
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	p.y = -p.y;
	float r = length(p);
	float turn = atan(p.y, p.x);
	float grow = 1.0 - pow(1.0 - min(1.0, age * 1.8 + 0.25), 3.0);
	float fade = 1.0 - smoothstep(0.55, 1.0, age);
	vec3 deep = tint.rgb;
	vec3 bright = mix(deep, vec3(1.0), 0.72);
	float white = 0.0;
	float body = 0.0;
	if (kind < 0.5) {
		float big = spikes(r, turn + seed, 13.0, 0.95, grow);
		float small = spikes(r, turn * 1.0 - seed * 2.0, 29.0, 0.7, grow * 0.72);
		float core = smoothstep(0.46 * (1.0 - age), 0.1 * (1.0 - age), r);
		float ring = smoothstep(0.075 * (1.0 - age), 0.0, abs(r - 0.92 * grow * (0.35 + 0.65 * age)));
		body = max(max(big, small), max(core, ring * 0.8));
		white = max(core, big * smoothstep(0.75, 0.1, r));
	} else if (kind < 1.5) {
		float ring = smoothstep(0.1 * (1.0 - age) + 0.01, 0.0, abs(r - 0.75 * grow));
		float disk = smoothstep(0.75 * grow, 0.3 * grow, r) * 0.4 * (1.0 - age);
		float lines = spikes(r, turn + seed, 17.0, 0.5, grow);
		body = max(ring, max(disk, lines * 0.85));
		white = ring * 0.8;
	} else if (kind < 2.5) {
		// 살이 지그재그로 꺾여 번개처럼 보인다. 몇 프레임마다 모양이 바뀐다.
		float beat = floor(age * 7.0) * 9.0;
		float bent = turn + (noise(r * 9.0 + beat) - 0.5) * 1.5 + (noise(r * 23.0 + beat) - 0.5) * 0.5;
		float place = (bent / 6.28318 + 0.5) * 9.0;
		float n = floor(place);
		float reach = mix(0.55, 1.0, hash(n + beat)) * grow;
		float across = abs(fract(place) - 0.5) * r * 1.4;
		float glow = smoothstep(0.1, 0.0, across) * smoothstep(reach, reach * 0.6, r);
		float wire = smoothstep(0.032, 0.008, across) * smoothstep(reach, reach * 0.75, r);
		float core = smoothstep(0.05 + 0.5 * (1.0 - age), 0.04, r) * (1.0 - age);
		float ring = smoothstep(0.06 * (1.0 - age) + 0.005, 0.0, abs(r - 0.95 * grow));
		body = max(max(glow * 0.65, wire), max(core, ring));
		white = max(wire, max(core * 0.9, ring * 0.5));
	} else if (kind < 3.5) {
		// 양옆으로 굴러 가는 뭉게구름
		for (int i = 0; i < 8; i++) {
			float n = float(i);
			float way = mod(n, 2.0) < 0.5 ? -1.0 : 1.0;
			vec2 at = vec2(way * (0.12 + grow * (0.3 + 0.5 * hash(n))), -0.45 + (0.12 + 0.3 * hash(n + 9.0)) * age);
			float size = (0.14 + 0.16 * hash(n + 20.0)) * (0.5 + 0.7 * grow);
			body = max(body, smoothstep(size, size * 0.55, distance(p, at)));
		}
		body *= 0.75 * smoothstep(1.0, 0.75, max(abs(p.x), abs(p.y)));
		fade = 1.0 - smoothstep(0.25, 1.0, age);
		bright = mix(deep, vec3(1.0), 0.3);
		white = body * smoothstep(-0.5, 0.2, p.y) * 0.5;
	} else if (kind < 4.5) {
		// 붓으로 휘갈긴 듯한 고리 여러 겹이 돌다가, 가느다란 고리 하나와 안쪽의 빛살만 남는다.
		float open = 1.0 - pow(1.0 - min(1.0, age * 3.2 + 0.35), 3.0);
		float late = smoothstep(0.3, 0.6, age);
		float stroke = 0.0;
		float bright_part = 0.5 + 0.5 * noise(turn * 4.0 + age * 9.0);
		for (int i = 0; i < 4; i++) {
			float n = float(i);
			vec2 off = vec2(hash(n + 1.0) - 0.5, hash(n + 5.0) - 0.5) * 0.22;
			float far = length(p - off);
			float around = atan(p.y - off.y, p.x - off.x) / 6.28318 + 0.5;
			float size = mix(0.42, 0.78, hash(n + 11.0)) * open;
			float sweep = fract(around + hash(n + 15.0) + age * (1.3 + n * 0.4));
			float bristle = 0.45 + 0.55 * noise(far * 70.0 + n * 9.0);
			float wide = 0.13 * sweep * (1.0 - late);
			stroke = max(stroke, smoothstep(wide, wide * 0.35, abs(far - size)) * bristle * smoothstep(0.0, 0.25, sweep) * step(0.001, wide));
		}
		float thin = smoothstep(0.05, 0.015, abs(r - 0.42)) * late;
		float rays = smoothstep(0.42, 0.3, r) * smoothstep(0.1, 0.38, r) * smoothstep(0.5, 0.95, sin(turn * 11.0 + seed)) * late * 0.7;
		float core = smoothstep(0.5, 0.0, r) * (1.0 - smoothstep(0.0, 0.3, age));
		body = max(max(min(1.0, stroke * 1.5), core), max(thin, rays));
		bright = mix(deep, vec3(1.0, 0.85, 0.35), 0.5);
		white = max(stroke * 0.3 * (1.0 - late) * bright_part, core * 0.8);
		fade = 1.0 - smoothstep(0.7, 1.0, age);
	} else {
		// 아래는 둥글고 위로 갈수록 좁아지며 일렁이는 불길. 바닥에 닿기 전에 사라진다.
		vec2 q = vec2(p.x + 0.09 * sin(p.y * 5.0 - TIME * 7.0 + seed) * (p.y + 1.0), p.y);
		float wave = noise2(vec2(q.x * 3.0 + q.y * 1.3, q.y * 2.0 - TIME * 3.4)) * 0.6 + noise2(vec2(q.x * 7.0 - q.y * 2.0, q.y * 4.5 - TIME * 5.2)) * 0.4;
		float shape = 1.0 - length(vec2(q.x * mix(1.15, 1.9, smoothstep(-0.2, 1.0, q.y)), q.y * 0.9 + 0.1)) + (wave - 0.5) * 0.7;
		body = smoothstep(0.1, 0.5, shape) * 0.8;
		white = smoothstep(0.35, 0.8, shape) * 0.35;
		fade = tint.a * smoothstep(-0.9, -0.35, p.y) * smoothstep(1.0, 0.75, max(abs(p.x), p.y));
	}
	ALBEDO = mix(deep, bright, clamp(white + 0.15, 0.0, 1.0));
	ALBEDO = mix(ALBEDO, vec3(1.0), clamp(white, 0.0, 1.0) * (kind < 2.5 || kind > 3.5 && kind < 4.5 ? 0.85 : 0.0));
	ALPHA = clamp(body, 0.0, 1.0) * fade;
}
