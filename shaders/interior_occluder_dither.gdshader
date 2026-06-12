shader_type spatial;
render_mode cull_back, depth_draw_opaque;

global uniform float cut_enabled;
global uniform vec3 cut_player_pos;
global uniform vec3 cut_camera_forward;

uniform vec4 albedo_color : source_color = vec4(0.42, 0.40, 0.34, 1.0);
uniform float fade_radius = 0.92;
uniform float fade_depth = 2.15;
uniform float max_dither = 0.68;
uniform vec3 edge_color = vec3(0.72, 0.80, 0.70);

varying vec3 world_pos;
varying vec3 world_normal;


void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}


float bayer4(vec2 pixel) {
	vec2 p = mod(floor(pixel), 4.0);
	float v = 0.0;

	if (p.y < 0.5) {
		if (p.x < 0.5) {
			v = 0.0;
		} else if (p.x < 1.5) {
			v = 8.0;
		} else if (p.x < 2.5) {
			v = 2.0;
		} else {
			v = 10.0;
		}
	} else if (p.y < 1.5) {
		if (p.x < 0.5) {
			v = 12.0;
		} else if (p.x < 1.5) {
			v = 4.0;
		} else if (p.x < 2.5) {
			v = 14.0;
		} else {
			v = 6.0;
		}
	} else if (p.y < 2.5) {
		if (p.x < 0.5) {
			v = 3.0;
		} else if (p.x < 1.5) {
			v = 11.0;
		} else if (p.x < 2.5) {
			v = 1.0;
		} else {
			v = 9.0;
		}
	} else {
		if (p.x < 0.5) {
			v = 15.0;
		} else if (p.x < 1.5) {
			v = 7.0;
		} else if (p.x < 2.5) {
			v = 13.0;
		} else {
			v = 5.0;
		}
	}

	return (v + 0.5) / 16.0;
}


void fragment() {
	vec3 camera_forward = normalize(cut_camera_forward);
	vec3 to_player = cut_player_pos - world_pos;
	float depth_to_player = dot(to_player, camera_forward);
	vec3 lateral_to_player = to_player - camera_forward * depth_to_player;
	float lateral_distance = length(lateral_to_player);

	float player_behind = smoothstep(0.05, fade_depth, depth_to_player);
	float near_player_screen_area = 1.0 - smoothstep(fade_radius * 0.52, fade_radius, lateral_distance);
	float occlusion = player_behind * near_player_screen_area * step(0.5, cut_enabled);

	vec3 view_direction = normalize(-camera_forward);
	float fresnel = pow(1.0 - clamp(abs(dot(normalize(world_normal), view_direction)), 0.0, 1.0), 2.0);
	float edge_keep = smoothstep(0.16, 0.62, fresnel);
	float dither_amount = occlusion * max_dither * (1.0 - edge_keep * 0.72);

	if (bayer4(FRAGCOORD.xy) < dither_amount) {
		discard;
	}

	ALBEDO = albedo_color.rgb;
	ROUGHNESS = 0.84;
	METALLIC = 0.0;
	EMISSION = vec3(0.0);
}
