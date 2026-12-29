shader_type spatial;
// Kenney 모델의 진한 색을 가게와 어울리는 파스텔로 바꾼다.
uniform sampler2D colormap : source_color, filter_linear_mipmap;
uniform float soften : hint_range(0.0, 1.0) = 0.5;
uniform vec3 mood : source_color = vec3(1.0, 0.93, 0.95);

void fragment() {
	vec3 c = texture(colormap, UV).rgb;
	float gray = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(vec3(gray), c, 0.85);
	ALBEDO = mix(c, mood, soften);
	ROUGHNESS = 0.9;
	SPECULAR = 0.15;
}
