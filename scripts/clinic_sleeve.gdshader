shader_type canvas_item;
uniform float reach = 0.0;
uniform bool hand_only = false;
varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() {
	// Restrict the brush stroke to the forearm above the exam table.
	float arm = smoothstep(.44,.66,UV.x) * smoothstep(.28,.35,UV.y) * (1.0-smoothstep(.43,.46,UV.y));
	vec2 uv = UV + vec2(reach,-reach*.45)*arm;
	vec4 pixel = texture(TEXTURE,uv)*tint;
	if (hand_only && (uv.x < .40 || uv.y < .29 || uv.y > .455)) pixel.a = 0.0;
	COLOR = pixel;
}
