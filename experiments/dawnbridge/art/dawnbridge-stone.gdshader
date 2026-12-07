shader_type spatial;
render_mode unshaded,cull_back;
uniform sampler2D painted_stone : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 dye : source_color = vec4(1.);
uniform float course_meters = 0.0;
uniform float rhythm = 0.145;
uniform float stream_axis = 1.0;
varying vec3 stage;
varying vec3 stone_normal;
void vertex() {
	stage=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	stone_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
vec2 mirrored(vec2 x) {
	return 1.0-abs(mod(x,2.0)-1.0);
}
void fragment() {
	vec3 n=normalize(stone_normal);
	vec3 pos=vec3(stage.x,stage.y,stage.z-course_meters*stream_axis);
	vec3 mix_normal=pow(abs(n),vec3(6.));
	mix_normal/=max(0.0001,mix_normal.x+mix_normal.y+mix_normal.z);
	vec3 side=texture(painted_stone,mirrored(pos.zy*rhythm)).rgb;
	vec3 top=texture(painted_stone,mirrored(pos.xz*rhythm)).rgb;
	vec3 end=texture(painted_stone,mirrored(pos.xy*rhythm)).rgb;
	vec3 stone=mix_normal.x*side+mix_normal.y*top+mix_normal.z*end;
	float light=.58+.42*smoothstep(-.7,.79,dot(n,normalize(vec3(-.62,.68,.26))));
	float mist=smoothstep(22.0,158.0,max(0.0,-VERTEX.z))*.62;
	ALBEDO=mix(stone*dye.rgb*light,vec3(.60,.44,.59),mist);
}
