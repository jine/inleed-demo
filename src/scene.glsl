// ---- INLEED demo: scene shader (shared by HTML + EXE; version header is prepended by the host) ----
uniform vec2 R;          // render resolution
uniform vec4 U;          // x: time (s), y: kick env, z: snare env, w: unused
uniform sampler2D X;     // text layer: r = terminal/scroller/wordmark, g = overlays/greets
out vec4 O;

#define PI 3.1415927
float T, BR, K, SN, MID, GLW;

float hs(float n) { return fract(sin(n * 12.9898) * 43758.545); }
float hv(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.545); }
mat2 rot(float a) { float c = cos(a), s = sin(a); return mat2(c, -s, s, c); }
float sbox(vec3 p, vec3 b) { vec3 q = abs(p) - b; return length(max(q, 0.)) + min(max(q.x, max(q.y, q.z)), 0.); }
float sbox2(vec2 p, vec2 b) { vec2 q = abs(p) - b; return length(max(q, 0.)) + min(max(q.x, q.y), 0.); }
vec4 tx(vec2 u) { return texture(X, vec2(u.x, 1. - u.y)); }
vec3 lin(vec3 c) { return c * c; }
vec3 rowc(float r) { return lin(r < .5 ? vec3(.282, .627, .851) : r < 1.5 ? vec3(.18, .576, .82) : vec3(.106, .525, .784)); }

vec3 cam(vec2 uv, vec3 ro, vec3 ta, float roll, float fov) {
  vec2 p = (uv - .5) * vec2(R.x / R.y, 1.) * 2.;
  vec3 f = normalize(ta - ro), r = normalize(cross(vec3(sin(roll), cos(roll), 0.), f)), u = cross(f, r);
  return normalize(p.x * r + p.y * u + fov * f);
}
#define NRM(F,p) normalize(vec2(1,-1).xyy*F(p+vec2(1,-1).xyy*.001)+vec2(1,-1).yyx*F(p+vec2(1,-1).yyx*.001)+vec2(1,-1).yxy*F(p+vec2(1,-1).yxy*.001)+vec2(1,-1).xxx*F(p+vec2(1,-1).xxx*.001))

// ---------------- the Inleed mark, 2D, in SVG units (y down). a = assemble progress ----------------
vec2 mark2(vec2 p, float a) {
  vec2 q = p - vec2(14.36, 10.15); q.y -= .0903 * q.x;
  float r = clamp(floor(q.y / 12.22 + .5), 0., 2.); q.y -= r * 12.22;
  float k = clamp(a * 2. - r * .3, 0., 1.); q.x += 90. * (1. - k) * (1. - k);
  vec2 m = vec2(sbox2(q, vec2(14.36, 5.085)), r);
  q = p - vec2(38.7, 8.29); q.y += .4014 * q.x;
  r = clamp(floor(q.y / 12.19 + .5), 0., 2.); q.y -= r * 12.19;
  k = clamp(a * 2. - r * .3 - .2, 0., 1.); q.x -= 90. * (1. - k) * (1. - k);
  float d = sbox2(q, vec2(7.99, 5.075)) * .93;
  return d < m.x ? vec2(d, r) : m;
}

// tron-ish floor grid + dark gradient, used behind the logo scenes
vec3 bgGrid(vec3 ro, vec3 rd, float fy) {
  vec3 c = lin(vec3(.03, .06, .12)) * (1.2 - abs(rd.y));
  if (rd.y < 0.) {
    float t = (fy - ro.y) / rd.y; vec2 g = ro.xz + rd.xz * t; g.y += T * 1.5;
    vec2 a = abs(fract(g) - .5);
    c += lin(vec3(.2, .55, 1.)) * smoothstep(.06, 0., .5 - max(a.x, a.y)) * exp(-t * .07) * (.5 + K * .8);
  }
  return c;
}

