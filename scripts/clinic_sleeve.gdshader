shader_type canvas_item;
uniform float reach = 0.0;
varying vec4 tint;
void vertex(){ tint=COLOR; }
void fragment() {
	// Shorten the reach at the elbow without moving the head, knees or tool.
	vec2 point = UV;
	point.x += reach*smoothstep(0.56,0.80,UV.x)*smoothstep(0.44,0.58,UV.y);
	COLOR = point.x > 1.0 ? vec4(0.0) : texture(TEXTURE,point)*tint;
}
