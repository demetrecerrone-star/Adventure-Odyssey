shader_type canvas_item;

uniform vec4 material_tint : source_color = vec4(1.0);
uniform vec4 iris_tint : source_color = vec4(1.0);

vec3 shade(vec3 tint, float level) {
	vec3 shadow = mix(vec3(0.09, 0.06, 0.12), tint, 0.24);
	return mix(shadow, tint, level);
}

void fragment() {
	vec4 pixel = texture(TEXTURE, UV);
	// Red identifies skin or hair, blue identifies iris, and green stores the shade.
	if (pixel.r > 0.99 && pixel.b < 0.01) {
		pixel.rgb = shade(material_tint.rgb, pixel.g);
	} else if (pixel.b > 0.99 && pixel.r < 0.01) {
		pixel.rgb = shade(iris_tint.rgb, pixel.g);
	}
	COLOR = pixel;
}
