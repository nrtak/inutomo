// Shade the throat as one continuous patch. Coordinates follow the source
// artwork, so mirroring, scaling and different frame crops keep it in place.
ivec2 sheet = textureSize(TEXTURE,0);
vec2 point = UV/TEXTURE_PIXEL_SIZE;
vec2 chest = vec2(2.);
float width = .64;
if (sheet == ivec2(1376,1143)) {
	chest = (point-vec2(931.,638.))/vec2(217.,178.);
} else if (shiba_motion && sheet == ivec2(1774,887)) {
	// Eight side-view strides. The throat slopes toward the front paw.
	vec2 stride = mod(point,vec2(443.5));
	chest = (stride-vec2(346.,245.))/vec2(64.,57.);
	chest.x -= .19*chest.y;
	width = .58;
} else if (shiba_motion && sheet == ivec2(1086,1448)) {
	// Keep the shoulder and paw contours clear during tricks.
	width = .45;
	if (point.y < 350.) {
		float column = floor(point.x/352.);
		chest = (point-vec2(238.+column*352.,216.))/vec2(66.,61.);
		if (column>0.) width = .30;
	} else if (point.y < 710. && point.x < 720.) {
		// The last column faces away, with no chest visible.
		chest = (point-vec2(point.x<362. ? 249. : 644.,575.))/vec2(55.,51.);
	} else if (point.y > 830. && point.y < 1050.) {
		if (point.x > 360. && point.x < 720.) {
			chest = (point-vec2(602.,996.))/vec2(47.,30.);
			width = 0.;
		} else {
			chest = (point-vec2(point.x<360. ? 267. : 988.,913.))/vec2(39.,55.);
		}
	}
}
if (abs(chest.y)<1. && abs(chest.x)<1.) {
	// Protect the original ink and accessories, including a raised paw.
	float warm = smoothstep(.02,.13,coat_source.r-coat_source.b);
	float cream = 1.-smoothstep(.32,.52,(coat_source.r-coat_source.b)/max(.001,coat_source.r));
	float feather = 1.-smoothstep(.72,1.,length(chest*vec2(.87,1.)));
	// Carry the cream down past the pointed tips of the outer coat.
	float taper = width - .17*smoothstep(.05,.85,chest.y);
	float core = 1.-smoothstep(taper-.11,taper+.10,abs(chest.x));
	float weight = warm*max(cream,core)*smoothstep(.50,.77,coat_source.r)*feather;
	float shade = .065*chest.x*chest.x + .10*smoothstep(.08,1.,chest.y)
		+ .09*(1.-smoothstep(-1.,-.44,chest.y));
	vec3 down = vec3(1.,.938,.854)-shade*vec3(.6,1.,1.23);
	pixel.rgb = mix(pixel.rgb,down,weight);
}
// Use the same warm paper whites and softer ochres as the painted scenery.
float coat_value = dot(pixel.rgb, vec3(.2126,.7152,.0722));
pixel.rgb = mix(pixel.rgb,vec3(coat_value),.065);
pixel.rgb = mix(vec3(.095,.070,.055),vec3(.99,.975,.94),pixel.rgb);
