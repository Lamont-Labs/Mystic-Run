shader_type spatial;
render_mode unshaded,cull_disabled;
uniform float motion_clock=0.0;
uniform float speed_weight=0.0;
uniform float drift=0.0;
uniform float impulse=0.0;
varying vec3 norm_world;
vec3 cloth(vec2 p) {
	float v=p.y;
	float u=p.x*2.-1.;
	float tip=v*v;
	float fold = .033*sin(u*8.2+.74*v) + .032*sin(u*14.-1.65*v);
	float flutter = (.044+.071*speed_weight)*sin(motion_clock-u*2.4-v*5.2) + .022*sin(motion_clock*1.59+u*5.3-v*9.1);
	float weave = (.019+.22*speed_weight+.12*impulse)*tip;
	return vec3(u*mix(.236,.38,v)+(drift*.143+.018*sin(motion_clock*.61))*tip, -v*.933+(abs(u)*.102+.15*speed_weight)*tip + tip*.026*sin(motion_clock+u*3.0), .015+(.107*speed_weight+.13)*v+weave+fold*v+flutter*tip);
}
void vertex() {
	vec3 q=cloth(UV);
	vec3 x=cloth(UV+vec2(.001,0.))-q;
	vec3 y=cloth(UV+vec2(0.,.001))-q;
	NORMAL=normalize(cross(y,x));
	norm_world=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	VERTEX=q;
}
void fragment() {
	float lit=smoothstep(-.5,.79,dot(normalize(norm_world),normalize(vec3(-.43,.61,.52))));
	float crease=.5+.5*sin((UV.x*2.-1.)*10.7-1.4*UV.y);
	float seam=min(min(UV.x,1.-UV.x)*1.75,1.-UV.y);
	float braid=(1.-smoothstep(.035,.054,seam))*.83;
	float stitch=(1.-smoothstep(.044,.049,seam))*smoothstep(.039,.042,seam);
	vec3 red=mix(vec3(.38,.055,.075),vec3(.94,.27,.245),lit*.68+.32*crease);
	vec2 p=(UV-vec2(.5,.44))*vec2(1.,.70);
	float diamond=abs(p.x)*1.55+abs(p.y)*1.64 + 8.2*min(abs(p.x),abs(p.y));
	float star=1.-smoothstep(.37,.386,diamond);
	float grain=(sin(UV.x*282.)*sin(UV.y*203.))*.014;
	vec3 gold=mix(vec3(.67,.35,.089),vec3(1.,.81,.41),lit);
	ALBEDO=mix(red+grain,gold,max(star,braid+stitch*.5));
}
