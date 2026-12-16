shader_type canvas_item;
uniform float reach = 0.0;
uniform vec2 chest_offset = vec2(0.0);
uniform bool hand_only = false;
varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() {
	// Restrict the brush stroke to the forearm above the exam table.
	float arm = smoothstep(.44,.66,UV.x) * smoothstep(.28,.35,UV.y) * (1.0-smoothstep(.43,.46,UV.y));
	vec2 uv = UV + vec2(reach,-reach*.45)*arm;
	// Lower the hand and chestpiece together around the elbow. Keep the head
	// and table fixed, and let the hanging tube follow the wrist.
	vec2 wrist = chest_offset * smoothstep(.42,.64+chest_offset.x,UV.x);
	uv -= wrist * smoothstep(.235,.294+wrist.y,UV.y)
		* (1.0-smoothstep(.398+wrist.y,.474,UV.y));
	vec2 ink_uv = uv;
	#include "res://scripts/portrait_sampling.gdshaderinc"
	vec4 pixel = ink_sample*tint;
	if (hand_only && (uv.x < .40 || uv.y < .29 || uv.y > .455)) pixel.a = 0.0;
	COLOR = pixel;
}
