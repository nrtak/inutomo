shader_type canvas_item;
uniform bool resident_ink = false;
uniform bool painted_coat = false;
uniform bool shiba_frames = false;
uniform bool small_sprite = false;
varying vec4 item_tint;
void vertex() {
	item_tint = COLOR;
}
void fragment() {
	vec4 pixel;
	if (small_sprite) {
		#include "res://scripts/map_dog_ink.gdshaderinc"
	} else {
		vec2 ink_uv = UV;
		#include "res://scripts/portrait_sampling.gdshaderinc"
		pixel = ink_sample;
		pixel.a = (resident_ink || painted_coat) ? smoothstep(.16, .86, pixel.a) : smoothstep(.50, .76, pixel.a);
	}
	bool standing_shiba = textureSize(TEXTURE,0) == ivec2(1376,1143);
	if ((painted_coat || standing_shiba) && !small_sprite) {
		vec3 coat_source = pixel.rgb;
		bool shiba_motion = shiba_frames;
		#include "res://scripts/shiba_coat.gdshaderinc"
	}
	COLOR = pixel * item_tint;
}
