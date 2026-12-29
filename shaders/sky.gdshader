shader_type sky;
uniform vec3 top : source_color = vec3(0.6, 0.8, 1.0);
uniform vec3 horizon : source_color = vec3(1.0, 0.9, 0.95);
uniform vec3 bottom : source_color = vec3(0.95, 0.85, 0.9);
uniform float stars = 0.0;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

void sky() {
	float h = EYEDIR.y;
	vec3 c = h > 0.0 ? mix(horizon, top, pow(h, 0.55)) : mix(horizon, bottom, pow(-h, 0.4));
	if (stars > 0.0) {
		vec3 p = EYEDIR * 70.0;
		vec3 cell = floor(p);
		float show = step(0.985, hash(cell));
		c += vec3(1.0, 0.97, 0.9) * show * smoothstep(0.45, 0.05, length(fract(p) - 0.5)) * stars;
	}
	COLOR = c;
}