// ================= SCENE 0: CRT terminal boot =================
vec3 sTerm(vec2 uv, float b) {
  float sy = smoothstep(0., .3, b) * (1. - smoothstep(7.45, 7.7, b)), sx = 1. - smoothstep(7.7, 7.9, b) * .998;
  vec2 c = uv - .5; c *= 1. + dot(c, c) * .3;
  vec2 u = c / vec2(sx, max(sy, .003)) + .5;
  if (u.x < 0. || u.x > 1. || u.y < 0. || u.y > 1.) return vec3(0);
  float g = tx(u).r, gl = 0.;
  for (int i = -3; i <= 3; i++) gl += tx(u + vec2(float(i) * .0025, 0)).r + tx(u + vec2(0, float(i) * .004)).r;
  vec3 ph = vec3(.25, .75, 1.);
  vec3 col = vec3(.008, .015, .03) + ph * (g * 1.5 + gl * .06);
  col *= .7 + .3 * sin(u.y * 720. * PI);
  col += ph * .03 * smoothstep(.85, 1., fract(u.y * .6 + b * .5));
  col *= .92 + .08 * hs(floor(T * 30.));
  col *= smoothstep(0., .03, u.x) * smoothstep(1., .97, u.x) * smoothstep(0., .03, u.y) * smoothstep(1., .97, u.y);
  return col * (1. + 3. * (1. - sy) + 20. * (1. - sx));
}

// ================= SCENE 1: logo bars -> bouncing -> server blades =================
float LB, SM, SH, DP, SP, HH, NR, G_r, G_hw; vec3 G_l;
void lcol(vec3 s, vec2 c, float hw, float sl, float side, inout float md) {
  vec2 q = s.xy - c; q.y -= sl * q.x * SH;
  float r = clamp(floor(q.y / SP + .5), -NR, 2. + NR); q.y -= r * SP;
  float k = clamp(LB * 1.2 - r * .25 - side * .3, 0., 1.);
  q.x += (1. - 2. * side) * 90. * (1. - k) * (1. - k);
  vec3 l = vec3(q, s.z);
  float d = (sbox(l, vec3(hw, HH, DP) - .4) - .4) / sqrt(1. + sl * sl * SH * SH);
  if (d < md) { md = d; G_r = r; G_l = l; G_hw = hw; }
}
float mapL(vec3 p) {
  vec3 s = vec3(p.x * 10. + 23.4, -p.y * 10. + 20.5, p.z * 10.);
  s.y += 5. * abs(sin(PI * LB * 2.)) * smoothstep(1., 1.5, LB) * (1. - smoothstep(3., 3.5, LB));
  float d = 1e9;
  lcol(s, vec2(14.36, 10.15), 14.36, .0903, 0., d);
  lcol(s, vec2(mix(38.7, 45.06, SM), mix(8.29, 10.15, SM)), mix(7.99, 14.36, SM), -.4014, 1., d);
  return d * .1;
}
vec3 env(vec3 r) { return lin(vec3(.2, .4, .7)) * (.3 + .7 * smoothstep(-.2, 1., r.y)) + smoothstep(.96, .99, sin(r.y * 9. + r.x * 2.)) * .7; }

