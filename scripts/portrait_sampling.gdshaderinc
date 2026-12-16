// Reconstruct enlarged ink with a five-sample cubic filter. The negative
// outer weights recover fine lines without snapping to a source-pixel grid.
// Native and reduced drawings keep the hardware filter and existing mipmaps.
// Included in fragment so the engine can resolve its built-in sampler
// in both the mobile and headless backends. The caller supplies ink_uv.
vec4 ink_sample = texture(TEXTURE, ink_uv);
{
	vec2 texel = TEXTURE_PIXEL_SIZE;
	vec2 footprint = fwidth(ink_uv) / texel;
	float strength = 1.0 - smoothstep(.48, .98, max(footprint.x, footprint.y));
	if (strength > .001) {
		vec2 pos = ink_uv / texel - .5;
		vec2 f = fract(pos);
		vec2 inv = 1.0 - f;
		vec2 left = -.5 * f * inv * inv;
		vec2 right = -.5 * inv * f * f;
		vec2 mid = 1.0 - left - right;
		vec2 center = (floor(pos) + .5) * texel;
		vec2 at = center + (f + left - 2.0 * right) / mid * texel;
		vec2 lo = center - texel;
		vec2 hi = center + 2.0 * texel;
		vec4 color = textureLod(TEXTURE, at, 0.0) * mid.x * mid.y;
		color += (textureLod(TEXTURE, vec2(lo.x, at.y), 0.0) * left.x
			+ textureLod(TEXTURE, vec2(hi.x, at.y), 0.0) * right.x) * mid.y;
		color += (textureLod(TEXTURE, vec2(at.x, lo.y), 0.0) * left.y
			+ textureLod(TEXTURE, vec2(at.x, hi.y), 0.0) * right.y) * mid.x;
		color /= 1.0 - (mid.x-1.0)*(mid.y-1.0);
		// Cap overshoot at high-contrast outlines. Keep the original silhouette
		// so a neighboring animation cell cannot introduce a stray opaque edge.
		ink_sample.rgb += clamp(color.rgb-ink_sample.rgb,vec3(-.065),vec3(.065))*strength;
	}
}
