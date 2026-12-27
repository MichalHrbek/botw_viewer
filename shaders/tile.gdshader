shader_type spatial;

uniform sampler2D height_data : filter_nearest, repeat_disable;
uniform sampler2D splat_map : filter_nearest, repeat_disable;
uniform sampler2DArray terrain_textures : source_color, filter_linear_mipmap, repeat_enable;

uniform vec2 uv_scales[256];
uniform float uv_tiling = 32.0;

uniform float tile_size = 1.0;
uniform float height_scale = 1.0;
uniform float triplanar_sharpness = 4.0;

varying vec3 world_pos;
varying vec3 world_normal;


void vertex() {
	float texel = 1.0 / 255.0;
	float grid_spacing = tile_size / 255.0;
	
	float h_l = texture(height_data, clamp(UV - vec2(texel, 0.0), 0.0, 1.0)).r * height_scale;
	float h_r = texture(height_data, clamp(UV + vec2(texel, 0.0), 0.0, 1.0)).r * height_scale;
	float h_d = texture(height_data, clamp(UV - vec2(0.0, texel), 0.0, 1.0)).r * height_scale;
	float h_u = texture(height_data, clamp(UV + vec2(0.0, texel), 0.0, 1.0)).r * height_scale;
	
	float height = texture(height_data, clamp(UV, 0.0, 1.0)).r * height_scale;
	
	VERTEX = vec3(VERTEX.x * tile_size, height, VERTEX.z * tile_size);
	NORMAL = normalize(vec3(h_l - h_r, 2.0 * grid_spacing, h_d - h_u));
	
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = NORMAL;
}

vec3 sample_triplanar(int mat_idx, vec3 pos, vec3 weights) {
	vec2 scale = uv_scales[mat_idx] * uv_tiling;
	float layer = float(mat_idx);
	
	vec3 col_x = texture(terrain_textures, vec3(pos.zy * scale, layer)).rgb;
	vec3 col_y = texture(terrain_textures, vec3(pos.xz * scale, layer)).rgb;
	vec3 col_z = texture(terrain_textures, vec3(pos.xy * scale, layer)).rgb;
	
	return col_x * weights.x + col_y * weights.y + col_z * weights.z;
}

vec3 sample_splat_corner(ivec2 coord, vec3 pos, vec3 weights) {
	coord = clamp(coord, ivec2(0), ivec2(255));
	
	vec4 data = texelFetch(splat_map, coord, 0);
	int mat_idx_1 = int(data.r * 255.0 + 0.5);
	int mat_idx_2 = int(data.g * 255.0 + 0.5);
	float blend   = data.b;
	
	vec3 col_1 = sample_triplanar(mat_idx_1, pos, weights);
	vec3 col_2 = sample_triplanar(mat_idx_2, pos, weights);
	
	return mix(col_1, col_2, blend);
}

void fragment() {
	vec3 blend_weights = abs(normalize(world_normal));
	blend_weights = pow(blend_weights, vec3(triplanar_sharpness));
	blend_weights /= max(blend_weights.x + blend_weights.y + blend_weights.z, 0.0001);
	
	vec2 grid_pos = UV * 255.0;
	ivec2 base = ivec2(floor(grid_pos));
	vec2 f = fract(grid_pos);
	
	vec3 c00 = sample_splat_corner(base + ivec2(0, 0), world_pos, blend_weights);
	vec3 c10 = sample_splat_corner(base + ivec2(1, 0), world_pos, blend_weights);
	vec3 c01 = sample_splat_corner(base + ivec2(0, 1), world_pos, blend_weights);
	vec3 c11 = sample_splat_corner(base + ivec2(1, 1), world_pos, blend_weights);
	
	vec3 bottom = mix(c00, c10, f.x);
	vec3 top = mix(c01, c11, f.x);
	ALBEDO = mix(bottom, top, f.y);
}