vec3 sLogo(vec2 uv, float lb) {
  LB = lb; SM = smoothstep(3., 5., lb); SH = 1. - SM; DP = mix(1.2, 18., smoothstep(4., 6., lb));
  float S2 = smoothstep(5., 6., lb); SP = mix(12.2, 11., S2); HH = mix(5.08, 4.6, S2); NR = floor(clamp((lb - 5.5) * 4., 0., 9.));
  float o = smoothstep(2.5, 6., lb) * .75 - smoothstep(6., 7.5, lb) * .55, dn = smoothstep(5.5, 8., lb);
  vec3 ta = vec3(mix(0., .63, SM), -dn * .4, -dn * 1.9);
  float dist = mix(9., 6.5, smoothstep(0., 5., lb)) - dn * dn * 4.2;
  vec3 ro = ta + vec3(-sin(o) * dist, .4 + sin(lb * .8) * .4 * (1. - dn), -cos(o) * dist);
  vec3 rd = cam(uv, ro, ta, sin(lb * .6) * .06, 1.8);
  vec3 col = bgGrid(ro, rd, -3.);
  float t = 0., d;
  for (int i = 0; i < 110; i++) { d = mapL(ro + rd * t); if (d < .0005 * t || t > 30.) break; t += d; }
  if (t < 30.) {
    vec3 p = ro + rd * t, n = NRM(mapL, p); mapL(p);
    float rr = mod(G_r, 3.);
    vec3 ld = normalize(vec3(-.5, .8, -.6)), alb = mix(rowc(rr), vec3(.015, .018, .022), S2 * .9);
    float dif = max(dot(n, ld), 0.), fre = pow(1. - max(dot(-rd, n), 0.), 4.);
    float sp = pow(max(dot(reflect(rd, n), ld), 0.), 40.);
    col = alb * (.12 + dif * 1.3) + (sp * .6 + env(reflect(rd, n)) * (fre * .8 + .05)) * (1. - S2 * .75) + rowc(rr) * K * .25 * (1. - S2);
    if (n.z < -.5 && S2 > 0.) {           // server front panel
      vec2 f = G_l.xy; float bw = G_hw / 3., bay = floor((f.x + G_hw) / bw), fx = fract((f.x + G_hw) / bw);
      vec3 em = rowc(rr) * smoothstep(.5, .15, abs(f.y + HH - 1.1)) * (1.2 + 3. * K);
      float on = step(.4, hv(vec2(bay, G_r) + floor(T * (3. + hv(vec2(G_r, bay)) * 6.))));
      float ld2 = length(vec2((fx - .12) * bw, f.y - HH + 1.2));
      em += mix(vec3(.2, 1., .4), vec3(.3, .7, 1.), hv(vec2(bay, G_r * 3.))) * on * (smoothstep(.6, .3, ld2) * 3. + .3 / (ld2 * ld2 + .3));
      em += vec3(.03, .05, .08) * step(.5, fract(f.x * 1.5)) * step(abs(f.y - .5), 1.6);
      col = col * (1. - smoothstep(.3, 0., min(fx, 1. - fx) * bw) * .7 * S2) + em * S2;
    }
    col = mix(col, bgGrid(ro, rd, -3.), 1. - exp(-t * t * .002));
  }
  return col * smoothstep(0., .3, lb);
}

