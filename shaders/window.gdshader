shader_type spatial;
render_mode unshaded;
uniform bool dusk;
varying vec3 world;
void vertex(){ world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
void fragment(){
	float y = world.y/26.;
	vec3 sky = dusk ? mix(vec3(.72,.22,.51),vec3(.06,.08,.45),y)
	                : mix(vec3(4.,1.54,.28),vec3(.61,.2,.47),y);
	float sun = length(world.xy-vec2(-20.,13.));
	float roof = 4.+fract(sin(floor(world.x*.4)*53.2)*327.)*5.;
	ALBEDO = (OUTPUT_IS_SRGB ? .43 : 1.) * mix(sky*.23,sky,step(roof,world.y)) + (dusk ? vec3(0.) : vec3(5.,3.,1.)*smoothstep(0.,1.,clamp(4.-sun,0.,1.)));
}
