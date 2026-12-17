shader_type spatial;
uniform vec4 paint : source_color = vec4(1.0);
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic, hint_default_white;
uniform float edge_ink = 0.;
uniform bool broad_surface = false;
uniform bool oak = false;
uniform bool steel = false;
uniform bool wear = false;
uniform bool hand = false;
uniform float glow = 0.0;
uniform float flash = 0.0;
varying vec3 world;
varying vec3 local;
varying float print_mask;
varying float edge;

void vertex(){
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	local = VERTEX;
}
void fragment(){
	vec2 p = FRAGCOORD.xy;
	vec2 grid = mat2(vec2(.866,.5),vec2(-.5,.866))*p/4.;
	float dots = 1.-smoothstep(.15,.32,length(fract(grid)-.5));
	print_mask = (.36*dots+.19*step(.84,fract((p.x+p.y)/7.))+.14*step(.88,fract((p.x-p.y)/8.)));
	vec3 ink = paint.rgb;
	vec2 uv = vec2(local.x+local.y*.58,local.z+local.y*.82);
	vec3 paper = texture(grain,uv*(hand ? 2. : .42)).rgb;
	ROUGHNESS = .57;
	if(oak){
		float plank = floor(world.z*.49);
		vec3 wood = texture(grain,world.xz/vec2(9.,5.)+vec2(.28,.45)*plank).rgb;
		float seam = abs(fract(world.z*.49+.5)-.5);
		float fiber = wood.r-.5;
		ink *= max(vec3(.16),vec3(.99,.93,.85) + vec3(1.85,2.1,2.25)*fiber+.06*sin(plank*37.)) * mix(.54,1.,smoothstep(.0,.009,seam));
		NORMAL = normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(.043*(wood.b-.5),0.,.36*(wood.g-.5)));
		ROUGHNESS = clamp(.37-.41*fiber,.19,.64);
		print_mask *= .19;
	}else{
		ink *= .81+.38*paper.b;
		if(wear){
			float chip = smoothstep(.66,.79,paper.b*.76+.24*paper.r);
			ink = mix(ink,vec3(.97,.61,.32),chip*.86);
			ink *= .8+.4*paper.r;
		}
	}
	float facing = clamp(dot(NORMAL,VIEW),0.,1.);
	// Use the outline pass alone on long planes. A grazing-angle rim
	// draws a camera-centered ring even with all shadows disabled.
	edge = broad_surface ? 1. : 1.-edge_ink*(1.-smoothstep(.075,.31,facing))*.99;
	EMISSION = ink*glow + vec3(flash);
	if(hand) EMISSION += ink*vec3(.21,.15,.095);

	if(steel){
		float strip = dot(reflect(-VIEW,NORMAL),normalize(vec3(.2,1.,.35)));
		ink *= .16+.52*step(-.1,strip);
		EMISSION += vec3(.91,.83,.81)*(.62*step(.89,abs(strip))+.52*step(.93,cos(strip*12.)));
		ROUGHNESS = .19;
	}
	if(!oak){
		vec3 key_dir = normalize(vec3(-.38,.81,.43));
		float key = dot(NORMAL,broad_surface ? mat3(VIEW_MATRIX)*key_dir : key_dir);
		ink *= mix(vec3(.61,.59,.93),vec3(1.),step(-.14,key));
		ink *= 1.-print_mask*(1.-step(.36,key));
		if(!broad_surface) EMISSION += vec3(.38,.28,.19)*step(facing,.235)*step(.18,key);
	}
	if (OUTPUT_IS_SRGB) {
		ink *= hand ? vec3(1.07,.98,.94) : (oak ? vec3(.75,.68,.61) : vec3(.91));
		EMISSION *= .63;
	}
	EMISSION *= edge;
	ALBEDO = ink*edge;
}

void light(){
	float d = dot(NORMAL,LIGHT);
	if(hand && LIGHT_IS_DIRECTIONAL) d = dot(NORMAL,normalize(vec3(-.38,.81,.43)));
	float band = .37*step(.02,d)+.55*step(.56,d);
	if(hand && LIGHT_IS_DIRECTIONAL) band *= .49;
	vec3 energy = LIGHT_COLOR/PI;
	if (OUTPUT_IS_SRGB && LIGHT_IS_DIRECTIONAL) energy *= oak ? .69 : .87;
	float power = band*ATTENUATION;
	vec3 tint = mix(vec3(.65,.63,1.),vec3(1.,.96,.87),smoothstep(.22,.42,power));
	DIFFUSE_LIGHT += energy * tint * power * (1.-print_mask*(1.-smoothstep(.32,.52,power)));
	float gloss = dot(NORMAL,normalize(LIGHT+VIEW));
	float spec = step(steel ? .976 : .986,gloss)*(steel ? .76 : .105);
	if(oak){
		// Broad window reflection, broken up by the cross-grain normal.
		vec3 ray = mat3(VIEW_MATRIX)*normalize(vec3(.29,.23,-.94));
		float streak = pow(max(dot(reflect(-ray,NORMAL),VIEW),0.),14.);
		spec = (.012+1.24*streak)*(1.-ROUGHNESS);
		energy *= vec3(1.,.86,.58);
		if (OUTPUT_IS_SRGB) spec *= .35;
	}
	SPECULAR_LIGHT += energy*spec*edge*ATTENUATION*smoothstep(0.,.1,d);
}
