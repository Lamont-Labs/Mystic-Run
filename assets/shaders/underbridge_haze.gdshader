shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec4 haze : source_color = vec4(.98,.89,.77,.5);

void fragment() {
	vec2 p = (UV-.5)*2.;
	float a = length(vec2(p.x*.90,p.y*1.6));
	float b = length(vec2((p.x+.34)*1.36,(p.y-.10)*2.07));
	float c = length(vec2((p.x-.42)*1.64,(p.y+.07)*2.04));
	float softness = max(1.-smoothstep(.14,1.,a),
		max(1.-smoothstep(.13,.94,b),1.-smoothstep(.13,.92,c)));
	ALBEDO = haze.rgb;
	ALPHA = softness * haze.a;
}
