shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
uniform float elapsed = 0.0;
uniform float source_u = 0.1;
uniform float target_u = 0.9;
uniform float aspect_ratio = 1.0;
uniform float gathering = 0.0;
uniform float reach = 0.0;
uniform float wave = 0.0;
uniform float contact = 0.0;
uniform float dust = 0.0;
uniform float detail_level = 1.0;
float hash21(vec2 p) { p=fract(p*vec2(127.1,311.7)); p+=dot(p,p+41.73); return fract(p.x*p.y); }
float noise2(vec2 p) {
    vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
    return mix(mix(hash21(i),hash21(i+vec2(1.0,0.0)),f.x),mix(hash21(i+vec2(0.0,1.0)),hash21(i+vec2(1.0)),f.x),f.y);
}
void fragment() {
    vec2 uv=UV;
    float segment=max(target_u-source_u,0.001);
    float x=(uv.x-source_u)/segment;
    float y=(uv.y-0.70)*2.0;
    vec2 src=vec2((uv.x-source_u)*aspect_ratio,uv.y-0.70);
    vec2 dst=vec2((uv.x-target_u)*aspect_ratio,uv.y-0.70);
    float n=noise2(vec2(x*11.0,y*8.0));
    float fine=n;
    if (detail_level>0.5) fine=noise2(vec2(x*25.0,y*18.0));
    float inside=smoothstep(-0.03,0.03,x)*(1.0-smoothstep(0.97,1.03,x));
    float ahead=1.0-smoothstep(reach-0.05,reach+0.025,x);
    float trail=inside*ahead*wave;
    float fissure=exp(-abs(y+(n-0.5)*0.09)*34.0)*trail;
    vec3 green=vec3(0.28,0.58,0.32), ghost=vec3(0.64,0.95,0.56), stone=vec3(0.16,0.19,0.16);
    vec3 light=green*fissure*0.36;
    float alpha=0.0;
    // Each cell independently rises as the authored wave reaches it. Rounded
    // headstones have chipped edges and split stone/engraving shading.
    float grid=x*9.0;
    float id=floor(grid), local=fract(grid)-0.5;
    float seed=hash21(vec2(id,9.2));
    float arrived=smoothstep(id/9.0-0.06,id/9.0+0.05,reach)*trail;
    float height=(0.25+seed*0.19)*arrived;
    float tx=local+(seed-0.5)*y*0.5;
    float h=max(height,0.001);
    float cy=(-y)/h;
    float edge=max(abs(tx)*2.4, max(-cy,cy-0.72)+0.50);
    float chip=(fine-0.5)*0.075;
    float slab=(1.0-smoothstep(0.46+chip,0.51+chip,edge))*arrived;
    float engraving=exp(-abs(tx)*48.0)*smoothstep(0.15,0.24,cy)*(1.0-smoothstep(0.65,0.74,cy));
    engraving+=exp(-abs(cy-0.48)*65.0)*(1.0-smoothstep(0.08,0.20,abs(tx)));
    light+=(stone*(0.65+fine*0.35)+green*engraving*0.45)*slab;
    alpha+=slab*0.68;
    // Drifting low fog, lit by the fracture, remains local to the wave.
    float fog=noise2(vec2(x*7.0-elapsed*0.32,y*5.0+elapsed*0.55));
    float mist=exp(-abs(y)*4.0)*smoothstep(0.35,0.72,fog)*inside*ahead*dust;
    light+=green*mist*0.14;
    alpha+=mist*0.11;
    float source_r=length(src), target_r=length(dst);
    float ground_pulse=exp(-abs(length(vec2(src.x,src.y*2.6))-0.15)*28.0)*gathering;
    float impact_glow=exp(-target_r*9.0)*contact;
    float ring=exp(-abs(length(vec2(dst.x,dst.y*2.4))-(0.04+(1.0-contact)*0.25))*38.0)*contact;
    light+=green*(ground_pulse*0.4+ring*0.5)+ghost*impact_glow*0.35;
    vec2 field=vec2(x*16.0-elapsed*0.5,y*11.0+elapsed*0.9);
    vec2 cell=floor(field), pos=fract(field)-0.5;
    float mote=exp(-length(pos-(vec2(hash21(cell+1.0),hash21(cell+7.0))-0.5)*0.6)*22.0);
    mote*=step(0.86,hash21(cell+22.0))*inside*ahead*dust*exp(-abs(y)*2.5);
    light+=ghost*mote*0.45;
    float bound=smoothstep(0.0,0.05,uv.x)*(1.0-smoothstep(0.95,1.0,uv.x))*smoothstep(0.0,0.06,uv.y)*(1.0-smoothstep(0.94,1.0,uv.y));
    COLOR=vec4(clamp(light*bound,0.0,1.0),clamp(alpha*bound,0.0,0.8));
}
