shader_type particles;

uniform bool on_torus = false;
uniform float inner_radius : hint_range(0.001, 1000.0) = 0.5;
uniform float outer_radius : hint_range(0.001, 1000.0) = 1.0;

uniform float displacement : hint_range(-1.0, 1.0) = 0.2;

uniform float speed_a = 0.025;
uniform float speed_b = 0.05;

uniform vec3 color_a : source_color = vec3(1.0, 1.0, 0.0);
uniform vec3 color_b : source_color = vec3(0.0, 0.0, 1.0);

#define USE_FRACTAL_PATTERN_CURL
#define USE_STANDARD_FRACTAL_PATTERN_SETTINGS
#define SAMPLE_PATTERN_FUNCTION sample_square_blended_value_noise
#include "res://shader_library/square_blended_value_noise.gdshaderinc"
#include "res://shader_library/fractal_pattern.gdshaderinc"

void start() {
	Hasher h = hasher(RANDOM_SEED);
	h = hasher(h, uintBitsToFloat(NUMBER));
	vec4 v = hash_to_vec4(hash(h));
	USERDATA1.xy = v.xy;
	USERDATA1.z = mix(speed_a, speed_b, v.z);
	USERDATA1.w = 0.0;
	COLOR.rgb = mix(color_a, color_b, v.w);
	COLOR.a = 1.0;
}

void process() {
	FractalPatternSettings settings = standard_fractal_pattern_settings();
	vec2 uv = USERDATA1.xy;
	PatternSample sample = sample_fractal(settings, uv, TIME);
	float height = sample.v * displacement;
	
	if (on_torus) {
		vec2 major_circle = vec2(sin(TAU * uv.x), cos(TAU * uv.x));
		vec2 minor_circle = vec2(cos(TAU * uv.y), sin(TAU * uv.y));
		
		float r_major = (outer_radius + inner_radius) * 0.5;
		float r_minor = (outer_radius - inner_radius) * 0.5 + height;
		
		vec2 tube = minor_circle * r_minor;
		tube.x -= r_major;
		
		TRANSFORM[3].xz = major_circle * tube.x;
		TRANSFORM[3].y = tube.y;
	}
	else {
		TRANSFORM[3].xyz = vec3(uv.x * 2.0 - 1.0, height, uv.y * 2.0 - 1.0);
	}
	
	vec2 velocity = vec2(sample.dy, -sample.dx) * USERDATA1.z;
	if (settings.sliding) {
		velocity -= fractal_slide_velocity;
	}
	uv += velocity * DELTA;
	if (settings.tiling) {
		uv = fract(uv);
	}
	else {
		ACTIVE = all(bvec4(
				greaterThanEqual(uv, vec2(0.0)),
				lessThanEqual(uv, vec2(1.0))
		));
	}
	USERDATA1.xy = uv;

	float scale = 1.0;
	USERDATA1.w += DELTA;
	if (USERDATA1.w < 0.5) {
		scale = USERDATA1.w * 2.0;
	}
	else if (USERDATA1.z > LIFETIME - 0.5) {
		scale = (LIFETIME - USERDATA1.w) * 2.0;
	}
	TRANSFORM[0].x = scale;
	TRANSFORM[1].y = scale;
	TRANSFORM[2].z = scale;
}
