shader_type spatial;
// 컨베이어 벨트. UV의 y 방향으로 화살 무늬가 흘러간다.
uniform float speed = 1.0;
uniform float length_m = 1.0;
uniform vec3 base : source_color = vec3(0.62, 0.58, 0.74);
uniform vec3 mark : source_color = vec3(0.95, 0.82, 0.90);

void fragment() {
	float along = UV.y * length_m * 1.6 - TIME * speed * 1.6 + abs(UV.x - 0.5) * 1.1;
	float stripe = smoothstep(0.30, 0.34, fract(along)) * smoothstep(0.62, 0.58, fract(along));
	stripe *= step(0.16, UV.x) * step(UV.x, 0.84);
	ALBEDO = mix(base, mark, stripe * 0.75);
	ROUGHNESS = 0.7;
}
