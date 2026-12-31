shader_type spatial;
// 제트부츠의 파란 불꽃. 원뿔(높이 1, 가운데가 원점)의 넓은 위쪽에서 뾰족한 아래쪽으로 뿜는다. 밝은 바닥에서도 보이게 더하지 않고 덮어 그린다.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

instance uniform float power : hint_range(0.0, 1.0) = 1.0;
instance uniform float seed = 0.0;
varying float down;

void vertex() {
	down = 0.5 - VERTEX.y;
	float time = TIME + seed;
	VERTEX.xz *= 1.0 + 0.28 * down * sin(time * 47.0 + down * 9.0);
	VERTEX.x += 0.02 * down * sin(time * 29.0);
	VERTEX.y = 0.5 - down * (0.86 + 0.14 * sin(time * 61.0));
}

void fragment() {
	float facing = abs(dot(normalize(NORMAL), VIEW));
	float core = smoothstep(0.62, 1.0, facing) * (1.0 - smoothstep(0.0, 0.5, down));
	vec3 color = mix(vec3(0.0, 0.16, 0.95), vec3(0.04, 0.42, 1.0), smoothstep(0.1, 0.8, facing));
	ALBEDO = mix(color, vec3(0.86, 0.97, 1.0), core);
	ALPHA = power * smoothstep(0.0, 0.45, facing) * (1.0 - smoothstep(0.45, 1.0, down)) * 0.95;
}
