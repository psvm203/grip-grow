shader_type spatial;
// 귀한 인형 뒤에서 도는 빛줄기.
render_mode unshaded, blend_add, shadows_disabled, fog_disabled, cull_disabled;

uniform vec4 color : source_color = vec4(1.0, 0.85, 0.4, 1.0);
uniform float power = 1.0;
uniform float rainbow = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float far = length(p);
	float angle = atan(p.y, p.x);
	float beam = smoothstep(0.15, 0.85, 0.5 + 0.5 * sin(angle * 9.0 + TIME * 1.6)) * 0.7 + smoothstep(0.4, 0.9, 0.5 + 0.5 * sin(angle * 5.0 - TIME * 1.1)) * 0.5;
	float fade = smoothstep(1.0, 0.25, far);
	vec3 tone = mix(color.rgb, 0.55 + 0.45 * cos(6.283 * (angle / 6.283 + TIME * 0.3 + vec3(0.0, 0.33, 0.67))), rainbow);
	ALBEDO = tone * (beam * fade * 0.75 + smoothstep(0.6, 0.0, far) * 0.4) * power;
}
