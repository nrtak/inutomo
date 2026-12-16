shader_type canvas_item;
uniform vec4 tone : source_color = vec4(1.0);
uniform float exposure : hint_range(0.0, 1.2) = 1.0;
uniform float coolness : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D time_regions : hint_default_black, filter_linear, repeat_disable;
uniform int region_index = -1;
uniform vec4 water_area = vec4(0.0);
uniform vec4 foliage_a = vec4(0.0);
uniform vec4 foliage_b = vec4(0.0);
uniform vec4 falls_a = vec4(0.0);
uniform vec4 falls_b = vec4(0.0);
uniform vec4 falls_c = vec4(0.0);
uniform vec4 falls_d = vec4(0.0);
uniform bool motion_enabled = true;
uniform bool island_land_mask = false;
uniform float water_shimmer = 0.065;
uniform float cloud_cover : hint_range(0.0,1.0) = 0.0;
uniform float wetness : hint_range(0.0,1.0) = 0.0;
uniform bool indoor = false;
uniform bool open_terrace = false;
uniform bool outdoor_sky = false;
uniform vec4 weather_window = vec4(0.0,0.0,1.0,1.0);
uniform float sky_height = 0.35;
uniform float night_amount : hint_range(0.0,1.0) = 0.0;
uniform float sunset_amount : hint_range(0.0,1.0) = 0.0;
uniform float dawn_amount : hint_range(0.0,1.0) = 0.0;
varying vec4 art_modulate;
float area_mask(vec2 point, vec4 area) {
 if (area.z <= 0.0 || area.w <= 0.0) { return 0.0; }
 vec2 q = (point-area.xy)/area.zw;
 return smoothstep(0.0,0.12,q.x)*smoothstep(0.0,0.12,q.y)*(1.0-smoothstep(0.88,1.0,q.x))*(1.0-smoothstep(0.88,1.0,q.y));
}
void vertex() {
	art_modulate = COLOR;
}
void fragment() {
 float motion_time = motion_enabled ? TIME : 0.0;
	vec2 ink_uv = UV;
	#include "res://scripts/portrait_sampling.gdshaderinc"
	vec4 source = ink_sample;
 float blue = smoothstep(0.02,0.18,source.b-source.r)*smoothstep(-0.01,0.08,source.b-source.g*0.90);
 float green = smoothstep(0.02,0.16,source.g-max(source.r,source.b));
 float water = area_mask(UV,water_area)*blue;
 if (island_land_mask) {
  float mainland = 1.0-smoothstep(0.92,1.03,length((UV-vec2(0.50,0.46))/vec2(0.44,0.35)));
  float lighthouse_islet = 1.0-smoothstep(0.9,1.02,length((UV-vec2(0.91,0.18))/vec2(0.095,0.15)));
  water *= 1.0-max(mainland,lighthouse_islet);
 }
 float leaves = float(motion_enabled)*max(area_mask(UV,foliage_a),area_mask(UV,foliage_b))*green;
 float falls = max(max(area_mask(UV,falls_a),area_mask(UV,falls_b)),max(area_mask(UV,falls_c),area_mask(UV,falls_d)))*smoothstep(0.50,0.80,source.b)*smoothstep(-0.12,0.04,source.b-source.r);
 // Only the two explicitly marked treetops drift with the prevailing wind.
 // Blend advancing samples so leaf motion never reverses or snaps on a loop.
 float wind_phase = fract(motion_time * 0.025);
 float other_phase = fract(wind_phase + 0.5);
 float wind_blend = abs(wind_phase * 2.0 - 1.0);
 vec4 wind_a = texture(TEXTURE,clamp(UV-vec2(wind_phase*0.007,0.0),vec2(0.001),vec2(0.999)));
 vec4 wind_b = texture(TEXTURE,clamp(UV-vec2(other_phase*0.007,0.0),vec2(0.001),vec2(0.999)));
 vec4 art = mix(source,mix(wind_a,wind_b,wind_blend),leaves);
 // Traveling light crests move to the right; the background image stays fixed.
 float crest = pow(max(0.0,sin(UV.x*240.0-motion_time*1.2+UV.y*35.0)),18.0);
 float shimmer = crest*water*water_shimmer;
 float stream = pow(0.5+0.5*sin(UV.y*100.0-motion_time*2.0),4.0)*falls*0.10;
 art.rgb = mix(art.rgb,vec3(0.92,0.99,1.0),shimmer+stream);
	float luminance = dot(art.rgb, vec3(0.2126, 0.7152, 0.0722));
	float outdoors = indoor ? area_mask(UV,weather_window) : 1.0;
	if (open_terrace) {
		// The portrait terrace opens onto the bay across the whole illustration.
		outdoors = 1.0-smoothstep(0.46,0.70,UV.y);
	}
	float sky = (1.0-smoothstep(sky_height-0.07,sky_height+0.035,UV.y));
	// Sample before weather grading. The blue-green ridges are darker than
	// the sky, even when rain turns both nearly grey.
	float clear_sky = smoothstep(.78,.90,art.b)*(1.0-smoothstep(.005,.085,art.g-art.b));
	// Replace brilliant blue and warm sunset washes with a quiet overcast sky.
	// Dark ink and green canopy remain intact rather than being painted over.
	float sky_color = smoothstep(0.0,0.12,art.b-art.r)*smoothstep(0.0,0.08,art.b-art.g)
		+smoothstep(0.62,0.88,luminance)*(1.0-smoothstep(0.01,0.14,art.g-art.b))
		+smoothstep(0.02,0.20,art.r-art.b)*smoothstep(0.42,0.70,luminance);
	// Use the painted values so the bright and shaded sides of clouds stay visible.
	vec3 overcast_sky = mix(vec3(0.40,0.52,0.61),vec3(0.94,0.96,0.97),luminance);
	art.rgb=mix(art.rgb,overcast_sky,clamp(sky_color,0.0,1.0)*sky*cloud_cover*outdoors*0.78);
	luminance=dot(art.rgb,vec3(0.2126,0.7152,0.0722));
	art.rgb=mix(art.rgb,vec3(luminance)*vec3(0.94,0.99,1.05),cloud_cover*outdoors*0.27);
	art.rgb*=1.0-smoothstep(0.54,1.0,luminance)*outdoors*wetness*0.06;
	// Use the painted horizon and pane outlines, in the source texture's UV space.
	float region = 0.0;
	if (outdoor_sky) {
		// Fade the painted clouds to the original horizon. The small window
		// masks leave visible steps on mountains and open water.
		region = (1.0-smoothstep(sky_height*0.52,sky_height,UV.y))*clear_sky;
	} else if (region_index >= 0) {
		vec2 cell = vec2(float(region_index % 5), float(region_index / 5));
		vec2 inset = 2.5 / vec2(textureSize(time_regions,0));
		region = texture(time_regions,(cell+clamp(UV,inset,vec2(1.0)-inset))/5.0).r;
	}
	float horizon=clamp(UV.y/max(sky_height,0.01),0.0,1.0);
	vec3 lighting=mix(art.rgb,vec3(luminance),coolness*0.38)*mix(vec3(1.0),tone.rgb,0.52)*exposure;
	vec3 amber=mix(vec3(0.65,0.36,0.36),vec3(0.99,0.69,0.39),horizon);
	lighting=mix(lighting,amber*(0.72+0.30*luminance),sunset_amount*0.9);
	vec3 dawn=mix(vec3(0.52,0.55,0.72),vec3(1.0,0.77,0.58),horizon);
	lighting=mix(lighting,dawn*(0.75+0.28*luminance),dawn_amount);
	vec3 midnight=mix(vec3(0.075,0.135,0.27),vec3(0.25,0.35,0.52),luminance);
	lighting=mix(lighting,midnight,night_amount);
	if (outdoor_sky) {
		// Keep the painted cloud highlights and storm shadows through twilight.
		vec3 twilight=mix(vec3(.37,.43,.67),vec3(1.0,.67,.51),smoothstep(.0,.7,horizon));
		vec3 warm_clouds=mix(twilight*(.52+.58*luminance),vec3(1.0,.87,.76),smoothstep(.75,1.,luminance));
		warm_clouds=mix(warm_clouds,overcast_sky*.84,cloud_cover*.68);
		lighting=mix(lighting,mix(art.rgb,warm_clouds,0.80),sunset_amount);
	}
	COLOR = vec4(mix(art.rgb,lighting,region), art.a) * art_modulate;
}
