shader_type canvas_item;
render_mode unshaded;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;

uniform float pixel_size = 1.0;
uniform float color_levels = 6.0;
uniform float dither_strength = 0.15;
uniform float wobble_amount = 0.0015;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float contrast = 1.0;
uniform float saturation = 1.0;

float bayer4x4(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int idx = y * 4 + x;
	if (idx == 0) return 0.0;
	if (idx == 1) return 8.0;
	if (idx == 2) return 2.0;
	if (idx == 3) return 10.0;
	if (idx == 4) return 12.0;
	if (idx == 5) return 4.0;
	if (idx == 6) return 14.0;
	if (idx == 7) return 6.0;
	if (idx == 8) return 3.0;
	if (idx == 9) return 11.0;
	if (idx == 10) return 1.0;
	if (idx == 11) return 9.0;
	if (idx == 12) return 15.0;
	if (idx == 13) return 7.0;
	if (idx == 14) return 13.0;
	return 5.0;
}

vec3 quantize(vec3 c, float levels) {
	return floor(c * levels) / levels;
}

void fragment() {
	vec2 screen_size = vec2(1.0 / SCREEN_PIXEL_SIZE.x, 1.0 / SCREEN_PIXEL_SIZE.y);
	vec2 pixel = floor(SCREEN_UV * screen_size / max(pixel_size, 1.0)) * max(pixel_size, 1.0);
	vec2 uv = pixel / screen_size;

	uv.x += sin(TIME * 2.4 + uv.y * 120.0) * wobble_amount;

	vec4 color = texture(SCREEN_TEXTURE, uv);
	float threshold = (bayer4x4(pixel) / 16.0) - 0.5;
	vec3 dithered = color.rgb + threshold * dither_strength;
	vec3 q = quantize(dithered, color_levels);

	// Simple grade: contrast + saturation + warm tint
	q = (q - 0.5) * contrast + 0.5;
	float luma = dot(q, vec3(0.2126, 0.7152, 0.0722));
	q = mix(vec3(luma), q, saturation);
	q *= tint.rgb;

	COLOR = vec4(q, color.a);
}
