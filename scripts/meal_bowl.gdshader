shader_type canvas_item;
// Only the inside of the pink dish changes. Coordinates refer to the goods atlas.
uniform float eaten : hint_range(0.0,1.0) = 0.0;
void fragment() {
	vec2 p = (UV / TEXTURE_PIXEL_SIZE - vec2(213.0,210.0)) / vec2(106.0,39.5);
	float radius = length(p);
	if (eaten > 0.0 && radius < 1.0) {
		// Reveal the shaded ceramic behind a receding mound of kibble.
		vec3 ceramic = mix(vec3(.96,.68,.57),vec3(.65,.31,.24),smoothstep(.22,1.0,radius));
		ceramic *= .93 + .09*p.y;
		float edge = -1.14 + 2.32*eaten - .3*p.x*p.x;
		float inside = 1.0-smoothstep(.95,1.0,radius);
		float cleared = 1.0-smoothstep(edge-.06,edge+.04,p.y);
		COLOR.rgb = mix(COLOR.rgb,ceramic,inside*cleared);
	}
	COLOR.a = smoothstep(.28,.82,COLOR.a);
}
