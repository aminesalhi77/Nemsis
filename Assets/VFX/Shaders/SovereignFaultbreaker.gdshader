shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// One bounded local pass. Ground and sword charge are separate instances.
uniform float elapsed = 0.0;
uniform float mode = 0.0;
uniform float source_u = 0.1;
uniform float target_u = 0.9;
uniform float aspect_ratio = 1.0;
uniform float charge = 0.0;
uniform float origin = 0.0;
uniform float reach = 0.0;
uniform float fissure = 0.0;
uniform float impact = 0.0;
uniform float debris = 0.0;
uniform float detail_level = 1.0;
float hash21(vec2 p) {
    p = fract(p * vec2(127.1,311.7));
    p += dot(p,p+41.73);
    return fract(p.x*p.y);
}
float noise2(vec2 p) {
    vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
    return mix(mix(hash21(i),hash21(i+vec2(1.0,0.0)),f.x),mix(hash21(i+vec2(0.0,1.0)),hash21(i+vec2(1.0)),f.x),f.y);
}
void fragment() {
    vec2 uv=UV;
    vec3 amber=vec3(1.0,0.48,0.08), hot=vec3(1.0,0.87,0.54), dark=vec3(0.28,0.12,0.08);
    vec3 light=vec3(0.0);
    float opacity=0.0;
    if (mode > 0.5) {
        vec2 q=(uv-0.5)*2.0;
        float radius=length(q);
        float n=noise2(q*4.5+vec2(elapsed*1.7,-elapsed*2.0));
        float glow=exp(-radius*3.5)*charge;
        float arc=pow(max(0.0,cos(atan(q.y,q.x)*5.0+elapsed*7.0+n*3.0)),14.0);
        float ring=exp(-abs(radius-(0.46+n*0.08))*30.0)*charge;
        // This charge is rendered on a square ColorRect. Fade BOTH the
        // premultiplied glow and opacity to zero inside a circular boundary,
        // so the corners and straight edges never show as a translucent box.
        float circular_fade=1.0-smoothstep(0.70,0.96,radius);
        light+=(amber*glow*0.7+hot*(glow*0.32+ring*arc*0.33))*circular_fade;
        opacity=glow*0.08*circular_fade;
    } else {
        float segment=max(target_u-source_u,0.001);
        float x=(uv.x-source_u)/segment;
        float y=(uv.y-0.64)*2.0;
        float n=noise2(vec2(x*10.0,y*8.0));
        float fine=n;
        if (detail_level>0.5) fine=noise2(vec2(x*24.0,y*15.0));
        float path=(n-0.5)*0.10;
        float dist=abs(y-path);
        float cut=1.0-smoothstep(0.0,0.012+fine*0.015,dist);
        float glow=exp(-dist*13.0);
        float ahead=1.0-smoothstep(reach-0.07,reach+0.025,x);
        float inside=smoothstep(-0.035,0.04,x)*(1.0-smoothstep(0.98,1.04,x));
        float trail=inside*ahead*fissure;
        // Branching hairline fractures and a hot leading pulse cool behind
        // the wave. Fine structure adds detail without extra full-screen passes.
        float branch_curve=0.09*sin(x*23.0+n*4.0)+(n-0.5)*0.12;
        float branch_distance=abs(y-path-branch_curve);
        float branch=exp(-branch_distance*75.0)*smoothstep(0.38,0.72,fine);
        float front_pulse=exp(-abs(x-reach)*38.0);
        float cooling=0.38+0.62*exp(-max(0.0,reach-x)*6.0);
        light+=(amber*glow*0.23+hot*cut*0.36*cooling+amber*branch*0.19)*trail;
        light+=hot*front_pulse*exp(-dist*13.0)*trail*0.30;
        // Native-sampled faceted fragments form the physical wave above this
        // shader. Keep the emissive fracture beneath them instead of doubling
        // the older procedural triangles.
        vec2 src=vec2((uv.x-source_u)*aspect_ratio,uv.y-0.64);
        vec2 dst=vec2((uv.x-target_u)*aspect_ratio,uv.y-0.64);
        float sr=length(src), dr=length(dst);
        float blast=exp(-dr*12.0)*impact;
        float shock=exp(-abs(dr-(0.04+(1.0-impact)*0.28))*42.0)*impact;
        float source_shock=exp(-abs(length(vec2(src.x,src.y*2.3))-(0.05+(1.0-origin)*0.26))*42.0)*origin;
        float target_shock=exp(-abs(length(vec2(dst.x,dst.y*2.2))-(0.08+(1.0-impact)*0.37))*34.0)*impact;
        light+=hot*(exp(-sr*18.0)*origin*0.55+blast*0.7)+amber*(exp(-sr*6.0)*origin*0.35+shock*0.5);
        light+=amber*(source_shock*0.24+target_shock*0.35);
        // Contact debris is emitted by the attack-specific fragment sampler.
        float dust_noise=noise2(vec2(uv.x*17.0-elapsed*0.4,uv.y*12.0+elapsed*0.9));
        float dust=(exp(-sr*7.0)*origin+exp(-dr*5.0)*debris)*smoothstep(0.24,0.75,dust_noise);
        opacity+=dust*0.14;
        light+=dark*dust*0.16;
        // Sparse rising flecks are deterministic and have no particle loop.
        vec2 field=vec2((uv.x-target_u)*aspect_ratio*15.0, (uv.y-0.64)*13.0+elapsed*1.4);
        vec2 id=floor(field), f=fract(field)-0.5;
        float fleck=exp(-length(f-(vec2(hash21(id+2.0),hash21(id+7.0))-0.5)*0.55)*22.0);
        fleck*=step(0.83,hash21(id+21.0))*exp(-dr*5.0)*debris;
        light+=hot*fleck*0.75;
        opacity+=exp(-dr*5.0)*impact*0.08;
    }
    float bound=smoothstep(0.0,0.05,uv.x)*(1.0-smoothstep(0.95,1.0,uv.x))*smoothstep(0.0,0.06,uv.y)*(1.0-smoothstep(0.94,1.0,uv.y));
    COLOR=vec4(clamp(light*bound,0.0,1.0),clamp(opacity*bound,0.0,0.8));
}
