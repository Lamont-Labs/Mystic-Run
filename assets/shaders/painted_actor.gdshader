shader_type spatial;
render_mode unshaded, shadows_disabled;

// Paint cells follow the live skinned mesh, never the screen or a swapped sprite.
uniform bool sentinel_palette=false;
uniform int character_kind=0;
uniform float paint_gain=1.0;
uniform float finish_strength : hint_range(0.0,1.0)=1.0;
uniform sampler2D finish_detail : filter_linear_mipmap, repeat_enable;

void fragment() {
	vec3 pigment=COLOR.rgb;
	if (OUTPUT_IS_SRGB) {
		pigment=mix(12.92*pigment,1.055*pow(pigment,vec3(1.0/2.4))-.055,step(vec3(.0031308),pigment));
	}
	float metal=UV2.x;
	float gloss=UV2.y;
	float blue_steel=float(character_kind==0 && metal>.21 && pigment.b>pigment.r*1.18);
	if (sentinel_palette && blue_steel>.5) {
		pigment=mix(pigment,vec3(.53,.39,.70) * max(.45,max(pigment.g,pigment.b)),.76);
	} else if (blue_steel>.5) {
		pigment=mix(pigment,vec3(.23,.48,.69)*(.62+.46*max(pigment.g,pigment.b)),.39);
	}
	vec3 n=normalize(NORMAL);
	vec3 v=normalize(VIEW);
	vec3 key=normalize(vec3(-.41,.76,.56));
	float form=dot(n,key)*.5+.5;
	// Broad held shadow, halftone and light cells. Soft thresholds prevent crawling edges.
	float mid=smoothstep(.31,.41,form);
	float lit=smoothstep(.63,.76,form);
	float contact=smoothstep(.03,.18,form);
	float facing=abs(dot(n,v));
	vec3 shadow_color=pigment*vec3(.57,.60,.76)+vec3(.035,.025,.065);
	vec3 mid_color=pigment*vec3(.94,.94,1.00);
	vec3 light_color=pigment*vec3(1.07,1.00,.91)+vec3(.048,.043,.040);
	vec3 color=mix(shadow_color,mid_color,mid);
	color=mix(color,light_color,lit);
	color*=mix(.84,1.0,contact);
	// A stylized painted streak rather than a mirror / plastic highlight.
	float paint_sheen=smoothstep(.82,.93,dot(n,normalize(key+v)))*smoothstep(.20,.56,gloss+metal*.16);
	color+=vec3(.10,.11,.125)*paint_sheen*mix(.30,1.,blue_steel);
	float edge=(1.0-smoothstep(.03,.18,facing))*.44;
	color=mix(color,pigment*vec3(.50,.47,.65)+vec3(.035,.027,.055),edge);
	vec2 uv=UV*2.1;
	float px=max(length(dFdx(uv)),length(dFdy(uv)));
	float ink=texture(finish_detail,uv).r-.5;
	color*=1.0+ink*(1.0-smoothstep(.012,.045,px))*.10*finish_strength;
	ALBEDO=clamp(color*mix(.94,1.03,paint_gain),vec3(.022),vec3(.99));
}
