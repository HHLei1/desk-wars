shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled;
uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform float action = 0.;
void vertex(){ POSITION = vec4(VERTEX.xy,1.,1.); }
void fragment(){
	vec2 uv = SCREEN_UV;
	vec2 px = 1./VIEWPORT_SIZE;
	vec2 v = uv-.5;
	float edge = smoothstep(.25,.72,length(v));
	// Perspective depth is affine across a plane. Differences of its slopes
	// measure normal breaks even on WebGL, where no normal buffer exists.
	float z = texture(depth,uv).r;
	vec2 slopes = vec2(texture(depth,uv+vec2(px.x,0.)).r+texture(depth,uv-vec2(px.x,0.)).r,
		texture(depth,uv+vec2(0.,px.y)).r+texture(depth,uv-vec2(0.,px.y)).r)-2.*z;
	float crease = smoothstep(.003,.017,length(slopes)/max(.0001,z));
	vec2 shift = px*(v*edge*(1.2+action*5.)+vec2(.83,.17)*crease);
	vec3 col = texture(scene,uv).rgb;
	col.r = texture(scene,uv+shift).r;
	col.b = texture(scene,uv-shift).b;
	// Compatibility tone-maps spatial output again. Blend ink over the
	// original framebuffer there to preserve the underlying paint.
	if(OUTPUT_IS_SRGB){
		ALBEDO = col*vec3(1.4,1.,1.3);
		ALPHA = .05+.12*edge+.44*crease;
	}else{
		ALBEDO = col*(1.-.19*edge)*(1.-.47*crease);
		ALPHA = 1.;
	}
}
