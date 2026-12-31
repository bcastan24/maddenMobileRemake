shader_type canvas_item;
render_mode unshaded, blend_disabled;
// A football helmet, ray marched. x points out of the face opening, y up, z to its right side.
uniform vec4 shell : source_color;
uniform vec4 mask_col : source_color;
uniform vec4 stripe_a : source_color;
uniform vec4 stripe_b : source_color;
uniform float stripes = 0.0; // 0 none, 1 one band, 2 band with borders.
uniform float metal = 0.0;
uniform float tiger = 0.0;
uniform sampler2D logo : filter_linear_mipmap;
uniform float logo_size = 0.62;
uniform float logo_flip = 1.0;
// Art in the shell's own color would vanish on it: that color becomes this one, and white becomes the shell.
uniform vec4 swap : source_color = vec4(0.);
uniform float facing = 1.0;

vec3 lin(vec3 c) { return pow(c,vec3(2.2)); } // 2D shaders get colors as they are on screen.
float ell(vec3 p, vec3 r) { float k0 = length(p/r); float k1 = length(p/(r*r)); return k0*(k0-1.0)/max(k1,1e-4); }
float smin(float a, float b, float k) { float h = clamp(.5+.5*(b-a)/k,0.,1.); return mix(b,a,h)-k*h*(1.-h); }
float smax(float a, float b, float k) { return -smin(-a,-b,k); }
float seg(vec3 p, vec3 a, vec3 b, float r) { vec3 pa=p-a, ba=b-a; float h=clamp(dot(pa,ba)/dot(ba,ba),0.,1.); return length(pa-ba*h)-r; }
float box2(vec2 p, vec2 b, float r) { vec2 q=abs(p)-b+r; return length(max(q,0.))+min(max(q.x,q.y),0.)-r; }
vec2 rot(vec2 p, float a) { float c=cos(a), s=sin(a); return vec2(c*p.x-s*p.y,s*p.x+c*p.y); }

float body(vec3 p) {
	float d = ell(p-vec3(-.04,.16,0.),vec3(1.06,.90,.80));
	d = smin(d,ell(p-vec3(-.30,-.18,0.),vec3(.80,.72,.72)),.18);
	d = smin(d,ell(p-vec3(.22,-.46,0.),vec3(.62,.50,.70)),.16);
	return d;
}
// The face opening and the trimmed lower edge, seen from the side.
float opening(vec3 p) {
	vec2 q = rot(p.xy-vec2(1.02,-.20),-.10);
	float d = box2(q,vec2(.66,.44),.24);
	// The jaw flaps come forward below it, open at the chin.
	d = min(d,max(box2(p.xy-vec2(1.12,-.74),vec2(.62,.48),.1),abs(p.z)-.44));
	return d;
}
float lower(vec3 p) { return -(p.y+.86-.30*smoothstep(.1,-.9,p.x)+.10*smoothstep(.3,.8,p.x)); }

