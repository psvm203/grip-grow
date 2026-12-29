shader_type spatial;
// 모든 모델이 함께 쓰는 재질. 정점 색을 그대로 쓰고, 알파가 1이면 보송한 천, 0이면 반짝이는 플라스틱이 된다.
render_mode diffuse_burley, specular_schlick_ggx;

uniform float fuzz : hint_range(0.0, 1.0) = 0.6;
uniform float grain : hint_range(0.0, 1.0) = 0.5;
instance uniform vec4 tint : source_color = vec4(1.0);
instance uniform float glow = 0.0;
// 색상환에서 돌리는 정도(1이 한 바퀴). 같은 모델을 다른 색으로 보여 줄 때 쓴다.
instance uniform float hue = 0.0;
// 1이면 옷 색(파랑~분홍)만 돌리고 피부, 머리카락, 볼의 색은 그대로 둔다.
instance uniform float clothes_only = 0.0;

varying vec3 local_position;
varying vec3 paint;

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

vec3 turn_hue(vec3 color, float turn, bool clothes) {
	float high = max(color.r, max(color.g, color.b));
	float gap = high - min(color.r, min(color.g, color.b));
	if (gap < 0.0001) {
		return color;
	}
	float now = high == color.r ? (color.g - color.b) / gap : high == color.g ? 2.0 + (color.b - color.r) / gap : 4.0 + (color.r - color.g) / gap;
	float place = fract(now / 6.0);
	if (clothes && (place < 0.45 || place > 0.968)) {
		return color;
	}
	vec3 wheel = clamp(abs(mod(now + turn * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
	return high - gap + gap * wheel;
}

void vertex() {
	local_position = VERTEX;
	paint = hue == 0.0 ? COLOR.rgb : turn_hue(COLOR.rgb, hue, clothes_only > 0.5);
}

void fragment() {
	float cloth = COLOR.a;
	vec3 base = paint * tint.rgb;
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
