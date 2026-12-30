shader_type canvas_item;
// 피버 타임 동안 화면 가장자리에 흐르는 무지갯빛.
uniform float power : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 p = abs(UV - 0.5) * 2.0;
	float edge = max(pow(p.x, 13.0), pow(p.y, 10.0));
	float around = atan(UV.y - 0.5, UV.x - 0.5) / 6.283;
	vec3 color = 0.6 + 0.4 * cos(6.283 * (around * 2.0 - TIME * 0.35 + vec3(0.0, 0.33, 0.67)));
	COLOR = vec4(color, edge * power * (0.5 + 0.08 * sin(TIME * 6.0)));
}
