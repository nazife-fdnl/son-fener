shader_type canvas_item;

// Full-screen night overlay. Everything is dark except:
// the lighthouse beam, the lighthouse halo, ship lanterns, flash and lightning.
uniform vec2 size = vec2(1280.0, 720.0);
uniform vec2 lamp_pos = vec2(640.0, 620.0);
uniform float beam_angle = -1.5708;
uniform float beam_half = 0.17;
uniform float beam_len = 950.0;
uniform float flash = 0.0;
uniform float lightning = 0.0;
uniform float fog = 0.0;
uniform int ship_count = 0;
uniform vec2 ship_lights[32];

void fragment() {
	vec2 p = UV * size;
	vec2 d = p - lamp_pos;
	float dist = length(d);
	vec2 dir = vec2(cos(beam_angle), sin(beam_angle));
	float ang = acos(clamp(dot(d / max(dist, 0.001), dir), -1.0, 1.0));
	// the cone gets slightly softer with distance
	float soft = beam_half * (0.45 + 0.15 * dist / beam_len);
	float cone = 1.0 - smoothstep(soft, beam_half, ang);
	cone *= 1.0 - smoothstep(beam_len * 0.55, beam_len, dist);

	float halo = (1.0 - smoothstep(30.0, 170.0, dist)) * 0.85;

	float lanterns = 0.0;
	for (int i = 0; i < 32; i++) {
		if (i >= ship_count) break;
		float l = 1.0 - smoothstep(6.0, 46.0, length(p - ship_lights[i]));
		lanterns = max(lanterns, l * 0.7);
	}

	float light = max(max(cone, halo), max(lanterns, max(flash, lightning * 0.65)));
	light = clamp(light, 0.0, 1.0);

	vec3 night = mix(vec3(0.0, 0.015, 0.04), vec3(0.07, 0.08, 0.10), fog);
	vec3 warm = vec3(1.0, 0.78, 0.38);
	float dark_a = mix(0.94, 0.965, fog) * (1.0 - light);
	float tint = cone * 0.24 + lanterns * 0.12;
	float a = dark_a + tint * (1.0 - dark_a);
	vec3 rgb = (night * dark_a + warm * tint * (1.0 - dark_a)) / max(a, 0.001);
	// fog makes the lit area milky
	rgb = mix(rgb, vec3(0.6, 0.65, 0.7), fog * cone * 0.35);
	a = mix(a, a + 0.12 * cone, fog);
	COLOR = vec4(rgb, clamp(a, 0.0, 1.0));
}
