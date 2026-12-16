shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
void fragment(){
	float feather = smoothstep(.0,.24,UV.x)*smoothstep(.0,.24,1.-UV.x);
	ALBEDO = vec3(1.,.56,.16);
	ALPHA = feather*.055*(1.-smoothstep(.55,1.,UV.y));
}
