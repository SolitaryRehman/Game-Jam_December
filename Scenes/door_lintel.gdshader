shader_type canvas_item;

uniform float lintel_y;
varying float world_y;

void vertex() {
	world_y = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).y;
}

void fragment() {
	COLOR.a *= step(lintel_y, world_y);
}
