shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec4 pigment : source_color = vec4(0.6,0.3,0.55,1.0);
uniform float satin : hint_range(0.0,1.0) = 0.5;
uniform float use_sculpt_color=0.0;
uniform float forged_finish=0.0;
varying vec3 lp;
varying vec3 wn;
void vertex() {
	lp = VERTEX;
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment(){
	vec3 normal = normalize(wn) * (FRONT_FACING ? 1.0 : -1.0);
	float key = dot(normal, normalize(vec3(-0.5,0.7,-0.48)));
	float amber = smoothstep(-.14,.68,key);
	float lavender = smoothstep(-.72,.1,key);
	float brush = sin(lp.x*31.5 + 2.7*sin(lp.y*13.8 + lp.z*8.1))*sin(lp.y*83.+lp.z*14.);
	float fleck = fract(sin(dot(floor(lp*490.),vec3(127.1,311.7,73.3)))*43758.5453)-.5;
	float edge = pow(1.-max(0.,dot(normalize(NORMAL),normalize(VIEW))),2.8);
	float spec = pow(max(key,0.),9.)*satin;
	float bounce = max(0.,dot(normal,normalize(vec3(.37,.19,.71))));
	vec3 ink = pigment.rgb*vec3(.54,.53,.75)+vec3(.060,.032,.089);
	vec3 middle = pigment.rgb*vec3(.88,.79,.94) + vec3(.035,.026,.052);
	vec3 lit = pigment.rgb*vec3(1.12,1.01,.94) + vec3(.074,.052,.027);
	vec3 paint = mix(mix(ink,middle,lavender),lit,amber);
	paint += (fleck*.019+brush*.026)*(.42+.58*amber);
	paint += vec3(.20,.119,.056)*spec + vec3(.084,.061,.12)*bounce*edge;
	paint *= 1.-.29*edge;
	float band=smoothstep(.52,.84,key)*.24 + pow(max(0.,dot(normal,normalize(vec3(-.55,.38,.74)))),13.)*.42;
	vec3 metal=paint*.81+vec3(.62,.51,.39)*band;
	metal+=pow(1.-clamp(dot(normalize(NORMAL),normalize(VIEW)),0.,1.),3.)*vec3(.10,.14,.21);
	paint=mix(paint,metal,forged_finish);
	ALBEDO = clamp(paint * mix(vec3(1.0), COLOR.rgb, use_sculpt_color),0.,1.);
}
