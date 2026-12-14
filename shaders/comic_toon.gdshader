shader_type spatial;
uniform vec4 paint : source_color = vec4(1.0);
uniform bool oak = false;
uniform float glow = 0.0;
uniform float flash = 0.0;
varying vec3 world;
varying float print_mask;

void vertex(){
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}

void fragment(){
	vec2 p = FRAGCOORD.xy;
	vec2 grid = mat2(vec2(.866,.5),vec2(-.5,.866))*p/5.5;
	float dots = 1.-smoothstep(.16,.29,length(fract(grid)-.5));
	float hatch = step(.85,fract((p.x+p.y)/9.))+step(.92,fract((p.x-p.y)/12.));
	print_mask = .38*dots+.14*hatch;
	vec3 ink = paint.rgb;
	if(oak){
		float g = world.z + .04*sin(world.x*.9+world.z*3.) + .06*sin(world.x*.5);
		ink *= .94+.055*sin(g*46.)+.08*cos(g*8.);
		ink *= mix(.42,1.,smoothstep(0.,.012,fract(g*.5)));
	}
	ALBEDO = ink*(1.-print_mask);
	float rim = smoothstep(.68,.88,1.-abs(dot(NORMAL,VIEW)));
	EMISSION = ink*glow + vec3(flash) + rim*vec3(.32,.46,.65)*min(1.,length(ink)*2.)*(oak ? 0. : 1.);
}

void light(){
	float d = dot(NORMAL,LIGHT);
	float band = d > .62 ? 1. : (d > .01 ? .65 : 0.);
	float power = band*ATTENUATION;
	// Keep the printed shadow tone even when direct light is fully occluded.
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += vec3(.12,.095,.28)*(1.-power);
	}
	DIFFUSE_LIGHT += LIGHT_COLOR * power * mix(vec3(.94,.91,1.),vec3(1.09,1.,.92),band)
		/ (PI*(1.-print_mask*min(1.,power*1.6)));
}
