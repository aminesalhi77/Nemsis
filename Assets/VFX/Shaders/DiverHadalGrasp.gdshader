shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// Bounded local field, driven by authored absolute time; no screen texture.
uniform float elapsed = 0.0;
uniform float source_u = 0.1;
uniform float target_u = 0.9;
uniform float aspect_ratio = 1.0;
uniform float charge = 0.0;
uniform float reach = 0.0;
uniform float tendrils = 0.0;
uniform float contact = 0.0;
uniform float motes = 0.0;
uniform float detail_level = 1.0;
float hash21(vec2 p) { p=fract(p*vec2(127.1,311.7)); p+=dot(p,p+41.73); return fract(p.x*p.y); }
float noise2(vec2 p) {
    vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
    return mix(mix(hash21(i),hash21(i+vec2(1.0,0.0)),f.x),mix(hash21(i+vec2(0.0,1.0)),hash21(i+vec2(1.0)),f.x),f.y);
}
void fragment() {
    vec2 uv=UV;
    float segment=max(target_u-source_u,0.001);
    float x=(uv.x-source_u)/segment, y=(uv.y-0.5)*2.0, t=elapsed;
    float along=clamp(x,0.0,1.0);
    float n=noise2(vec2(x*7.0-t*1.7,y*4.5+t*0.6));
    float fine=n;
    if (detail_level>0.5) fine=noise2(vec2(x*15.0-t*3.0,y*9.0-t*0.9));
    float taper=smoothstep(-0.04,0.08,x);
    float front=1.0-smoothstep(reach-0.07,reach+0.035,x);
    float active=taper*front*tendrils;
    // Unequal, flowing curved arms wrap the advancing shadow, terminating at
    // the authored moving front. They deform rather than translating a still.
    float drift=(n-0.5)*0.12;
    float aperture=0.08+0.29*along;
    float a=sin(x*8.5-t*3.2+n*2.3)*0.09;
    float b=sin(x*11.0-t*2.5+1.7+n*2.1)*0.07;
    float d1=abs(y-(aperture+a+drift));
    float d2=abs(y-(-aperture+b-drift));
    float d3=abs(y-(sin(x*12.0-t*4.3+fine*3.0)*0.10));
    float arms=(exp(-d1*30.0)+exp(-d2*30.0))*active;
    float vein=exp(-d3*42.0)*active;
    float haze=exp(-abs(y)*4.5)*active*(0.35+n*0.65);
    vec3 abyss=vec3(0.16,0.045,0.31), violet=vec3(0.38,0.13,0.68), teal=vec3(0.15,0.62,0.65), core=vec3(0.75,0.79,1.0);
    vec3 light=abyss*haze*0.7+violet*arms*(0.28+fine*0.22)+teal*vein*0.22;
    light+=core*pow(max(0.0,sin(x*25.0-t*7.0+n*4.0)),10.0)*vein*0.12;
    vec2 src=vec2((uv.x-source_u)*aspect_ratio,uv.y-0.5);
    vec2 dst=vec2((uv.x-target_u)*aspect_ratio,uv.y-0.5);
    float sr=length(src), dr=length(dst);
    float aura=exp(-sr*8.0)*charge;
    float charge_ring=exp(-abs(sr-(0.08+0.025*sin(t*5.0)))*50.0)*charge;
    float impact_glow=exp(-dr*13.0)*contact;
    float impact_ring=exp(-abs(dr-(0.06+0.04*(1.0-contact)))*55.0)*contact;
    light+=violet*(aura*0.4+charge_ring*0.32+impact_ring*0.4)+core*(aura*0.14+impact_glow*0.42);
    // Sparse suspended motes travel down-current within the attack envelope.
    vec2 field=vec2(x*17.0-t*2.0,y*10.0+t*0.4);
    vec2 id=floor(field), p=fract(field)-0.5;
    float particle=exp(-length(p-(vec2(hash21(id+2.0),hash21(id+9.0))-0.5)*0.6)*23.0);
    particle*=step(0.86,hash21(id+18.0))*taper*front*motes*exp(-abs(y)*2.0);
    light+=teal*particle*0.45;
    float alpha=(haze*0.12+arms*0.035+impact_glow*0.06);
    float bound=smoothstep(0.0,0.06,uv.x)*(1.0-smoothstep(0.94,1.0,uv.x))*smoothstep(0.0,0.08,uv.y)*(1.0-smoothstep(0.92,1.0,uv.y));
    COLOR=vec4(clamp(light*bound,0.0,1.0),clamp(alpha*bound,0.0,0.26));
}