// ================= SCENE 2: datacenter flythrough =================
float mapDC(vec3 p) {
  vec3 q = p; q.x = abs(q.x);
  float d = p.y, c; MID = 0.;
  c = 3. - p.y; if (c < d) { d = c; MID = 1.; }
  c = sbox(vec3(q.x - 1.6, p.y - 1.1, mod(p.z, .62) - .31), vec3(.6, 1.1, .3)); if (c < d) { d = c; MID = 2.; }
  c = sbox2(vec2(q.x - .7, p.y - 2.6), vec2(.16, .03)); if (c < d) { d = c; MID = 3.; }
  return d;
}
vec3 rackFace(vec3 p) {
  float zc = mod(p.z, .62) - .31, cab = floor(p.z / .62) + step(0., p.x) * 517.;
  float u = floor(p.y / .089), fy = fract(p.y / .089), ty = hv(vec2(u, cab));
  vec3 c = vec3(.012, .014, .02);
  if (ty < .12 || abs(zc) > .29 || p.y > 2.15) return c * .5;
  c *= .3 + .7 * smoothstep(0., .1, fy) * smoothstep(1., .9, fy);
  c += .012 * step(.5, fract(zc * 70.)) * step(.3, fy) * step(fy, .7) * step(-.1, zc);
  vec3 em = vec3(0);
  for (int i = 0; i < 3; i++) {
    float fi = float(i), d = length(vec2(zc + .25 - fi * .024, (fy - .5) * .089));
    float on = step(.35, hv(vec2(u + fi * 31., cab) + floor(T * (2. + fi * 5.) * (.5 + hv(vec2(cab, u))))));
    vec3 lc = fi < 1. ? vec3(.15, 1., .35) : (fi > 1. && hv(vec2(u, cab + 9.)) < .15) ? vec3(1., .35, .05) : vec3(.25, .6, 1.);
    em += lc * on * (smoothstep(.006, .003, d) * 5. + .00002 / (d * d + .00002) * .6);
  }
  if (ty > .78) em += rowc(mod(u, 3.)) * smoothstep(.14, .06, abs(fy - .5)) * step(.0, zc) * (.8 + 3. * K);
  return c + em;
}
vec3 dcSurf(vec3 p, vec3 n) {
  float m = MID;
  vec3 c, a = vec3(.02);
  if (m < .5) {
    vec2 g = fract(p.xz / .6);
    float perf = abs(p.x) < .95 ? .6 + .4 * step(.3, length(fract(p.xz / .04) - .5)) : 1.;
    a = vec3(.03, .035, .045) * step(.02, g.x) * step(.02, g.y) * perf;
    c = vec3(0);
  } else if (m < 1.5) {
    c = lin(vec3(.6, .85, 1.)) * 4. * smoothstep(.08, .06, abs(p.x)) * step(.25, fract(p.z / 2.));
    a = vec3(.01);
  } else if (m < 2.5) {
    c = (abs(n.x) > .5 && abs(p.x) < 1.05) ? rackFace(p) : vec3(.006);
    a = vec3(.04);
  } else { c = vec3(0); a = vec3(.06); }
  vec3 L = vec3(0, 2.9, p.z) - p; float dl = length(L);
  return c + a * (max(dot(n, L / dl), 0.) * 6. / (1. + dl * dl) + .05);
}
float dcMarch(vec3 ro, vec3 rd, int N) {
  float t = .01; GLW = 0.;
  for (int i = 0; i < 160; i++) {
    if (i >= N) break;
    vec3 p = ro + rd * t; float d = mapDC(p);
    float dl = length(vec2(abs(p.x) - .7, p.y - 2.5));
    GLW += pow(fract(p.z * .07 - T * 1.1 + step(0., p.x) * .5), 14.) * .0006 / (dl * dl + .0004) * min(d, .3);
    if (d < .0004 * t || t > 45.) break;
    t += d;
  }
  return t;
}
vec3 sDC(vec2 uv, float lt) {
  float ct = floor(lt / 4.), f = lt - ct * 4.;
  vec3 ro, ta; float roll = 0., fov = 1.6;
  if (ct < 1.) { ro = vec3(sin(T * .4) * .2, 1.1, T * 1.6); ta = ro + vec3(sin(T * .3) * .3, -.05, 1); }
  else if (ct < 2.) { ro = vec3(.3, 2.25, T * 1.4); ta = ro + vec3(-.2, -.45, 1); roll = .15; }
  else if (ct < 3.) { ro = vec3(.55, 1.1 + sin(T) * .2, T * 1.2); ta = ro + vec3(.75, -.08, .8); }
  else { ro = vec3(0, .5 + f * .2, T * 1.6 + f * f * 4.); ta = ro + vec3(0, .1, 1); fov = 1.6 - f * .25; roll = f * .2; }
  vec3 rd = cam(uv, ro, ta, roll, fov);
  float t = dcMarch(ro, rd, 160), m = MID, gl = GLW;
  vec3 p = ro + rd * t, n = NRM(mapDC, p); mapDC(p);
  vec3 col = dcSurf(p, n);
  if (m < .5) {                          // glossy floor reflection
    vec3 r = reflect(rd, n);
    float t2 = dcMarch(p + n * .002, r, 70); vec3 p2 = p + r * t2, n2 = NRM(mapDC, p2); mapDC(p2);
    col += (dcSurf(p2, n2) * exp(-t2 * .08) + GLW * lin(vec3(.3, .7, 1.))) * .35;
  }
  vec3 fc = lin(vec3(.04, .08, .14));
  col = mix(col, fc, 1. - exp(-t * .045)) + gl * lin(vec3(.35, .75, 1.)) * (1. + K);
  return col;
}

