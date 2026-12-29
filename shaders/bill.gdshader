shader_type spatial;
// 휘어지고 나풀거리는 지폐. pin에서 멀어질수록 아래로 말려 기계 출구나 손에 물린 것처럼 보인다.
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic;
uniform vec2 size = vec2(0.46, 0.24);
instance uniform float pin = 0.0;
instance uniform float bend = 0.0;
instance uniform float wave = 0.0;

void vertex() {
	float along = VERTEX.z - pin;
	float k = max(bend, 0.001);
	float angle = k * along;
	VERTEX = vec3(VERTEX.x, (cos(angle) - 1.0) / k + wave * along * sin(TIME * 11.0 + VERTEX.x * 9.0), sin(angle) / k);
	NORMAL = vec3(0.0, cos(angle), sin(angle));
}

void fragment() {
	// 모서리를 둥글게 자른다.
	vec2 corner = abs(UV - 0.5) * size - size * 0.5 + 0.02;
	if (length(max(corner, vec2(0.0))) > 0.02) {
		discard;
	}
	ALBEDO = texture(art, UV).rgb;
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
}
