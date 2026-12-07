shader_type spatial;
render_mode unshaded, cull_back;
varying vec3 n_world;
uniform bool cape_pass = false;
uniform float cloth_clock = 0.0;
uniform float cloth_speed = 0.0;
uniform float cloth_sway = 0.0;
uniform float cloth_lift = 0.0;
uniform float cloth_recoil = 0.0;
vec3 linear_to_srgb(vec3 a) {
	return mix(12.92*a,1.055*pow(max(a,vec3(.00001)),vec3(1.0/2.4))-.055,step(vec3(.0031308),a));
}
vec3 tail_offset(vec2 cloth) {
	float t=clamp(cloth.y,0.0,1.0);
	float x=(cloth.x-.5)*2.0;
	float lag=smoothstep(.16,1.0,t);
	float amplitude=lag*lag;
	float rhythm=cloth_clock*1.06-4.6*t;
	float wave=sin(rhythm+x*2.20);
	float cross_wave=sin(rhythm*.63-x*3.1+.9);
	return amplitude * vec3(
		-.17*cloth_sway+.033*wave+.021*x*cloth_lift,
		.16*cloth_lift-.089*cloth_recoil+.034*wave-.043*x*cloth_sway,
		.064*cloth_speed+.092*cloth_lift+.058*wave+.026*cross_wave+.04*x*cloth_sway
	);
}
void vertex() {
	if (cape_pass) {
		VERTEX += tail_offset(UV2);
		// Approximate the normal adjustment for the broad wave, without retinting metal.
		vec3 x=tail_offset(UV2+vec2(.002,0.0))-tail_offset(UV2);
		vec3 y=tail_offset(UV2+vec2(0.0,.002))-tail_offset(UV2);
		NORMAL=normalize(NORMAL+vec3(-x.z,y.z,0.0)*125.0);
	}
	n_world=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
	vec3 n=normalize(n_world);
	vec3 dye=COLOR.rgb;
	if (OUTPUT_IS_SRGB) { dye=linear_to_srgb(dye); }
	float tone=smoothstep(-.75,.67,dot(n,normalize(vec3(-.57,.66,-.37))));
	vec2 emblem=abs(UV-vec2(.5,.5));
	float shape=emblem.x*2.15+emblem.y*1.60+5.80*min(emblem.x,emblem.y);
	float crest=cape_pass ? (1.0-smoothstep(.425,.444,shape)) : 0.0;
	if (cape_pass) {
		// Warm velvet on the broad lit fold, neutral shade in the deep creases.
		float velvet=smoothstep(.20,.69,tone);
		dye*=vec3(1.0+velvet*.14,1.0+velvet*.025,1.0-velvet*.065);
	}
	if (OUTPUT_IS_SRGB) { dye=mix(dye,vec3(.96,.72,.37),crest); }
	else { dye=mix(dye,vec3(.912,.477,.113),crest); }
	float edge=pow(1.0-clamp(abs(dot(normalize(NORMAL),normalize(VIEW))),0.0,1.0),3.0);
	float warmth=smoothstep(.03,.80,dot(n,normalize(vec3(.5,.43,.73))));
	vec3 shade=mix(vec3(.77,.74,.82),vec3(1.05,1.0,.91),tone);
	ALBEDO=clamp(dye*shade+vec3(.10,.078,.13)*edge*warmth,0.0,1.0);
}
