shader_type spatial;
// 모든 모델이 함께 쓰는 재질. 정점 색을 그대로 쓰고, 알파가 1이면 보송한 천, 0이면 반짝이는 플라스틱이 된다.
render_mode diffuse_burley, specular_schlick_ggx;

uniform float fuzz : hint_range(0.0, 1.0) = 0.6;
uniform float grain : hint_range(0.0, 1.0) = 0.5;
instance uniform vec4 tint : source_color = vec4(1.0);
instance uniform float glow = 0.0;

varying vec3 local_position;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	local_position = VERTEX;
}

void fragment() {
	float cloth = COLOR.a;
	vec3 base = COLOR.rgb * tint.rgb;
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float detail = noise(local_position * 70.0) * 0.6 + noise(local_position * 160.0) * 0.4;
	base *= 1.0 + (detail - 0.5) * 0.22 * grain * cloth;
	// 가장자리의 보송한 털
	float rim = pow(1.0 - facing, 2.6) * fuzz * cloth;
	ALBEDO = mix(base, mix(base, vec3(1.0), 0.65), rim);
	ROUGHNESS = mix(0.22, 0.92, cloth);
	SPECULAR = mix(0.6, 0.15, cloth);
	BACKLIGHT = base * 0.12 * cloth;
	EMISSION = base * glow + base * rim * 0.10;
}
