shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// Two small local instances: a transported eclipse, and a contact-only burst.
uniform float mode = 0.0;
uniform float elapsed = 0.0;
uniform float intensity = 0.0;
uniform float embers = 0.0;
uniform float detail_level = 1.0;
float hash21(vec2 p) { p=fract(p*vec2(127.1,311.7)); p+=dot(p,p+41.73); return fract(p.x*p.y); }
float noise2(vec2 p) {
    vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
    return mix(mix(hash21(i),hash21(i+vec2(1.0,0.0)),f.x),mix(hash21(i+vec2(0.0,1.0)),hash21(i+vec2(1.0)),f.x),f.y);
}
void fragment() {
    vec2 q=(UV-0.5)*2.0;
    float r=length(q), angle=atan(q.y,q.x), t=elapsed;
    // Noise advects through the corona; the dark center is a true occluding
    // disk, not a flat black image or a continuous breath beam.
    float n=noise2(q*5.0+vec2(t*0.9,-t*1.1));
    float fine=n;
    if (detail_level>0.5) fine=noise2(q*11.0+vec2(-t*1.8,t*1.3));
    vec3 violet=vec3(0.39,0.08,0.62), orange=vec3(1.0,0.30,0.035), gold=vec3(1.0,0.78,0.42);
    vec3 light=vec3(0.0); float alpha=0.0;
    if (mode < 0.5) {
        float rim_radius=0.30+(n-0.5)*0.035;
        float disk=(1.0-smoothstep(rim_radius-0.025,rim_radius+0.015,r))*intensity;
        float rim=exp(-abs(r-rim_radius)*52.0)*intensity;
        float corona=exp(-abs(r-0.37)*9.0)*intensity;
        float tongue=pow(max(0.0,sin(angle*7.0-r*18.0-t*4.7+n*4.0)),5.0);
        float arc=pow(max(0.0,cos(angle*3.0+t*2.8+fine*2.0)),8.0);
        light+=violet*corona*(0.18+tongue*0.30)+orange*rim*(0.43+fine*0.3)+gold*rim*arc*0.30;
        light+=orange*tongue*corona*0.25;
        alpha=disk*0.78;
    } else {
        float expanding=0.12+(1.0-intensity)*0.46;
        float ring=exp(-abs(r-expanding)*45.0)*intensity;
        float spokes=pow(max(0.0,cos(angle*6.0+t*1.7+n*3.0)),12.0)*exp(-r*3.2)*intensity;
        light+=violet*ring*0.48+orange*ring*(0.22+fine*0.14)+gold*exp(-r*10.0)*intensity*0.42;
        light+=orange*spokes*0.32;
        vec2 field=q*9.0+vec2(t*0.4,t*1.0), id=floor(field), pos=fract(field)-0.5;
        float spark=exp(-length(pos-(vec2(hash21(id+2.0),hash21(id+9.0))-0.5)*0.6)*23.0);
        spark*=step(0.86,hash21(id+18.0))*exp(-r*3.0)*embers;
        light+=gold*spark*0.55;
        alpha=exp(-r*5.0)*intensity*0.06;
    }
    float bound=smoothstep(0.0,0.07,UV.x)*(1.0-smoothstep(0.93,1.0,UV.x))*smoothstep(0.0,0.07,UV.y)*(1.0-smoothstep(0.93,1.0,UV.y));
    COLOR=vec4(clamp(light*bound,0.0,1.0),clamp(alpha*bound,0.0,0.8));
}
