shader_type canvas_item;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void fragment(){
vec2 p=UV;
float grain=noise(p*vec2(95.0,1800.0));
float broad=noise(p*vec2(7.0,90.0));
float fibers=sin(p.y*850.0+noise(p*vec2(5.0,25.0))*12.0);
float light=0.72+0.28*sin(p.y*3.14159);
vec3 wood=mix(vec3(0.19,0.065,0.022),vec3(0.69,0.32,0.10),broad*0.7+grain*0.3);
wood*=light+fibers*0.045;
float edge=min(min(p.x,1.0-p.x)*6.0,min(p.y,1.0-p.y));
float rail=max(1.0-smoothstep(0.015,0.05,abs(p.y-0.49)),1.0-smoothstep(0.015,0.06,abs(p.y-0.95)));
wood+=vec3(0.25,0.15,0.07)*rail;
wood*=0.55+0.45*smoothstep(0.0,0.035,edge);
COLOR=vec4(wood,1.0);
}