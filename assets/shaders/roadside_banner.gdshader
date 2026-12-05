shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform float flutter = 0.0;
uniform vec4 cloth_color : source_color = vec4(.37,.09,.21,1.);
uniform vec4 thread_color : source_color = vec4(.97,.70,.34,1.);

void vertex() {
	float hanging = UV.y * UV.y;
	VERTEX.z += hanging * flutter * (.17 * sin(UV.x*8. + TIME*4.) + .10*sin(UV.y*8. + TIME*5.));
	VERTEX.x += hanging * flutter * .09*sin(TIME*4.2);
}

void fragment() {
	vec2 p = UV;
	float notch = (1.0-abs(p.x-.5)*2.0)*.17;
	if (p.y > 1.0-notch) { discard; }
	float foil = 1.0-smoothstep(.014,.034,min(min(p.x,1.-p.x),abs(p.y-(.976-notch))));
	vec2 d = abs(p-vec2(.5,.37));
	float crest = 1.-smoothstep(.16,.18,d.x+d.y*.8);
	float center = 1.-smoothstep(.068,.085,d.x+d.y*.85);
	float line = step(d.x,.053) * smoothstep(.09,.12,d.y) * (1.-smoothstep(.22,.25,d.y));
	float weave = .95+.05*sin(p.x*91.)*sin(p.y*98.);
	float fold = .91+.09*cos(p.x*16.+flutter*sin(TIME*4.)*p.y);
	ALBEDO = mix(cloth_color.rgb*fold,thread_color.rgb,max(foil,max(crest*(1.-center),line))*.90)*weave;
}