float shell_d(vec3 p) {
	float b = body(p);
	float raised = .020*smoothstep(.20,.17,abs(p.z))*smoothstep(.35,.6,p.y); // Crown ridge.
	raised += .016*smoothstep(.03,-.01,abs(box2(rot(p.xy-vec2(-.80,.14),.25),vec2(.20,.09),.07)))*step(.2,abs(p.z)); // Vent rim.
	float d = max(b-raised,-(b+.055));
	d = smax(d,-opening(p),.03);
	d = smax(d,lower(p),.03);
	float ear = length(p.xy-vec2(.10,-.30))-.085;
	d = smax(d,-max(ear,.3-abs(p.z)),.02);
	float vent = box2(rot(p.xy-vec2(-.80,.14),.25),vec2(.15,.045),.04);
	return smax(d,-max(vent,.25-abs(p.z)),.015);
}
float pads(vec3 p) {
	float b = body(p)+.10;
	float d = smax(max(b,-(b+.17)),-(opening(p)-.02),.05);
	d = smax(d,lower(p)+.05,.05);
	// Cut into separate cushions.
	float seam = min(abs(fract(p.x*1.6+.2)-.5),abs(fract(p.y*1.7+.35)-.5));
	return d+.022*smoothstep(.10,.0,seam);
}
float bar(vec3 p, float y, float front, float back, float r) {
	vec3 q = p; q.y -= y+.10*(front-p.x)*step(p.x,front);
	vec2 rad = vec2(front-.30,.79);
	vec2 e = (q.xz-vec2(.30,0.));
	float k0 = length(e/rad), k1 = length(e/(rad*rad));
	float ring = k0*(k0-1.0)/max(k1,1e-3);
	return max(length(vec2(ring,q.y))-r,back-p.x);
}
float cage(vec3 p) {
	vec3 q = vec3(p.xy,abs(p.z));
	float r = .036;
	float d = bar(p,-.10,1.30,.36,r);
	d = min(d,bar(p,-.36,1.36,.40,r));
	d = min(d,bar(p,-.62,1.30,.46,r));
	d = min(d,seg(q,vec3(1.00,.27,.20),vec3(1.275,-.10,.19),r));
	d = min(d,seg(q,vec3(1.275,-.10,.19),vec3(1.33,-.36,.20),r));
	d = min(d,seg(q,vec3(1.33,-.36,.20),vec3(1.27,-.62,.21),r));
	d = min(d,seg(q,vec3(.86,-.055,.565),vec3(.90,-.315,.575),r));
	d = min(d,seg(q,vec3(.90,-.315,.575),vec3(.86,-.575,.57),r));
	d = min(d,seg(q,vec3(.40,.0,.79),vec3(.46,-.53,.775),r));
	return d;
}
float clips(vec3 p) {
	vec3 q = vec3(p.xy,abs(p.z));
	float d = length((q-vec3(.38,.01,.775))*vec3(.8,1.,1.))-.062;
	d = min(d,length((q-vec3(.44,-.53,.765))*vec3(.8,1.,1.))-.062);
	d = min(d,length((q-vec3(.97,.30,.19))*vec3(1.,.8,1.))-.062);
	// Chin strap snaps.
	d = min(d,length((q-vec3(.13,-.60,.735)))-.05);
	return d;
}
float strap(vec3 p) {
	vec3 q = vec3(p.xy,abs(p.z));
	float d = seg(q,vec3(.13,-.60,.76),vec3(.62,-.80,.62),.028);
	d = min(d,seg(q,vec3(.62,-.80,.62),vec3(1.02,-.86,.20),.028));
	return min(d,ell(p-vec3(1.04,-.84,0.),vec3(.13,.12,.24)));
}
vec2 scene(vec3 p) {
	vec2 r = vec2(shell_d(p),1.);
	float d = pads(p); if (d<r.x) r = vec2(d,2.);
	d = cage(p); if (d<r.x) r = vec2(d,3.);
	d = clips(p); if (d<r.x) r = vec2(d,4.);
	d = strap(p); if (d<r.x) r = vec2(d,5.);
	return r;
}
vec3 normal(vec3 p) {
	vec2 e = vec2(.0012,-.0012);
	return normalize(e.xyy*scene(p+e.xyy).x+e.yyx*scene(p+e.yyx).x+e.yxy*scene(p+e.yxy).x+e.xxx*scene(p+e.xxx).x);
}
float shade(vec3 o, vec3 d) {
	float t = .04, k = 1.;
	for (int i = 0; i < 40; i++) { float h = scene(o+d*t).x; k = min(k,9.*h/t); t += clamp(h,.02,.12); if (k<.01||t>3.) break; }
	return clamp(k,0.,1.);
}
float occl(vec3 p, vec3 n) {
	float a = 0., w = 1.;
	for (int i = 1; i < 6; i++) { float h = .045*float(i); a += (h-scene(p+n*h).x)*w; w *= .72; }
	return clamp(1.-2.3*a,0.,1.);
}
// A studio: dark room, a wide softbox overhead, a strip each side and a pale floor.
vec3 room(vec3 d) {
	vec3 c = mix(vec3(.10,.11,.13),vec3(.34,.37,.42),smoothstep(-.2,.9,d.y));
	c += vec3(.16,.15,.14)*smoothstep(-.1,-.8,d.y);
	c += vec3(2.6)*smoothstep(.10,.0,box2(d.xz-vec2(.15,.35),vec2(.42,.16),.08))*step(0.,d.y);
	c += vec3(1.5,1.6,1.8)*smoothstep(.07,.0,box2(vec2(d.x+.80,d.y-.15),vec2(.05,.42),.04));
	c += vec3(.9)*smoothstep(.08,.0,box2(vec2(d.x-.88,d.y-.25),vec2(.04,.30),.04));
	return c;
}
void fragment() {
	vec2 uv = (UV-.5)*2.; uv.y = -uv.y;
	uv = uv*1.34+vec2(.0,-.02);
	uv.x *= facing;
	float yaw = -.50, pitch = .13;
	// Camera to the side and a little ahead, so the cage shows its depth.
	vec3 fwd = normalize(vec3(sin(yaw)*cos(pitch),-sin(pitch),-cos(yaw)*cos(pitch)));
	vec3 right = normalize(cross(fwd,vec3(0,1,0)));
	vec3 up = cross(right,fwd);
	vec3 ro = vec3(.13,-.12,0.)-fwd*7.0;
	vec3 rd = normalize(fwd*5.4+right*uv.x+up*uv.y);
	rd = normalize(fwd*7.0+right*uv.x+up*uv.y);
	float t = 5.; vec2 h; bool hit = false;
	for (int i = 0; i < 220; i++) {
		h = scene(ro+rd*t);
		if (h.x<.0007) { hit = true; break; }
		t += h.x*.62;
		if (t>9.5) break;
	}
	if (!hit) { COLOR = vec4(shell.rgb*.35,0.); }
	else {
	vec3 p = ro+rd*t, n = normal(p);
	vec3 base; float gloss = 1., rough = 0., met = 0.;
	if (h.y<1.5) {
		base = lin(shell.rgb); met = metal;
		bool outside = body(p)>-.028;
		if (!outside) { base = vec3(.035); gloss = .15; met = 0.; }
		else {
			if (tiger>.5) {
				float wave = p.x*2.1+.32*sin(p.y*3.1+1.)+.16*sin(p.y*8.+p.x*3.);
				float band = abs(fract(wave)-.5)-.17*smoothstep(-.75,.75,p.y+.25*sin(p.x*9.));
				base = mix(vec3(.02),base,smoothstep(-.012,.012,band));
			} else {
				float az = abs(p.z);
				if (stripes>.5 && p.y>-.2) {
					float w = stripes>1.5 ? .062 : .085;
					if (stripes>1.5) base = mix(lin(stripe_b.rgb),base,smoothstep(.112,.118,az));
					base = mix(lin(stripe_a.rgb),base,smoothstep(w,w+.006,az));
				}
				vec2 lu = (p.xy-vec2(-.02,.25))/logo_size;
				lu.x *= logo_flip;
				vec2 luv = vec2(lu.x+.5,.5-lu.y);
				if (p.z>.2 && all(greaterThan(luv,vec2(0.))) && all(lessThan(luv,vec2(1.)))) {
					vec4 s = texture(logo,luv);
					if (swap.a>.5) {
						float white = smoothstep(.55,.85,min(s.r,min(s.g,s.b)));
						float own = 1.-smoothstep(.25,.5,distance(s.rgb,shell.rgb));
						s.rgb = mix(mix(s.rgb,swap.rgb,own),shell.rgb,white);
					}
					base = mix(base,lin(s.rgb),s.a);
					met *= 1.-s.a;
				}
			}
		}
	}
	else if (h.y<2.5) { base = vec3(.075,.078,.085); gloss = .10; }
	else if (h.y<3.5) { base = lin(mask_col.rgb); gloss = .75; }
	else if (h.y<4.5) { base = vec3(.62); met = .8; }
	else { base = vec3(.80); gloss = .2; }
	float ao = occl(p,n);
	vec3 key = normalize(vec3(.35,.80,.62));
	float ndl = max(dot(n,key),0.);
	float sh = ndl>0. ? shade(p+n*.004,key) : 0.;
	vec3 r = reflect(rd,n);
	float fres = .045+.955*pow(1.-max(dot(n,-rd),0.),5.);
	vec3 light = vec3(1.55,1.50,1.42)*ndl*sh;
	light += vec3(.42,.46,.54)*(.5+.5*n.y)*ao;
	light += vec3(.30)*max(dot(n,normalize(vec3(-.7,.1,.6))),0.)*ao;
	vec3 col = base*light*(1.-met*.55);
	float rs = mix(.35,1.,ao);
	col += room(r)*gloss*rs*mix(vec3(fres)*.85+.035,base*.85,met);
	col += vec3(1.)*pow(max(dot(r,key),0.),220.)*sh*gloss*1.6;
	col = col/(1.+col*.22);                 // Roll the highlights off.
	COLOR = vec4(pow(clamp(col*1.08,0.,1.),vec3(1./2.2)),1.);
	}
}
