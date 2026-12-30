shader_type spatial;
// 기계 앞 기둥의 피버 타임 불빛. 뽑은 만큼 아래에서 차오르고, 피버 타임에는 무지개가 흐르며 줄어든다.
render_mode unshaded, shadows_disabled;

uniform float fill : hint_range(0.0, 1.0) = 0.0;
uniform float fever : hint_range(0.0, 1.0) = 0.0;
// 막 채워졌을 때 1이 되었다가 사라지는 반짝임
uniform float flash = 0.0;
uniform float height = 1.4;

varying float place;

vec3 rainbow(float t) {
	return 0.5 + 0.5 * cos(6.283 * (t + vec3(0.0, 0.33, 0.67)));
}

void vertex() {
	place = VERTEX.y / height + 0.5;
}

void fragment() {
	float edge = fwidth(place);
	float lit = 1.0 - smoothstep(fill - edge, fill + edge, place);
	vec3 calm = mix(vec3(1.0, 0.1, 0.34), vec3(1.0, 0.5, 0.03), place);
	vec3 wild = rainbow(place * 1.5 - TIME * 1.4) * 0.8 + 0.25;
	float wave = 0.85 + 0.15 * sin(place * 18.0 - TIME * 5.0);
	vec3 on = mix(calm * wave, wild, fever) * (1.15 + flash * 1.1);
	// 차오르는 끝은 하얗게 빛난다.
	on += vec3(1.0, 0.9, 0.8) * 0.8 * smoothstep(0.035, 0.0, fill - place) * step(0.004, fill);
	vec3 off = vec3(0.4, 0.32, 0.5);
	float side = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = mix(off * (0.7 + 0.3 * side), on, lit);
}
