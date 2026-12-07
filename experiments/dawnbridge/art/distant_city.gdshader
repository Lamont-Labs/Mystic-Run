shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D paint : source_color,filter_linear_mipmap_anisotropic;
uniform vec4 haze : source_color=vec4(.67,.55,.70,1.0);
void fragment() {
	vec4 city=texture(paint,UV);
	float distance=max(0.0,-VERTEX.z);
	float mist=.24+.36*smoothstep(18.0,97.0,distance);
	ALBEDO=mix(city.rgb,haze.rgb,mist);
	ALPHA=smoothstep(.035,.96,city.a);
}
