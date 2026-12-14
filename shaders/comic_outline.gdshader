shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled;
uniform float width = .022;
void vertex(){
	vec3 dir = length(VERTEX) > .0001 ? normalize(VERTEX) : NORMAL;
	// Shared corners receive identical offsets on every adjoining face.
	VERTEX += width * mix(dir,sign(VERTEX),.46);
}
void fragment(){ ALBEDO = vec3(.004,.002,.012); }
