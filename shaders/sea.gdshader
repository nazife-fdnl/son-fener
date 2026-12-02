shader_type canvas_item;

// Animated stormy sea, drawn under everything.
uniform vec2 size = vec2(1280.0, 720.0);
uniform float storm = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
	           mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec2 p = UV * size;
	float t = TIME * (1.0 + storm * 0.6);
	float n = noise(p * 0.012 + vec2(t * 0.15, t * 0.05)) * 0.6
	        + noise(p * 0.035 - vec2(t * 0.25, -t * 0.1)) * 0.3
	        + noise(p * 0.09 + vec2(t * 0.4, t * 0.2)) * 0.1;
	float w = sin(p.x * 0.018 + p.y * 0.006 + t * 0.9 + n * 6.0) * 0.5 + 0.5;
	float crest = smoothstep(0.86 - storm * 0.08, 0.98, w * (0.6 + n * 0.6));
	vec3 deep = vec3(0.04, 0.11, 0.17);
	vec3 shallow = vec3(0.08, 0.22, 0.29);
	vec3 c = mix(deep, shallow, n * 0.8 + UV.y * 0.25);
	c += crest * vec3(0.18, 0.26, 0.30);
	COLOR = vec4(c, 1.0);
}
