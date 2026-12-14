shader_type canvas_item;
uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;
uniform float action = 0.;
void fragment(){
	vec2 v = SCREEN_UV-.5;
	float edge = smoothstep(.25,.72,length(v));
	vec2 shift = v*edge*SCREEN_PIXEL_SIZE*(1.4+action*6.);
	vec3 col = texture(scene,SCREEN_UV).rgb;
	col.r = texture(scene,SCREEN_UV+shift).r;
	col.b = texture(scene,SCREEN_UV-shift).b;
	COLOR = vec4(col*(1.-.23*edge),1.);
}
