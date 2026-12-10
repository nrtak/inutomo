// Keep ink transitions narrow on enlarged portraits. At native size and below,
// sample the unmodified coordinate so small drawings retain their antialiasing.
vec2 portrait_uv(vec2 uv, vec2 texel) {
	vec2 pos = uv / texel - 0.5;
	vec2 part = fract(pos);
	vec2 magnified = 1.0 - smoothstep(vec2(0.35), vec2(1.0), fwidth(pos));
	vec2 eased = part * part * (3.0 - 2.0 * part);
	return uv + (eased - part) * magnified * 0.85 * texel;
}
