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
        light+=amber*glow*0.7+hot*(glow*0.32+ring*arc*0.33);
        opacity=glow*0.08;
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
        light+=(amber*glow*0.30+hot*cut*0.48)*trail;
        // Layered crystal teeth emerge as the wave reaches each local cell.
        vec2 grid=vec2(x*13.0, y);
        float cell=floor(grid.x), local=fract(grid.x)-0.5;
        float seed=hash21(vec2(cell,3.2));
        float arrived=smoothstep(cell/13.0-0.06,cell/13.0+0.035,reach)*trail;
        float tooth_height=(0.14+seed*0.38)*arrived;
        float side=abs(local+(y*0.7)*(seed-0.5));
        float tooth=(1.0-smoothstep(0.21,0.25,side))*smoothstep(-0.03,0.03,-y)*
                    (1.0-smoothstep(tooth_height-0.04,tooth_height+0.02,-y));
        float facets=0.35+0.55*step(local,0.0)+fine*0.15;
        light+=(dark*0.75+amber*0.35)*tooth*facets*arrived;
        opacity+=tooth*0.65*arrived;
        vec2 src=vec2((uv.x-source_u)*aspect_ratio,uv.y-0.64);
        vec2 dst=vec2((uv.x-target_u)*aspect_ratio,uv.y-0.64);
        float sr=length(src), dr=length(dst);
        float blast=exp(-dr*12.0)*impact;
        float shock=exp(-abs(dr-(0.04+(1.0-impact)*0.28))*42.0)*impact;
        light+=hot*(exp(-sr*18.0)*origin*0.55+blast*0.7)+amber*(exp(-sr*6.0)*origin*0.35+shock*0.5);
        // Faceted target spires grow at contact, not during travel.
        float bx=dst.x*8.0;
        float shard_id=floor(bx+0.5);
        float shard_x=fract(bx+0.5)-0.5;
        float shard_seed=hash21(vec2(shard_id,17.0));
        float shard_height=(0.14+shard_seed*0.28)*impact;
        float shard_width=max(0.01,0.34-abs(dst.y)*1.2);
        float shard=(1.0-smoothstep(shard_width,shard_width+0.08,abs(shard_x)))*
                    smoothstep(-0.02,0.02,-dst.y)*(1.0-smoothstep(shard_height-0.04,shard_height+0.02,-dst.y));
        shard*=(1.0-smoothstep(0.15,0.75,abs(dst.x)*4.0))*impact;
        light+=(dark*0.75+amber*(0.35+0.35*step(shard_x,0.0)))*shard;
        opacity+=shard*0.55;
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