// ================= SCENE 3: oldschool plasma + copper + scroller + bouncing mark =================
vec3 sOld(vec2 uv, float lt) {
  vec2 p = (uv - .5) * vec2(R.x / R.y, 1.);
  float v = sin(p.x * 7. + T) + sin(p.y * 6. - T * 1.2) + sin((p.x + p.y) * 5. + T * .8) + sin(length(p * 9. + vec2(sin(T * .5), cos(T * .3)) * 3.) - T * 1.5);
  vec3 col = lin(vec3(.06, .14, .32)) * (1.1 + .9 * sin(v * 1.3 + vec3(0, .5, 1.1)));
  if (p.y < -.12) {                      // checkerboard floor
    float z = .3 / (-.12 - p.y);
    vec2 f = rot(sin(T * .3) * .4) * vec2(p.x * z, z) + vec2(0, T * 3.);
    float ch = mod(floor(f.x) + floor(f.y), 2.);
    col = mix(col, mix(lin(vec3(.04, .15, .4)), lin(vec3(.5, .75, 1.)), ch) * (1. + K * .5), smoothstep(.0, .06, -.12 - p.y) * exp(-z * .08));
  }
  for (int i = 0; i < 7; i++) {          // copper bars
    float fi = float(i), y = .1 + .16 * sin(T * 1.7 + fi * .38), bar = 1. - abs(p.y - y) / .017;
    if (bar > 0.) col = lin(.5 + .5 * cos(fi * .5 + vec3(3.6, 4.4, 5.4))) * (bar * 1.5 + pow(bar, 12.) * 2.);
  }
  float ph = fract(BR * 2.), x0 = sin(T * .9) * .5, y0 = -.03 + .26 * (1. - pow(2. * ph - 1., 2.));
  vec2 sq = vec2(1. + .25 * smoothstep(.1, 0., ph) + .25 * smoothstep(.9, 1., ph), 1.);
  vec2 sv = (p - vec2(x0, y0)) * sq * vec2(1, -1) * 130. + vec2(23.4, 20.5);
  col *= 1. - smoothstep(4., -2., mark2(sv - vec2(4, -6), 9.).x) * .6;
  vec2 m = mark2(sv, 9.);
  vec3 mc = rowc(m.y) * (1.4 + .8 * sin(sv.y * .35 - T * 5.)) + smoothstep(1.2, 0., abs(m.x + .7)) * .5;
  col = mix(col, mc, smoothstep(.5, -.5, m.x));
  vec2 su = vec2(uv.x, uv.y + .055 * sin(uv.x * 7. + T * 3.));
  float s = tx(su).r, sh = tx(su + vec2(-.004, .007)).r;
  vec3 sc = mix(lin(vec3(1., .3, .7)), lin(vec3(1., .95, .4)), clamp((su.y - .11) * 16., 0., 1.));
  col = mix(mix(col, vec3(0), sh * .8), sc * 1.6, s);
  return col;
}

// ================= SCENE 4: "Hackers" cyberspace city =================
vec2 CID; float CW, CH2;
float mapCity(vec3 p) {
  vec2 id = floor(p.xz / 4.), q = mod(p.xz, 4.) - 2.;
  float h = .75 + 8. * pow(hv(id), 3.), w = .8 + .7 * hv(id + 3.1);
  float d = sbox(vec3(q.x, p.y - h, q.y), vec3(w, h, w)); MID = 1.;
  d = min(d, 2.5 - max(abs(q.x), abs(q.y)));
  if (p.y < d) { d = p.y; MID = 0.; }
  CID = id; CW = w; CH2 = h;
  return d;
}
vec3 neon(float h) { return h < .25 ? vec3(0, 1, .9) : h < .5 ? vec3(1, .1, .8) : h < .75 ? vec3(.2, .5, 1) : vec3(1, .6, .1); }
vec3 sCity(vec2 uv, float lt) {
  float up = smoothstep(7., 10., lt) * (1. - smoothstep(12., 14.5, lt));
  vec3 ro = vec3(sin(lt * .7) * .3, 1.3 + .5 * sin(lt * .5) + up * 26., T * 7.);
  vec3 ta = ro + vec3(sin(lt * .4) * .3, -.08 - up * 1.1, 1);
  vec3 rd = cam(uv, ro, ta, sin(lt * .7) * .2 * (1. - up), 1.5);
  float t = .1, d;
  for (int i = 0; i < 140; i++) { d = mapCity(ro + rd * t); if (d < .001 * t || t > 90.) break; t += d; }
  vec3 sky = mix(lin(vec3(.25, .05, .3)), vec3(0), smoothstep(-.05, .4, rd.y));
  vec3 col = sky;
  if (t < 90.) {
    vec3 p = ro + rd * t, n = NRM(mapCity, p); mapCity(p);
    if (MID < .5) {
      vec2 g = abs(fract(p.xz) - .5);
      col = lin(vec3(.1, .6, 1.)) * smoothstep(.04, 0., .5 - max(g.x, g.y)) * .5;
      float st = smoothstep(.06, 0., abs(mod(p.x + 2., 4.) - 2.) - .02);
      col += lin(vec3(1, .2, .8)) * st * pow(fract(p.z * .04 - T * .4 + hv(floor(p.xz / 4.))), 8.) * 3.;
    } else {
      vec3 nc = neon(hv(CID + 5.3));
      vec2 fu = abs(n.x) > .5 ? vec2(p.z, p.y) : abs(n.z) > .5 ? vec2(p.x, p.y) : p.xz;
      vec2 ci = floor(fu / vec2(.16, .22)), b = floor(fract(fu / vec2(.16, .22)) * vec2(6, 8));
      float on = step(b.x, 4.5) * step(b.y, 6.5) * step(.5, hv(ci * vec2(1, .37) + b * vec2(7.1, 3.3) + floor(T * 3. + hv(ci) * 9.)));
      float rn = pow(fract(hv(vec2(ci.x, CID.x + CID.y)) + ci.y * .04 + T * (.3 + .5 * hv(vec2(ci.x, 7.)))), 5.);
      vec3 a = abs(abs(vec3(mod(p.x, 4.) - 2., p.y - CH2, mod(p.z, 4.) - 2.)) - vec3(CW, CH2, CW));
      float e = smoothstep(.06, 0., a.x + a.y) + smoothstep(.06, 0., a.y + a.z) + smoothstep(.06, 0., a.x + a.z);
      col = vec3(.005, .005, .01) + nc * (on * rn * 2.5 + on * .06 + e * 1.5 + smoothstep(.97, 1., fract(p.y * .25 - T * .5)) * .6);
    }
    col = mix(col, sky, 1. - exp(-t * .025));
  }
  vec2 gu = uv + vec2((hv(vec2(floor(uv.y * 30.), floor(T * 20.))) - .5) * .04 * SN, 0);
  float ov = tx(gu).g;
  col = col * (1. - ov * .7) + lin(vec3(.3, 1., .7)) * ov * 1.8 * (.85 + .15 * sin(uv.y * 400.));
  return col;
}

