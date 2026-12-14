shader_type spatial;
// Procedural ground: wet sand at the waterline, dry sand and pebbles on the beach,
// forest floor higher up, bare rock on steep slopes.

uniform vec3 wet_sand : source_color = vec3(0.30, 0.26, 0.20);
uniform vec3 dry_sand : source_color = vec3(0.66, 0.58, 0.44);
uniform vec3 pebble_dark : source_color = vec3(0.32, 0.31, 0.30);
uniform vec3 pebble_light : source_color = vec3(0.62, 0.60, 0.56);
uniform vec3 forest_floor : source_color = vec3(0.17, 0.22, 0.10);
uniform vec3 rock_color : source_color = vec3(0.35, 0.34, 0.33);
uniform vec3 island_grass : source_color = vec3(0.24, 0.50, 0.15);
uniform vec2 island_center = vec2(8.0, -50.0);

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float value = 0.0;
	float amplitude = 0.5;
	for (int i = 0; i < 4; i++) {
		value += amplitude * value_noise(p);
		p = p * 2.03 + vec2(17.1, 9.2);
		amplitude *= 0.5;
	}
	return value;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 p = v_world_pos.xz;
	float h = v_world_pos.y;
	float slope = 1.0 - clamp(v_world_normal.y, 0.0, 1.0);

	float large = fbm(p * 0.35);
	float mid = fbm(p * 2.5);

	float wet = 1.0 - smoothstep(0.0, 0.18, h + (large - 0.5) * 0.1);
	float forest = smoothstep(0.9, 1.6, h + (large - 0.5) * 0.8);
	float pebble_mask = smoothstep(0.5, 0.72, value_noise(p * 7.0 + 3.0));

	vec3 sand = mix(dry_sand * 0.85, dry_sand, mid);
	vec3 pebbles = mix(pebble_dark, pebble_light, value_noise(p * 9.0));
	vec3 ground = mix(sand, pebbles, pebble_mask * 0.9);

	vec3 color = mix(ground, wet_sand * (0.8 + 0.4 * mid), wet);
	color *= mix(0.6, 1.0, smoothstep(-0.6, 0.0, h));
	color = mix(color, forest_floor * (0.7 + 0.6 * mid), forest);
	float grass = (1.0 - smoothstep(3.2, 6.0, distance(p, island_center))) * smoothstep(0.02, 0.3, h);
	color = mix(color, island_grass * (0.75 + 0.5 * mid), grass);
	color = mix(color, rock_color * (0.8 + 0.4 * mid), smoothstep(0.35, 0.6, slope));

	ALBEDO = color;
	ROUGHNESS = mix(0.95, 0.55, wet);
	METALLIC = 0.0;
}
