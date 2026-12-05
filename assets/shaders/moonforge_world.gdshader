shader_type spatial;
render_mode world_vertex_coords, diffuse_burley, specular_schlick_ggx;
uniform vec4 paint : source_color = vec4(0.1,0.15,0.25,1.0);
uniform float glow = 0.0;
uniform float metal = 0.0;
uniform float bend = 0.0;
uniform float course_distance = 0.0;
uniform bool flat_course = false;
uniform bool pavement = false;
uniform bool masonry = false;
uniform bool stormhold_road = false;
uniform bool lava_seam = false;
uniform float lava_flow = 0.0;
uniform sampler2D castle_stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D wilds_stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D ember_stone : source_color, repeat_enable, filter_linear_mipmap;
uniform bool detailed_pavement = false;
uniform float biome_index = 0.0;
uniform float next_biome = 1.0;
uniform float biome_blend = 0.0;
uniform vec4 gaps[12];
uniform int gap_count=0;
varying vec3 stone_position;
varying vec3 logical_position;
float height_at(float s){
 float d=mod(max(s,0.0),640.0);
 return 11.0*smoothstep(36.0,116.0,d)-17.0*smoothstep(150.0,238.0,d)+13.0*smoothstep(282.0,354.0,d)-10.0*smoothstep(405.0,500.0,d)+3.0*smoothstep(558.0,620.0,d);
}
float curve(float s){return sin(s/92.0)*6.0+sin(s/211.0)*3.0;}
float hash(vec3 p){return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453);}
float noise(vec3 p){
 vec3 i=floor(p);vec3 f=fract(p);f=f*f*(3.0-2.0*f);
 return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z);
}
vec3 road_sample(float biome,vec2 coord,vec2 dx,vec2 dy){
 if(biome<.5){return textureGrad(castle_stone,coord,dx,dy).rgb;}
 if(biome<1.5){return textureGrad(wilds_stone,coord,dx,dy).rgb;}
 return textureGrad(ember_stone,coord,dx,dy).rgb;
}
void vertex(){
 logical_position=VERTEX;
 float s=max(0.0,course_distance-VERTEX.z);
 if(!flat_course){
  float tangent=(curve(course_distance+0.1)-curve(course_distance-0.1))/0.2;
  VERTEX.x+=curve(s)-curve(course_distance)-tangent*(s-course_distance);
  VERTEX.y+=height_at(s);
  float grade=(height_at(s+0.1)-height_at(s-0.1))/0.2;
  NORMAL=normalize(vec3(NORMAL.x,NORMAL.y-grade*NORMAL.z,NORMAL.z+grade*NORMAL.y));
 }
 stone_position=vec3(logical_position.x,logical_position.y,s);
}
void fragment(){
 if(logical_position.y<0.15 && logical_position.y> -2.0){
  for(int i=0;i<12;i++){
   if(i>=gap_count)break;
   if(abs(logical_position.x-gaps[i].x)<gaps[i].z && abs(logical_position.z-gaps[i].y)<gaps[i].w)discard;
  }
 }
 // Broad painted surfaces replace the weathered dark-fantasy texture.
 vec3 color=paint.rgb;
 float rough=0.72;
 float shininess=0.19;
 if(masonry){
  // Three-dimensionally anchored mineral variation, with the fine grain filtered by distance.
  vec3 pos=stone_position;
  float mineral=noise(pos*2.1)*.58+noise(pos*7.2)*.28;
  float footprint=max(length(dFdx(pos)),length(dFdy(pos)));
  float grain=(noise(pos*29.0)-.5)*(1.0-smoothstep(.035,.11,footprint));
  float strata=0.5+0.5*sin(pos.y*21.0+noise(pos*4.0)*5.0);
  color*=mix(.64,1.21,mineral+grain*.22+strata*.12);
  rough=mix(.77,.92,mineral);
 }
 if(pavement){
  vec2 p=vec2((stone_position.x+4.5)/1.5,stone_position.z/3.0);
  p.x+=mod(floor(p.y),2.0)*0.5;
  vec2 cell=floor(p);vec2 local=fract(p);
  vec2 edges=min(local,1.0-local);
  float seam=1.0-smoothstep(0.006,0.020,min(edges.x,edges.y));
  float tile=hash(vec3(cell,1.0));
  color*=mix(0.96,1.04,tile)*(1.0-seam*0.18);
  if(detailed_pavement){
   // Derivatives come from continuous course coordinates, not from the
   // cell's random offset. The offset varies the stones without distant shimmer.
   vec2 stone_uv = stone_position.xz / 6.6;
   vec2 dx = dFdx(stone_uv);
   vec2 dy = dFdy(stone_uv);
   vec2 slab = floor(vec2((stone_position.x+4.5)/3.0,stone_position.z/3.0));
   vec2 variation = vec2(hash(vec3(slab,4.0)),hash(vec3(slab,8.0)))*.61;
   vec2 coord = stone_uv + variation;
   vec3 current = road_sample(biome_index,coord,dx,dy);
   vec3 next = biome_blend > .001 ? road_sample(next_biome,coord,dx,dy) : current;
   vec3 dyed = mix(current,next,biome_blend);
   vec3 citadel = vec3(.25,.30,.38);
   vec3 wilds = vec3(.22,.32,.30);
   vec3 ember = vec3(.34,.255,.285);
   vec3 a = biome_index < .5 ? citadel : biome_index < 1.5 ? wilds : ember;
   vec3 b = next_biome < .5 ? citadel : next_biome < 1.5 ? wilds : ember;
   float tone = dot(dyed,vec3(.2126,.7152,.0722));
   color=mix(a,b,biome_blend)*mix(.80,1.14,tone)*mix(.93,1.06,tile);
   color*=1.-seam*.15;
   // Low-contrast, derivative-filtered inlays define lane boundaries. Their
   // thin broken lengths are decorative, never a hazard/reward indicator.
   float lane_line=abs(abs(stone_position.x)-1.30);
   float aa=max(.012,fwidth(lane_line));
   float lane_mask=1.-smoothstep(.018-aa,.045+aa,lane_line);
   float broken=1.-smoothstep(.45,.52,abs(fract(stone_position.z/4.)-.50));
   color=mix(color,vec3(.49,.59,.65),lane_mask*broken*.23);
   float shoulder=smoothstep(3.52,4.52,abs(stone_position.x));
   color*=1.-shoulder*.31;
   if(stormhold_road && biome_index<.5){
    float grade_fade=1.0-biome_blend;
    vec2 road=stone_position.xz;
    float q=noise(vec3(road*.83,4.0));
    float m=noise(vec3(road*4.8,1.3));
    float rainfall=smoothstep(.48,.83,q*.72+m*.28);
    float tile_depth=(1.0-smoothstep(.012,.06,min(edges.x,edges.y)));
    float patch_var=(.78+.36*q)*(.87+.24*m)*(1.0-.29*tile_depth);
    float dust_tone=.18+.38*tone;
    vec3 exposed=vec3(.22,.255,.29)*patch_var*mix(.82,1.13,dust_tone);
    color=mix(color,exposed,grade_fade*.91);
    color*=mix(1.0,.78,grade_fade*rainfall);
    rough=mix(rough,mix(.88,.33,rainfall),grade_fade);
    shininess=mix(shininess,mix(.22,.51,rainfall),grade_fade);
    // Edge-softened diagonal seams avoid rail-like highlights in the play lanes.
    float seam_highlight=smoothstep(.015,.026,edges.y)*(1.0-smoothstep(.044,.068,edges.y));
    color+=vec3(.034,.042,.051)*seam_highlight*grade_fade*(1.0-smoothstep(.025,.2,length(dFdy(road))));
   }
   float rim=abs(abs(stone_position.x)-4.29);
   float trim=1.-smoothstep(.030,.066+fwidth(rim),rim);
   color=mix(color,vec3(.65,.47,.26),trim*.60);

  }
 }
 // Compatibility rendering has a narrow output range. Reserve the brightest
 // values for collectibles, windows and action cues instead of broad walls.
 if(lava_seam){
  // Dark cooled plates; glow stays in broken, narrow seams under the bridge.
  vec2 q=stone_position.xz*vec2(.90,.58);
  q.y-=TIME*lava_flow;
  q.x+=.22*sin(q.y*1.7);
  q.y+=.16*cos(q.x*3.4);
  vec2 cell=floor(q);
  vec2 v=abs(fract(q)-.5);
  float rim=smoothstep(.41,.50,max(v.x,v.y));
  rim*=smoothstep(.10,.70,hash(vec3(cell,3.0))+.18*sin(q.y*4.1));
  color=mix(vec3(.095,.043,.061),vec3(.52,.13,.035),rim);
  EMISSION=vec3(.55,.075,.008)*rim*.58;
 } else {
  EMISSION=paint.rgb*glow*0.30;
 }
 ALBEDO=color*0.70;
 ROUGHNESS=rough;
 METALLIC=metal*0.34;SPECULAR=shininess;
}
