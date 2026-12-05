shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D current_vista : source_color, filter_linear;
uniform sampler2D next_vista : source_color, filter_linear;
uniform float blend = 0.0;
uniform float drift = 0.0;
uniform bool painted_current=false;
uniform bool painted_next=false;
void fragment() {
	vec2 at=clamp(UV*0.96+vec2(.02+drift,.02),vec2(.001),vec2(.999));
	vec2 drawn=clamp((at-vec2(.5))*vec2(1.68,.89)+vec2(.5,.54),vec2(.001),vec2(.999));
	ALBEDO=mix(texture(current_vista,painted_current?drawn:at).rgb,texture(next_vista,painted_next?drawn:at).rgb,blend);
}
