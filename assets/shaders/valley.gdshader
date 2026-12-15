shader_type canvas_item;
render_mode unshaded;

// Only distant pixels between the mill and the village have parallax.
// Offsets and mask boundaries use the original 1672 × 941 texture coordinates.
uniform float horizon_offset;
uniform float clock_s;

float window(float t, float start, float end, float edge) {
	return smoothstep(start, start + edge, t) * (1.0 - smoothstep(end - edge, end, t));
}

void fragment() {
	// A single world-locked projection from the path up to the rooflines.
	vec2 q = UV / TEXTURE_PIXEL_SIZE + vec2(0., 4.);
	float ridge = window(q.x, 790., 1370., 90.) * (1. - smoothstep(295., 392., q.y));
	float sky = window(q.x, 790., 1665., 95.) * (1. - smoothstep(222., 290., q.y));
	float drift = horizon_offset * max(ridge, sky);
	q.x -= drift;

	// Animated tips, fixed roots. Leave the barn, scarecrow and fence alone.
	float corn = window(q.y, 534., 596., 23.) * window(q.x, 426., 1530., 55.);
	corn *= 1.0 - window(q.x, 1230., 1420., 35.);
	float wind = clock_s * 1.9 - q.x * 0.016;
	q.x += corn * (3.0*sin(wind) + 1.2*sin(2.1*wind + q.y * 0.07));

	// Slight curl to the three chimney plumes.
	float smoke = window(q.y, 311., 429., 37.) * window(q.x, 1080., 1320., 48.);
	q.x += smoke * sin(q.y * 0.09 + clock_s * 2.2) * 1.8;

	vec3 color = texture(TEXTURE, q * TEXTURE_PIXEL_SIZE).rgb;
	float horizon = window(q.y, 170., 561., 139.);
	color = mix(color, vec3(0.88, 0.73, 0.75), 0.11 * horizon);
	float lamp = distance(q, vec2(374., 492.));
	color += vec3(1.0, 0.52, 0.13) * (0.24 + 0.07 * sin(clock_s*5.0)) * exp(-lamp*0.047);
	// Light shafts start at the sun in the upper-right corner.
	vec2 radial = q - vec2(1511., 287.);
	float near_sun = max(0., 1. - length(radial) / 950.);
	float ray = radial.y / max(50., -radial.x);
	float beams = window(ray, 0.11, 0.25, 0.07) + 0.67*window(ray, 0.29, 0.37, 0.04) + window(ray, 0.44, 0.71, 0.13);
	color += vec3(1., 0.63, 0.22) * near_sun * (0.09*beams + 0.09*near_sun);
	COLOR = vec4(color, 1.);
}
