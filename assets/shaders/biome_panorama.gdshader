shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D current_vista : source_color, filter_linear;
uniform sampler2D next_vista : source_color, filter_linear;
uniform float blend = 0.0;
uniform float drift = 0.0;
uniform bool storm_current = false;
uniform bool storm_next = false;
void fragment() {
	vec2 at=clamp(UV*0.96+vec2(.02+drift,.02),vec2(.001),vec2(.999));
	vec2 matte_uv=clamp((at-vec2(.5,.5))*vec2(1.58,0.94)+vec2(.5,.50),vec2(.001),vec2(.999));
	ALBEDO=mix(texture(current_vista,storm_current?matte_uv:at).rgb,texture(next_vista,storm_next?matte_uv:at).rgb,blend);
}