// ================= SCENE 5: finale with the full wordmark =================
float logoMask(vec2 uv, float lt) {
  vec2 sv = (vec2(uv.x, 1. - uv.y) * vec2(1280, 720) - vec2(257.2, 181.1)) / 5.8;
  float rev = smoothstep(sv.x - 6., sv.x, lt * 70. - 20.);
  return max(smoothstep(.2, -.2, mark2(sv, lt * .9).x), tx(uv).r * rev);
}
vec3 sFin(vec2 uv, float lt) {
  vec2 px = vec2(uv.x, 1. - uv.y) * vec2(1280, 720), sv = (px - vec2(257.2, 181.1)) / 5.8;
  vec3 ro = vec3(0, 0, T * .5), rd = cam(uv, ro, ro + vec3(0, .12, 1), 0., 1.6);
  vec3 col = bgGrid(ro, rd, -2.) * .7;
  vec2 c0 = vec2(.5, 1. - 300. / 720.), dr = uv - c0;
  float ry = 0.;
  for (int i = 0; i < 28; i++) ry += logoMask(c0 + dr * (1. - float(i) / 28. * .6), lt) * (1. - float(i) / 28.);
  col += lin(vec3(.3, .6, 1.)) * ry / 28. * (.6 + K * .8);
  vec2 m = mark2(sv, lt * .9);
  float rev = smoothstep(sv.x - 6., sv.x, lt * 70. - 20.), w = tx(uv).r * rev;
  float sw = smoothstep(4., 0., abs(sv.x - sv.y * .4 - mod(T * 60., 300.) + 50.));
  col = mix(col, rowc(m.y) * (1.1 + sw), smoothstep(.2, -.2, m.x));
  col = mix(col, vec3(1.1 + sw), w);
  col += lin(vec3(.5, .7, 1.)) * 4. * smoothstep(3., 0., abs(sv.x - (lt * 70. - 20.))) * step(sv.y, 32.) * step(10., sv.y) * step(lt, 2.4);
  col += lin(vec3(.6, .8, 1.)) * tx(uv).g * 1.3;
  return col * (1. - smoothstep(9., 10.5, lt));
}

void main() {
  vec2 uv = gl_FragCoord.xy / R;
  T = U.x; BR = T / 1.875; K = U.y; SN = U.z;
  vec3 c;
  if (BR < 8.) c = sTerm(uv, BR);
  else if (BR < 16.) c = sLogo(uv, BR - 8.);
  else if (BR < 32.) c = sDC(uv, BR - 16.);
  else if (BR < 40.) c = sOld(uv, BR - 32.);
  else if (BR < 56.) c = sCity(uv, BR - 40.);
  else c = sFin(uv, BR - 56.);
  O = vec4(c, 1);
}
