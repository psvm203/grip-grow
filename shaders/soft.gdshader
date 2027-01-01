shader_type spatial;
// 모든 모델이 함께 쓰는 재질. 정점 색을 그대로 쓰고, 알파가 1이면 보송한 천, 0.5면 매끈하고 은은한 비닐(인형), 0이면 반짝이는 플라스틱이 된다.
render_mode diffuse_burley, specular_schlick_ggx;

uniform float fuzz : hint_range(0.0, 1.0) = 0.6;
uniform float grain : hint_range(0.0, 1.0) = 0.5;
instance uniform vec4 tint : source_color = vec4(1.0);
instance uniform float glow = 0.0;
// 색상환에서 돌리는 정도(1이 한 바퀴). 같은 모델을 다른 색으로 보여 줄 때 쓴다.
instance uniform float hue = 0.0;
// 1이면 옷 색(파랑~분홍)만 돌리고 피부, 머리카락, 볼의 색은 그대로 둔다.
instance uniform float clothes_only = 0.0;
// 1이면 반짝이 인형. 금빛으로 바뀌고 빛줄기와 별빛이 지나간다.
instance uniform float shiny = 0.0;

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
	float cloth = smoothstep(0.55, 0.95, COLOR.a);
	float vinyl = smoothstep(0.1, 0.4, COLOR.a) - cloth;
	vec3 base = paint * tint.rgb;
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float detail = noise(local_position * 70.0) * 0.6 + noise(local_position * 160.0) * 0.4;
	base *= 1.0 + (detail - 0.5) * 0.22 * grain * cloth;
	// 짧은 털의 결. 멀어서 결이 화소보다 작아지면 자글거리지 않게 지운다.
	vec3 step_x = dFdx(VERTEX);
	vec3 step_y = dFdy(VERTEX);
	vec3 print = fwidth(local_position) * 110.0;
	float near = 1.0 - smoothstep(0.35, 1.3, max(print.x, max(print.y, print.z)));
	float size = length(step_x) / max(0.000001, length(dFdx(local_position)));
	float nap = detail * size * 0.0034 * grain * cloth * near;
	vec3 across = cross(step_y, NORMAL);
	vec3 along = cross(NORMAL, step_x);
	float area = dot(step_x, across);
	NORMAL = normalize(abs(area) * NORMAL - sign(area) * (dFdx(nap) * across + dFdy(nap) * along));
	// 가장자리의 보송한 털. 위쪽 가장자리가 더 환해 뒤에서 빛이 드는 듯하다.
	float rim = pow(1.0 - facing, 2.6) * fuzz * cloth * mix(0.4, 1.1, smoothstep(-0.5, 0.6, NORMAL.y));
	// 비닐은 가장자리로 갈수록 색이 짙고 따뜻해져 속이 비치는 듯하다.
	base = mix(base, base * mix(vec3(1.0), sqrt(max(base, vec3(0.0))), 0.35), vinyl * pow(1.0 - facing, 2.0));
	ROUGHNESS = mix(mix(0.22, 0.52, vinyl), 0.92, cloth);
	SPECULAR = mix(mix(0.6, 0.38, vinyl), 0.15, cloth);
	vec3 sheen = vec3(0.0);
	if (shiny > 0.5) {
		// 어두운 눈과 입은 알아볼 수 있게 남기고 밝은 곳만 금빛으로 바꾼다.
		float light = dot(base, vec3(0.3, 0.59, 0.11));
		base = mix(base, mix(vec3(0.3, 0.09, 0.01), vec3(1.0, 0.56, 0.07), smoothstep(0.025, 0.28, light)), 0.88);
		float sweep = fract((local_position.y + local_position.x * 0.5) * 0.7 - TIME * 0.45);
		vec3 cell = floor(local_position * 24.0);
		float glint = step(0.9, hash(cell)) * pow(max(0.0, sin(TIME * 2.6 + hash(cell + 5.0) * 6.283)), 10.0);
		vec3 pearl = 0.5 + 0.5 * cos(6.283 * (facing * 1.1 + local_position.y * 0.5 + vec3(0.0, 0.33, 0.67)));
		sheen = vec3(1.0, 0.93, 0.7) * (smoothstep(0.0, 0.05, sweep) * smoothstep(0.15, 0.07, sweep) * 0.35 + glint * 0.9);
		sheen += pearl * pow(1.0 - facing, 2.2) * 0.3 + base * 0.1;
		ROUGHNESS = 0.3;
		SPECULAR = 0.7;
	}
	ALBEDO = mix(base, mix(base, vec3(1.0), 0.65), rim * (1.0 - shiny * 0.7));
	BACKLIGHT = base * (0.12 * cloth + 0.2 * vinyl);
	EMISSION = base * glow + base * rim * 0.10 + sheen;
}
