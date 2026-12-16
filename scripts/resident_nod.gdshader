shader_type canvas_item;

uniform vec4 frame_uv = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec2 source_size = vec2(1.0);
uniform vec2 neck = vec2(0.5, 0.3);
uniform float angle = 0.0;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 local = (UV - frame_uv.xy) / frame_uv.zw;
	// Rotate the head as one drawing and taper the movement through the collar.
	float weight = 1.0 - smoothstep(neck.y - 0.03, neck.y + 0.12, local.y);
	float a = angle * weight;
	vec2 p = (local - neck) * source_size;
	vec2 sample_at = neck + mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * p / source_size;
	vec2 uv = frame_uv.xy + sample_at * frame_uv.zw;
	vec2 ink_uv = clamp(uv, frame_uv.xy + TEXTURE_PIXEL_SIZE * 0.5,
		frame_uv.xy + frame_uv.zw - TEXTURE_PIXEL_SIZE * 0.5);
	#include "res://scripts/portrait_sampling.gdshaderinc"
	vec4 pixel = ink_sample;
	float inside = float(all(greaterThanEqual(sample_at, vec2(0.0))) && all(lessThanEqual(sample_at, vec2(1.0))));
	COLOR = vec4(pixel.rgb, smoothstep(.16, .86, pixel.a) * inside) * tint;
}
