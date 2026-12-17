shader_type canvas_item;

uniform float squash_amount : hint_range(-0.45, 0.45) = 0.0;
uniform float freeze_amount : hint_range(0.0, 1.0) = 0.0;
uniform float wet_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 rim_color : source_color = vec4(1.0, 0.97, 0.88, 1.0);
uniform float rim_strength : hint_range(0.0, 0.6) = 0.14;

void fragment() {
	// Squash-and-stretch UV deformation centered at (0.5, 0.5)
	vec2 centered = UV - vec2(0.5);
	float sx = 1.0 + squash_amount;
	float sy = 1.0 / max(0.55, sx);
	vec2 deformed_uv = vec2(centered.x / sx, centered.y / sy) + vec2(0.5);

	vec4 tex = vec4(0.0);
	if (deformed_uv.x >= 0.0 && deformed_uv.x <= 1.0 && deformed_uv.y >= 0.0 && deformed_uv.y <= 1.0) {
		tex = texture(TEXTURE, deformed_uv);
	}

	vec3 col = tex.rgb;

	// Subtle glossy toon rim light along upper-left edge
	float radial = clamp(length(centered) * 1.9, 0.0, 1.0);
	float top_left = clamp((-centered.x - centered.y) * 1.2 + 0.5, 0.0, 1.0);
	col += rim_color.rgb * pow(radial, 2.5) * top_left * rim_strength;

	// Wet / glossy splash sheen
	if (wet_amount > 0.001) {
		float sheen = smoothstep(0.55, 0.95, sin((UV.x * 5.0 - UV.y * 4.0) + TIME * 2.2) * 0.5 + 0.5);
		col = mix(col, col * 1.08 + vec3(0.18, 0.24, 0.28) * sheen, wet_amount * 0.55);
	}

	// Ice-frost crystalline overlay when frozen
	if (freeze_amount > 0.001) {
		float frost_wave = 0.5 + 0.5 * sin(UV.x * 26.0 + UV.y * 18.0);
		vec3 ice_tint = mix(vec3(0.56, 0.88, 1.0), vec3(0.92, 0.99, 1.0), frost_wave * 0.55);
		col = mix(col, ice_tint, freeze_amount * 0.52);
	}

	COLOR = vec4(col, tex.a) * COLOR;
}
