shader_type canvas_item;
void fragment(){
	vec2 v = UV - 0.5;
	float a = floor(atan(v.y,v.x+0.00001)*125.);
	float seed = fract(sin(a*53.1+floor(TIME*24.))*437.3);
	COLOR = vec4(vec3(step(0.36,seed)),smoothstep(0.26+seed*0.28,0.65,length(v))*0.85);
}
