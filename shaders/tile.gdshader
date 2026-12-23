shader_type spatial;

uniform sampler2D splat_map : filter_nearest, repeat_disable;

uniform sampler2DArray terrain_textures : source_color, filter_linear_mipmap, repeat_enable;

uniform vec2 uv_scales[256];
uniform float uv_tiling = 1.0;

vec3 sample_splat_corner(ivec2 coord, vec2 tiled_uv) {
	coord = clamp(coord, ivec2(0), ivec2(255));
	
	vec4 data = texelFetch(splat_map, coord, 0);
	int mat_idx_1 = int(data.r * 255.0 + 0.5);
	int mat_idx_2 = int(data.g * 255.0 + 0.5);
	float blend   = data.b;
	
	vec2 uv_1 = tiled_uv * uv_scales[mat_idx_1];
	vec2 uv_2 = tiled_uv * uv_scales[mat_idx_2];
	
	vec3 col_1 = texture(terrain_textures, vec3(uv_1, float(mat_idx_1))).rgb;
	vec3 col_2 = texture(terrain_textures, vec3(uv_2, float(mat_idx_2))).rgb;
	
	return mix(col_1, col_2, blend);
}

void fragment() {
	vec2 grid_pos = UV * 255.0;
	ivec2 base = ivec2(floor(grid_pos));
	vec2 f = fract(grid_pos);
	
	vec2 tiled_uv = UV * uv_tiling;
	
	vec3 c00 = sample_splat_corner(base + ivec2(0, 0), tiled_uv);
	vec3 c10 = sample_splat_corner(base + ivec2(1, 0), tiled_uv);
	vec3 c01 = sample_splat_corner(base + ivec2(0, 1), tiled_uv);
	vec3 c11 = sample_splat_corner(base + ivec2(1, 1), tiled_uv);
	
	vec3 bottom = mix(c00, c10, f.x);
	vec3 top    = mix(c01, c11, f.x);
	ALBEDO = mix(bottom, top, f.y);
}
