shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// Local attack-space field: gathering, moving spectral wake and contact only.
uniform float elapsed = 0.0;
uniform float source_u = 0.1;
uniform float target_u = 0.9;
uniform float aspect_ratio = 1.0;
uniform float charge = 0.0;
uniform float reach = 0.0;
uniform float body = 0.0;
uniform float contact = 0.0;
uniform float curl = 0.0;
uniform float detail_level = 1.0;
float hash21(vec2 p) {
    p = fract(p * vec2(127.1,311.7));
    p += dot(p,p+41.73);
    return fract(p.x*p.y);
}
float noise2(vec2 p) {
    vec2 id=floor(p), f=fract(p);
    f=f*f*(3.0-2.0*f);
    return mix(mix(hash21(id),hash21(id+vec2(1.0,0.0)),f.x),
               mix(hash21(id+vec2(0.0,1.0)),hash21(id+vec2(1.0)),f.x),f.y);
}
void fragment() {
    vec2 uv=UV;
    float x=(uv.x-source_u)/max(target_u-source_u,0.001);
    float y=(uv.y-0.5)*2.0;
    float t=elapsed;
    float n=noise2(vec2(x*6.0-t*1.7,y*3.0+t*0.5));
    float detail=n;
    if (detail_level>0.5) detail=noise2(vec2(x*13.0-t*2.8,y*7.0-t*0.7));
    float front=1.0-smoothstep(reach-0.08,reach+0.035,x);
    float start=smoothstep(-0.04,0.06,x);
    float active=start*front*body;
    float displaced=y-(n-0.5)*0.18-sin(x*8.0-t*3.0)*0.06;
    float envelope=exp(-abs(displaced)*(3.4+clamp(x,0.0,1.0)*1.5));
    float rifts=pow(max(0.0,sin(x*19.0-displaced*12.0-t*5.5+n*4.0)),9.0);
    float hollow=smoothstep(0.28,0.78,n*0.62+detail*0.38);
    vec3 shadow=vec3(0.12,0.07,0.20);
    vec3 spectral=vec3(0.29,0.58,0.42);
    vec3 rune=vec3(0.67,0.90,0.64);
    vec3 violet=vec3(0.39,0.20,0.52);
    vec3 light=shadow*envelope*active*(0.35+0.25*n);
    light+=spectral*envelope*active*hollow*0.25;
    light+=rune*envelope*active*rifts*0.11;
    vec2 src=vec2((uv.x-source_u)*aspect_ratio,uv.y-0.5);
    vec2 dst=vec2((uv.x-target_u)*aspect_ratio,uv.y-0.5);
    float sr=length(src), dr=length(dst);
    float source_glow=exp(-sr*9.0)*charge;
    float source_ring=exp(-abs(sr-(0.10+0.02*sin(t*3.0)))*48.0)*charge;
    float hit_glow=exp(-dr*15.0)*contact;
    float hit_ring=exp(-abs(dr-(0.06+curl*0.12))*45.0)*contact;
    light+=spectral*(source_glow*0.35+source_ring*0.28+hit_ring*0.30);
    light+=rune*hit_glow*0.38+violet*exp(-dr*6.0)*contact*0.17;
    vec2 cellspace=vec2(x*17.0-t*1.7,y*9.0+t*0.55);
    vec2 cell=floor(cellspace), local=fract(cellspace)-0.5;
    vec2 jitter=(vec2(hash21(cell+2.0),hash21(cell+9.0))-0.5)*0.6;
    float mote=exp(-length(local-jitter)*23.0)*step(0.87,hash21(cell+17.0));
    light+=rune*mote*active*exp(-abs(y)*2.0)*0.33;
    float opacity=envelope*active*(0.06+0.08*n)+exp(-dr*7.0)*contact*0.06;
    float bound=smoothstep(0.0,0.06,uv.x)*(1.0-smoothstep(0.94,1.0,uv.x));
    bound*=smoothstep(0.0,0.08,uv.y)*(1.0-smoothstep(0.92,1.0,uv.y));
    COLOR=vec4(clamp(light*bound,0.0,1.0),clamp(opacity*bound,0.0,0.24));
}
