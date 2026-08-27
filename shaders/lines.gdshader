shader_type canvas_item;

uniform vec4 lineColour : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 bgColour : source_color = vec4(0.0, 0.0, 0.0, 0.0);
uniform float lineCount : hint_range(1.0, 100.0) = 20.0;
uniform float lineWidth : hint_range(0.0, 1.0) = 0.5;
uniform float speed : hint_range(-10.0, 10.0) = 1.0;
uniform vec4 target : source_color = vec4(1.0);

void fragment() {
	if (COLOR != target) {
		discard;
	}
	
	float diagonal = UV.x + UV.y - (TIME * speed);
	
	float pattern = fract(diagonal * lineCount);
	
	float lineMask = step(pattern, lineWidth);
	
	COLOR = mix(bgColour, lineColour, lineMask);
}
