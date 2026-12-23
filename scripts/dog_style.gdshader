shader_type canvas_item;
uniform bool small_sprite = false;
varying vec4 item_tint;
void vertex() {
	item_tint = COLOR;
}
uniform vec4 bandana : source_color = vec4(0.20, 0.62, 0.58, 1.0);
uniform bool recolor = false;
uniform bool black_coat = false;
uniform bool shiba_frames = false;
uniform float wag_amount = 0.0;
uniform float meal_dip = 0.0;
uniform bool seated_wag = false;
uniform vec2 clinic_motion = vec2(0.0);
uniform vec4 wag_rect;
uniform bool sleeping_cutout = false;
uniform float blink = 0.0;
uniform bool shiba_lids = false;
uniform vec4 eye_centers;
uniform vec2 eye_radius;
void fragment() {
	vec4 pixel;
	if (small_sprite) {
		#include "res://scripts/map_dog_ink.gdshaderinc"
	} else {
		vec2 sample_uv = UV;
		if (meal_dip > 0.0) {
			// In the last feeding cell, flex the neck and keep the paws fixed.
			vec2 local = (UV - wag_rect.xy) / wag_rect.zw;
			float head = smoothstep(.49,.71,local.x) * (1.0-smoothstep(.79,.92,local.y));
			float angle = .075 * meal_dip * head;
			vec2 pivot = wag_rect.xy + vec2(.60,.49) * wag_rect.zw;
			vec2 delta = (UV - pivot) / TEXTURE_PIXEL_SIZE - vec2(10.0 * meal_dip * head, 0.0);
			sample_uv = pivot + mat2(vec2(cos(angle),-sin(angle)),vec2(sin(angle),cos(angle))) * delta * TEXTURE_PIXEL_SIZE;
		}
		if (clinic_motion.x != 0.0 || clinic_motion.y != 0.0) {
			vec2 local = (UV - wag_rect.xy) / wag_rect.zw;
			float upper = 1.0 - smoothstep(.18,.74,local.y);
			float ear = upper * (1.0 - smoothstep(.04,.23,local.y)) * smoothstep(.28,.47,local.x);
			sample_uv.x -= (clinic_motion.x*ear + clinic_motion.y*upper)*wag_rect.z;
		}
		if (wag_amount > 0.0) {
			// Both standing Shiba drawings have the tail to the left of the rump.
			// Displace its tip most, tapering to zero where it joins the body.
			vec2 local = (UV - wag_rect.xy) / wag_rect.zw;
			float tail = (1.0 - smoothstep(0.32, 0.44, local.x))
				* (1.0 - smoothstep(0.30, 0.52, local.y));
			if (seated_wag) {
				tail = (1.0-smoothstep(.20,.42,local.x))*smoothstep(.54,.72,local.y);
			}
			sample_uv -= vec2(.065, .014) * wag_rect.zw * tail * wag_amount;
		}
		vec2 ink_uv = sample_uv;
		#include "res://scripts/portrait_sampling.gdshaderinc"
		pixel = ink_sample;
		if (blink > 0.0) {
			vec2 center = UV.x < (eye_centers.x+eye_centers.z)*0.5 ? eye_centers.xy : eye_centers.zw;
			vec2 eye = (UV-center)/eye_radius;
			// Compress the original iris toward a curved lid. Keep the fur
			// in each column instead of painting a disk from nearby nose pixels.
			float extent = center.x == eye_centers.z ? 0.83 : 1.0;
			eye /= extent;
			float t = blink*(1.0-smoothstep(0.82,1.12,abs(eye.x)));
			float curve = 0.18*eye.x*eye.x-0.22*eye.x;
			if (t > 0.0 && abs(eye.y)<1.0) {
				float source_y = clamp((eye.y-t*curve)/max(1.0-t,0.015),-1.0,1.0);
				vec3 compressed = texture(TEXTURE,vec2(UV.x,center.y+source_y*extent*eye_radius.y)).rgb;
				if (shiba_lids) {
					// Use registered fur swatches away from the brow dots and nose.
					vec3 orange = texture(TEXTURE,eye_centers.xy+eye_radius*vec2(-1.3,-0.5)).rgb;
					vec3 cream = texture(TEXTURE,eye_centers.xy+eye_radius*vec2(0.3,1.5)).rgb;
					vec3 fur = mix(orange,cream,smoothstep(0.38,0.84,eye.y+eye.x*0.52));
					compressed = mix(compressed,fur,smoothstep(0.77,0.99,abs(source_y))*smoothstep(0.0,0.2,t));
				}
				pixel.rgb = mix(pixel.rgb,compressed,1.0-smoothstep(0.83,1.0,length(eye)*0.96));
				float line = (1.0-smoothstep(0.055,0.14,abs(eye.y-curve)))*(1.0-smoothstep(0.57,0.86,abs(eye.x)));
				pixel.rgb = mix(pixel.rgb,vec3(0.20,0.12,0.09),line*smoothstep(0.80,1.0,t));
			}
		}
		pixel.a = smoothstep(.16, .86, pixel.a);
	}
	vec3 coat_source = pixel.rgb;
	if (recolor && pixel.g > pixel.r * 1.25 && pixel.b > pixel.r * 1.15 && pixel.g > pixel.b * 0.8 && max(pixel.g, pixel.b) - pixel.r > 0.06) {
		float shade = clamp(max(pixel.g, pixel.b) / 0.65, 0.25, 1.25);
		pixel.rgb = bandana.rgb * shade;
	}
	if (black_coat) {
		// The cream chest has warm shadows. Use saturation, not brightness,
		// to distinguish those shadows from the red guard hairs in each pose.
		float chroma = (pixel.r-pixel.b)/max(.001,pixel.r);
		float warmth = (pixel.g-pixel.b)/max(.001,pixel.r-pixel.b);
		float fur = smoothstep(.39,.60,chroma) * smoothstep(.20,.36,warmth)
			* smoothstep(.27,.55,pixel.r);
		float light = smoothstep(.24,.82,pixel.g);
		vec3 ink = mix(vec3(.065,.05,.06),vec3(.30,.285,.30),light);
		vec3 honey = vec3(.96,.67,.41)*(.63+.37*light);
		float tan_mark = 0.0;
		// The standing portrait has a tilted face. Follow its original brow
		// markings and feather the tan into the cheeks and lower legs.
		if (textureSize(TEXTURE,0) == ivec2(1376,1143)) {
			vec2 p = UV/TEXTURE_PIXEL_SIZE;
			float brow = min(length((p-vec2(845.,224.))/vec2(70.,46.)),
				length((p-vec2(970.,204.))/vec2(56.,46.)));
			pixel.rgb = mix(pixel.rgb,honey,(1.-smoothstep(.65,1.,brow))*smoothstep(.77,.91,pixel.g));
			float cheeks = length((p-vec2(920.,350.))/vec2(245.,136.));
			tan_mark = max(.88*(1.-smoothstep(.52,1.,cheeks)),smoothstep(710.,925.,p.y));
		}
		pixel.rgb = mix(pixel.rgb,mix(ink,honey,tan_mark),fur);
	}
	if (!small_sprite) {
		bool shiba_motion = shiba_frames || black_coat;
		#include "res://scripts/shiba_coat.gdshaderinc"
	}
	COLOR = pixel * item_tint;
}
