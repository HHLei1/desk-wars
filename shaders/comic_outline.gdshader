shader_type spatial;
render_mode cull_front, unshaded;
uniform float width = 0.028;
void vertex(){
	vec3 dir = length(VERTEX) > 0.0001 ? normalize(VERTEX) : NORMAL;
	VERTEX += dir * width;
}
void fragment(){ ALBEDO = vec3(0.004); }
