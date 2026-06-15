shader_type spatial;
render_mode cull_back, depth_draw_opaque;

global uniform float cut_enabled;
global uniform vec3 cut_player_pos;
global uniform vec3 cut_camera_forward;
global uniform float cut_floor_y;

uniform vec4 albedo_color : source_color = vec4(0.28, 0.34, 0.32, 1.0);
uniform float baseboard_height = 0.18;
uniform float local_wall_bottom = -1.075;
uniform float front_cut_margin = -0.12;

varying vec3 world_pos;
varying float local_y;


void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	local_y = VERTEX.y;
}


void fragment() {
	vec3 camera_forward = normalize(cut_camera_forward);
	bool keep_baseboard = local_y <= local_wall_bottom + baseboard_height;
	float camera_side = dot(world_pos - cut_player_pos, camera_forward);

	if (cut_enabled > 0.5 && !keep_baseboard) {
		if (camera_side < front_cut_margin) {
			discard;
		}
	}

	ALBEDO = albedo_color.rgb;
	ROUGHNESS = 0.84;
	METALLIC = 0.0;
}
