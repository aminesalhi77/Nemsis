shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// A local, time-deformed fire field; no copied flame art or screen sampling.
uniform float elapsed = 0.0;
uniform float source_u = 0.1;
uniform float target_u = 0.9;
uniform float aspect_ratio = 1.0;
uniform float pressure = 0.0;
uniform float reach = 0.0;
uniform float flame = 0.0;
uniform float contact = 0.0;
uniform float sparks = 0.0;
uniform float detail_level = 1.0;
float hash21(vec2 p) { p=fract(p*vec2(127.1,311.7)); p+=dot(p,p+41.73); return fract(p.x*p.y); }
float noise2(vec2 p) {
    vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
    return mix(mix(hash21(i),hash21(i+vec2(1.0,0.0)),f.x),mix(hash21(i+vec2(0.0,1.0)),hash21(i+vec2(1.0)),f.x),f.y);
}
void fragment() {
    vec2 uv=UV;
    float x=(uv.x-source_u)/max(target_u-source_u,0.001);
    float y=(uv.y-0.5)*2.0, t=elapsed;
    float n=noise2(vec2(x*5.8-t*3.4,y*3.5+t*0.8));
    float roll=noise2(vec2(x*11.2-t*4.8+n*1.4,y*6.0-t*0.7));
    float fine=roll;
    if (detail_level>0.5) fine=noise2(vec2(x*21.0-t*7.6+roll,y*11.0+t*1.2));
    float along=clamp(x,0.0,1.0);
    float start=smoothstep(-0.04,0.08,x);
    float front=1.0-smoothstep(reach-0.09,reach+0.04,x);
    float active=start*front*flame;
    // Convecting rolls deform the silhouette and the interior independently.
    float center=sin(x*7.0-t*3.3+n*2.0)*0.06+(n-0.5)*0.19;
    float width=max(0.05,0.11+along*0.40+(n-0.5)*0.21+(roll-0.5)*0.15);
    float d=abs(y-center);
    float edge=1.0-smoothstep(width*0.75,width+0.16,d);
    float body=1.0-smoothstep(width*0.30,width*0.88,d);
    float core=1.0-smoothstep(width*0.05,width*0.48,d);
    float turbulence=smoothstep(0.27,0.72,n*0.55+roll*0.45);
    float filaments=pow(max(0.0,sin(x*22.0-y*14.0-t*8.0+n*4.0)),8.0);
    vec3 coal=vec3(0.32,0.035,0.01), red=vec3(0.72,0.10,0.012), orange=vec3(1.0,0.36,0.035), hot=vec3(1.0,0.84,0.40);
    vec3 light=coal*edge*active*(0.55+n*0.3)+red*body*active*(0.35+turbulence*0.35);
    light+=orange*body*active*smoothstep(0.33,0.76,roll*0.6+fine*0.4)*0.45;
    light+=hot*core*active*(0.16+filaments*0.18)*(0.85+0.15*sin(t*10.0+n*4.0));
    vec2 src=vec2((uv.x-source_u)*aspect_ratio,uv.y-0.5);
    vec2 dst=vec2((uv.x-target_u)*aspect_ratio,uv.y-0.5);
    float sr=length(src), dr=length(dst);
    light+=orange*exp(-sr*7.0)*pressure*0.35+hot*exp(-sr*17.0)*pressure*0.32;
    light+=red*exp(-dr*6.0)*contact*0.38+hot*exp(-dr*18.0)*contact*0.48;
    vec2 f=vec2(x*18.0-t*2.8,(y+(n-0.5)*0.08)*11.0+t*0.8);
    vec2 id=floor(f), pos=fract(f)-0.5;
    float ember=exp(-length(pos-(vec2(hash21(id+2.0),hash21(id+9.0))-0.5)*0.6)*23.0);
    ember*=step(0.84,hash21(id+18.0))*start*front*sparks;
    light+=hot*ember*0.35;
    float smoke=edge*active*(0.07+n*0.10)+exp(-dr*5.0)*contact*0.05;
    float bound=smoothstep(0.0,0.06,uv.x)*(1.0-smoothstep(0.94,1.0,uv.x))*smoothstep(0.0,0.08,uv.y)*(1.0-smoothstep(0.92,1.0,uv.y));
    COLOR=vec4(clamp(light*bound,0.0,1.0),clamp(smoke*bound,0.0,0.20));
}
