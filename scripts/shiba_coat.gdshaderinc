// Use the same warm paper whites and softer ochres as the painted scenery.
float coat_value = dot(pixel.rgb, vec3(.2126,.7152,.0722));
pixel.rgb = mix(pixel.rgb,vec3(coat_value),.065);
pixel.rgb = mix(vec3(.095,.070,.055),vec3(.99,.975,.94),pixel.rgb);
