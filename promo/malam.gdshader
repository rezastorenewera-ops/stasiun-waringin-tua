shader_type spatial;
render_mode unshaded;
uniform float cry;
varying vec3 pos;
varying vec4 pigment;
void vertex() {
	pos = VERTEX;
	pigment = CUSTOM0;
	float jaw = (1.0-smoothstep(1.51,1.56,pos.y))*(1.0-smoothstep(-0.16,-0.08,pos.z));
	VERTEX.y -= 0.048*jaw*cry;
}
float rand2(vec2 p) {
	vec3 q = fract(p.xyx*vec3(.11369,.13787,.13731));
	q += dot(q, q.yzx+19.19);
	return fract((q.x+q.y)*q.z);
}
float grain(vec2 p) {
	vec2 f=fract(p), a=f*f*(3.0-2.0*f), k=floor(p);
	return mix(mix(rand2(k),rand2(k+vec2(1,0)),a.x),mix(rand2(k+vec2(0,1)),rand2(k+vec2(1)),a.x),a.y);
}
void fragment() {
	vec2 p = pos.xy*1000.0-vec2(0,1614);
	float rough = grain(p*1.9)*.45+grain(p*.411)*.35+.2*grain(p*.14);
	float streak = grain(p*vec2(.21,.021)+rough*.41);
	float lit = max(dot(NORMAL,normalize(vec3(-.78,-.44,.37))),0.);
	float rim = pow(1.-abs(dot(NORMAL,VIEW)),3.);
	vec3 ink = vec3(.27,.29,.29)*(lit*.84+.15+rim*.48)*pow(rough+.25,2.)*(.33+streak);
	vec2 e = vec2(abs(p.x)-31.,p.y+1.0);
	float eye = length(e*vec2(.85,1.14));
	ink *= smoothstep(6.,29.,eye+rough*3.);
	float iris = length(e+vec2(1.,0.));
	vec3 pearl = vec3(.82,.83,.77)*(.48+rough*.7)*smoothstep(1.2,1.9,iris);
	ink += pearl*(1.-smoothstep(6.,7.,eye+rough));
	float w = p.x/(31.+cry*4.);
	float d = (p.y+67.+cry*5.-w*w*6.)/(4.+cry*15.);
	float lip = length(vec2(w,d));
	float row = (p.x+.086*p.y+.62*rough)*.131+step(0.,d)*.41;
	float gap = fract(row);
	float teeth = smoothstep(.57,.71,abs(d)+.17*rough+.19*rand2(vec2(floor(row),sign(d))))*(1.-smoothstep(.86,1.,lip))*smoothstep(.0,.2,gap);
	ink *= smoothstep(.94,1.4,lip+.12*rough);
	ink += vec3(.83,.72,.54)*teeth*(.17+rough*.76)*(.62+.38*rand2(vec2(floor(row),sign(d))));
	if(pos.z > -.105 || pos.y>1.65 || (pos.z<-.207 && pos.y>1.607)) {
		ink = sqrt(max(pigment.rgb,vec3(.006)))*(.14+.5*lit+.35*rim)*(.6+rough);
	}
	ALBEDO=ink;
}
