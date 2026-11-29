// Wren's cue: an uncolored drawing is a faint orange fill with a dashed orange outline.
// The outline is an inverted hull (front faces culled, vertices pushed out along normals)
// with world-space stripes discarded to make dashes. Compatibility-renderer safe.
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque;

uniform vec4 line_color : source_color = vec4(0.79, 0.33, 0.10, 1.0);
uniform float thickness = 0.05;
uniform float dashes_per_meter = 3.0;

varying vec3 world_pos;

void vertex() {
	VERTEX += NORMAL * thickness;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float stripe = fract((world_pos.x + world_pos.y + world_pos.z) * dashes_per_meter);
	if (stripe > 0.55) {
		discard;
	}
	ALBEDO = line_color.rgb;
}
