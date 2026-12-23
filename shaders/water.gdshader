shader_type spatial;

uniform sampler2D water_data : filter_nearest, repeat_disable;
const float height_scale = 1.0;

const vec3 WATER_COLORS[8] = vec3[8](
	vec3(0.10, 0.45, 0.72), // 0: Water
	vec3(0.22, 0.68, 0.70), // 1: HotWater
	vec3(0.38, 0.16, 0.48), // 2: Poison
	vec3(0.95, 0.25, 0.02), // 3: Lava
	vec3(0.35, 0.65, 0.85), // 4: IceWater
	vec3(0.22, 0.17, 0.12), // 5: Mud / Bog
	vec3(0.45, 0.82, 0.90), // 6: Clear01
	vec3(0.05, 0.22, 0.50)  // 7: Sea / Ocean
);

varying float normalized_height;

void vertex() {
	ivec2 coord = clamp(ivec2(round(UV * 63.0)), ivec2(0), ivec2(63));
	vec4 data = texelFetch(water_data, coord, 0);
	
	VERTEX.y = data.r * height_scale;
	
	normalized_height = data.r;
}

void fragment() {
	ivec2 coord = clamp(ivec2(round(UV * 63.0)), ivec2(0), ivec2(63));
	vec4 data = texelFetch(water_data, coord, 0);
	
	int packed_a = int(round(data.a * 65535.0));
	int mat_idx = (packed_a >> 8) & 0xFF;
	
	ALBEDO = WATER_COLORS[mat_idx];
	//ALBEDO = vec3(float(mat_idx) / 7.0);
	//ALBEDO = mix(low_color.rgb, high_color.rgb, normalized_height);
}
