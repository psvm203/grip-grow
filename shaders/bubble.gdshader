shader_type spatial;
// 말풍선: 둥근 네모와 아래쪽 꼬리. 늘 화면을 바라본다.
render_mode unshaded, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 paper : source_color = vec4(1.0);
uniform vec4 line : source_color = vec4(0.36, 0.29, 0.41, 1.0);
// 판 전체와 말풍선 몸통의 크기(미터)
uniform vec2 board = vec2(1.0);
uniform vec2 body = vec2(0.8, 0.4);

float round_box(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float tail(vec2 p) {
	// 아래로 좁아지는 세모
	vec2 q = vec2(abs(p.x), p.y);
	return max(dot(q, normalize(vec2(2.0, -1.0))), q.y - 0.12);
}

void vertex() {
	mat4 face = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * face * mat4(length(MODEL_MATRIX[0].xyz));
	MODELVIEW_MATRIX[3] = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
}

void fragment() {
	vec2 p = (vec2(UV.x, 1.0 - UV.y) - 0.5) * board;
	float far = min(round_box(p, body * 0.5, 0.09), tail(p - vec2(-0.12, -body.y * 0.5 - 0.1)));
	float soft = fwidth(far);
	ALBEDO = mix(paper.rgb, line.rgb, smoothstep(-0.018 - soft, -0.018 + soft, far));
	ALPHA = 1.0 - smoothstep(-soft, soft, far);
}
