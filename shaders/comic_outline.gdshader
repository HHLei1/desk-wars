shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled, fog_disabled;
uniform float pixels = 1.;
void vertex(){
	vec4 pos = MODELVIEW_MATRIX * vec4(VERTEX,1.);
	vec3 n = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	// Project the normal at this vertex, including perspective at screen edges.
	vec2 dir = n.xy + pos.xy * n.z / max(.001,-pos.z);
	dir /= max(.66,length(dir));
	float nib = 1.+.24*sin(dot(VERTEX,vec3(17.,32.,19.))+n.y*2.)
		+.105*sin(dot(VERTEX,vec3(49.,39.,61.))+floor(TIME*12.)*2.37);
	float width = pixels*nib*clamp(VIEWPORT_SIZE.y/720.,.8,2.);
	// Keep the depth bias proportional to a pixel even at arm's length.
	pos.z += width * max(0.,-pos.z) / (VIEWPORT_SIZE.y*PROJECTION_MATRIX[1][1]);
	vec4 clip = PROJECTION_MATRIX * pos;
	clip.xy += dir * (2.*width) * clip.w / VIEWPORT_SIZE;
	POSITION = clip;
}
void fragment(){ ALBEDO = vec3(.002,.001,.003); }
