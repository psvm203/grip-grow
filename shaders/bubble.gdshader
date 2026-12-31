shader_type spatial;
// 말풍선: 둥근 네모와 아래쪽 꼬리. 늘 화면을 바라본다.
render_mode unshaded, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 paper : source_color = vec4(1.0);
uniform vec4 line : source_color = vec4(0.36, 0.29, 0.41, 1.0);
// 판 전체와 말풍선 몸통의 크기(미터)
uniform vec2 board = vec2(1.0);
uniform vec2 body = vec2(0.8, 0.4);
// 꼬리가 시작하는 곳의 가로 위치와 꼬리 끝의 위치. 말풍선이 옆으로 비켜나도 끝은 말하는 이를 가리킨다.
uniform float tail_root = -0.12;
uniform vec2 tail_tip = vec2(-0.12, -0.3);

float round_box(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float triangle(vec2 p, vec2 a, vec2 b, vec2 c) {
	vec2 ab = b - a;
	vec2 bc = c - b;
	vec2 ca = a - c;
	vec2 pa = p - a;
	vec2 pb = p - b;
	vec2 pc = p - c;
	vec2 qa = pa - ab * clamp(dot(pa, ab) / dot(ab, ab), 0.0, 1.0);
	vec2 qb = pb - bc * clamp(dot(pb, bc) / dot(bc, bc), 0.0, 1.0);
	vec2 qc = pc - ca * clamp(dot(pc, ca) / dot(ca, ca), 0.0, 1.0);
	float s = sign(ab.x * ca.y - ab.y * ca.x);
	vec2 d = min(min(vec2(dot(qa, qa), s * (pa.x * ab.y - pa.y * ab.x)), vec2(dot(qb, qb), s * (pb.x * bc.y - pb.y * bc.x))), vec2(dot(qc, qc), s * (pc.x * ca.y - pc.y * ca.x)));
	return -sqrt(d.x) * sign(d.y);
}

void vertex() {
	mat4 face = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * face * mat4(length(MODEL_MATRIX[0].xyz));
	MODELVIEW_MATRIX[3] = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
}

void fragment() {
	vec2 p = (vec2(UV.x, 1.0 - UV.y) - 0.5) * board;
	float under = -body.y * 0.5 + 0.03;
	float far = min(round_box(p, body * 0.5, 0.09), triangle(p, vec2(tail_root - 0.07, under), vec2(tail_root + 0.07, under), tail_tip));
	float soft = fwidth(far);
	ALBEDO = mix(paper.rgb, line.rgb, smoothstep(-0.018 - soft, -0.018 + soft, far));
	ALPHA = 1.0 - smoothstep(-soft, soft, far);
}
