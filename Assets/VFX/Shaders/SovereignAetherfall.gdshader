shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// Local instances share this per-attack shader: launch, sword, landing.
uniform float mode = 0.0;
uniform float elapsed = 0.0;
uniform float strength = 0.0;
uniform float flight = 0.0;
uniform float motes = 0.0;
uniform float detail_level = 1.0;
float hash21(vec2 p) { p=fract(p*vec2(127.1,311.7)); p+=dot(p,p+41.73); return fract(p.x*p.y); }
float noise2(vec2 p) {
    vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
    return mix(mix(hash21(i),hash21(i+vec2(1.0,0.0)),f.x),mix(hash21(i+vec2(0.0,1.0)),hash21(i+vec2(1.0)),f.x),f.y);
}
void fragment() {
    vec2 q=(UV-0.5)*2.0;
    vec3 cyan=vec3(0.18,0.68,1.0), gold=vec3(1.0,0.72,0.30), white=vec3(0.85,0.95,1.0);
    vec3 light=vec3(0.0); float alpha=0.0;
    float t=elapsed;
    float n=noise2(q*5.0+vec2(t*0.7,-t*1.1));
    float fine=n;
    if (detail_level>0.5) fine=noise2(q*12.0+vec2(-t*1.3,t*1.7));
    if (mode < 0.5) {
        // Ground seal: elliptical concentric arcs, gaps and rising wisps.
        vec2 e=vec2(q.x,q.y*2.9); float r=length(e); float a=atan(e.y,e.x);
        float arcs=step(0.20,fract(a*3.0/6.2831853+t*0.11));
        float ring=exp(-abs(r-0.52)*75.0)*arcs + exp(-abs(r-0.32)*85.0)*0.6;
        float rays=pow(max(0.0,cos(a*8.0+t*2.0)),16.0)*exp(-abs(r-0.43)*12.0);
        light+=(gold*ring*0.55+white*rays*0.2+cyan*exp(-r*3.5)*0.25)*strength;
    } else if (mode < 1.5) {
        // Independently advected filaments around the moving sword socket.
        float r=length(q); float a=atan(q.y,q.x);
        float stream=exp(-abs(q.x+(n-0.5)*0.22)*9.0)*exp(-abs(q.y)*1.8);
        float threads=pow(max(0.0,sin(q.y*18.0-t*8.0+n*5.0)),8.0);
        float arcs=exp(-abs(r-(0.32+fine*0.06))*38.0)*pow(max(0.0,cos(a*4.0-t*5.0)),8.0);
        light+=(cyan*stream*(0.28+threads*0.25)+white*arcs*0.24+gold*exp(-r*6.0)*0.38)*strength;
        light+=cyan*stream*threads*flight*0.20;
    } else {
        // Expanding ground ring and a short ascending prismatic impact column.
        vec2 e=vec2(q.x,q.y*2.4); float r=length(e);
        float ring=exp(-abs(r-(0.14+(1.0-strength)*0.56))*55.0)*strength;
        float column=exp(-abs(q.x+(n-0.5)*0.08)*9.0)*(1.0-smoothstep(-0.35,0.42,q.y));
        float flares=pow(max(0.0,sin(q.y*18.0-t*5.0+fine*5.0)),7.0);
        light+=cyan*ring*0.55+white*column*strength*(0.25+flares*0.20)+gold*exp(-r*6.0)*strength*0.4;
        vec2 f=q*9.0+vec2(0.0,t*1.4), id=floor(f), cell=fract(f)-0.5;
        float spark=exp(-length(cell-(vec2(hash21(id+2.0),hash21(id+9.0))-0.5)*0.6)*24.0);
        spark*=step(0.84,hash21(id+18.0))*exp(-length(q)*3.0)*motes;
        light+=white*spark*0.7;
        alpha=exp(-r*4.0)*strength*0.04;
    }
    float bound=smoothstep(0.0,0.08,UV.x)*(1.0-smoothstep(0.92,1.0,UV.x))*smoothstep(0.0,0.08,UV.y)*(1.0-smoothstep(0.92,1.0,UV.y));
    COLOR=vec4(clamp(light*bound,0.0,1.0),clamp(alpha*bound,0.0,0.1));
}
