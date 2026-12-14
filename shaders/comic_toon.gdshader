shader_type spatial;
render_mode unshaded;
uniform vec4 paint : source_color = vec4(1.0);
uniform bool oak = false;
varying vec3 world;
void vertex(){
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL,0.)).xyz);
	float d = dot(n,normalize(vec3(-0.48,0.82,0.36)));
	float band = d > 0.64 ? 1.0 : (d > 0.05 ? 0.78 : 0.48);
	float dot_pattern = 1.0-smoothstep(0.18,0.28,length(fract(FRAGCOORD.xy/5.)-0.5));
	float rim = smoothstep(0.76,0.9,1.-abs(dot(NORMAL,VIEW)));
	vec3 ink = paint.rgb;
	if(oak){
		float grain = world.z + 0.022*sin(world.x*1.7 + world.z*3.) + 0.05*sin(world.x*0.5);
		ink *= 0.95 + 0.045*sin(grain*46.) + 0.07*cos(grain*8.);
		ink *= mix(0.44,1.,smoothstep(0.,0.012,fract(grain*0.5)));
	}
	ALBEDO = ink * band * (1.-0.235*dot_pattern*step(d,0.61)) + rim*0.12;
}
