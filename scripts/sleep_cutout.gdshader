shader_type canvas_item;
#include "res://scripts/portrait_sampling.gdshaderinc"
uniform bool resident_ink = false;
uniform bool painted_coat = false;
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
		pixel = texture(TEXTURE, resident_ink ? portrait_uv(UV,TEXTURE_PIXEL_SIZE) : UV);
		pixel.a = smoothstep(0.50, 0.76, pixel.a);
	}
	if (painted_coat && !small_sprite) {
		#include "res://scripts/shiba_coat.gdshaderinc"
	}
	COLOR = pixel * item_tint;
}
