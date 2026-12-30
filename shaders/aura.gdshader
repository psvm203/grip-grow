shader_type spatial;
// 귀한 인형의 뒤에서 등급 색으로 은은하게 빛나는 후광. 늘 화면을 향한다.
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled;

instance uniform vec4 color : source_color = vec4(1.0);

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
}

void fragment() {
	vec2 at = UV - 0.5;
	float far = length(at) * 2.0;
	float ray = 0.5 + 0.5 * sin(atan(at.y, at.x) * 7.0 + TIME * 0.9);
	float beat = 0.86 + 0.14 * sin(TIME * 2.4);
	ALBEDO = mix(color.rgb, vec3(1.0), 0.45 * smoothstep(0.75, 0.2, far));
	ALPHA = color.a * beat * smoothstep(1.0, 0.45, far + (1.0 - ray) * 0.22);
}
