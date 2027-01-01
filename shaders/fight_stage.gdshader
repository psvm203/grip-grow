shader_type spatial;
// 철권 기계의 무대. 해 질 녘의 바위산 아래 금 간 바닥이 달아오른다. 어두워야 불꽃과 번개가 돋보인다.
render_mode unshaded, shadows_disabled;

// 1이면 바닥, 0이면 뒷벽의 풍경이다.
uniform float ground = 0.0;
// 번개가 치거나 세게 맞으면 잠깐 flash_color로 물든다.
uniform float flash = 0.0;
uniform vec3 flash_color : source_color = vec3(0.62, 0.78, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float hills(float x) {
	return noise(vec2(x, 0.5)) * 0.6 + noise(vec2(x * 2.3, 4.5)) * 0.28 + noise(vec2(x * 6.1, 9.5)) * 0.12;
}

// 갈라진 돌바닥: 가까운 두 돌의 거리 차이가 작은 곳이 금이다.
float crack(vec2 p) {
	vec2 cell = floor(p);
	float first = 9.0;
	float second = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 at = cell + vec2(float(x), float(y));
			float d = distance(p, at + 0.15 + 0.7 * vec2(hash(at), hash(at + 7.7)));
			if (d < first) {
				second = first;
				first = d;
			} else {
				second = min(second, d);
			}
		}
	}
	return second - first;
}

vec3 paint(float r, float g, float b) {
	return pow(vec3(r, g, b) / 255.0, vec3(2.2));
}

void fragment() {
	vec3 color;
	if (ground > 0.5) {
		vec2 p = UV * vec2(9.0, 4.2);
		float gap = crack(p + (noise(p * 2.0) - 0.5) * 0.35);
		color = mix(paint(110.0, 98.0, 142.0), paint(142.0, 126.0, 170.0), noise(p * 3.0));
		float heat = 0.55 + 0.45 * sin(TIME * 1.6 + noise(p) * 9.0);
		float lit = smoothstep(0.35, 0.75, noise(p * 0.55 + 3.0));
		color = mix(color, paint(70.0, 58.0, 96.0), smoothstep(0.13, 0.05, gap));
		color = mix(color, mix(paint(255.0, 96.0, 84.0), paint(255.0, 190.0, 110.0), heat), smoothstep(0.065, 0.02, gap) * lit);
	} else {
		float up = 1.0 - UV.y;
		float cloud = noise(vec2(UV.x * 3.0 + TIME * 0.03, up * 6.0)) * 0.6 + noise(vec2(UV.x * 8.0 - TIME * 0.05, up * 14.0)) * 0.4;
		color = mix(paint(232.0, 168.0, 190.0), paint(92.0, 84.0, 142.0), smoothstep(0.2, 0.85, up + (cloud - 0.5) * 0.3));
		color = mix(color, paint(150.0, 138.0, 190.0), smoothstep(0.55, 0.8, cloud) * 0.45);
		float far_hill = 0.2 + hills(UV.x * 3.2 + 2.0) * 0.34;
		// 잡음의 격자가 네모나게 보이지 않게 비스듬히 돌린다.
		vec2 tilted = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * UV;
		vec3 snow = mix(paint(150.0, 132.0, 184.0), paint(236.0, 228.0, 246.0), smoothstep(far_hill - 0.11, far_hill - 0.02, up + (noise(tilted * 24.0) * 0.6 + noise(tilted * 61.0) * 0.4 - 0.5) * 0.16));
		color = mix(color, snow, smoothstep(0.004, -0.004, up - far_hill));
		float rock = 0.1 + hills(UV.x * 5.0 + 11.0) * 0.26 + 0.16 * smoothstep(0.25, 0.0, min(UV.x, 1.0 - UV.x));
		color = mix(color, mix(paint(255.0, 138.0, 110.0), paint(86.0, 70.0, 116.0), smoothstep(0.02, 0.2, up)), smoothstep(0.004, -0.004, up - rock));
	}
	ALBEDO = mix(color, flash_color, flash * 0.42);
}
