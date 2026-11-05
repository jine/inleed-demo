// ---- post: mip bloom, chromatic aberration, transition glitch + flash, grain, gamma ----
uniform vec2 R;
uniform vec4 U;
uniform sampler2D S;
out vec4 O;
float hv(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.545); }
void main() {
  vec2 uv = gl_FragCoord.xy / R;
  float t = U.x, b = t / 1.875, g = 0., fl = 0.;
  float cuts[6] = float[6](8., 16., 32., 40., 56., 64.);
  for (int i = 0; i < 6; i++) {
    float d = b - cuts[i];
    g += exp(-abs(d) * 9.);
    fl += d > 0. ? exp(-d * 5.) : 0.;
  }
  g += U.z * .12 * step(16., b);
  float bk = hv(vec2(floor(uv.y * 24.), floor(t * 24.)));
  if (bk < g * .6) uv.x += (hv(vec2(bk, t)) - .5) * .12 * g;
  vec2 ca = (uv - .5) * (.004 + g * .02);
  vec3 c = vec3(texture(S, uv + ca).r, texture(S, uv).g, texture(S, uv - ca).b), bl = vec3(0);
  for (int i = 2; i < 7; i++) bl += textureLod(S, uv, float(i)).rgb;
  c += max(bl - .5, 0.) * .12;
  c += fl * .6 * step(8., b) * (1. - step(64., b));
  vec2 v = uv - .5;
  c *= 1. - dot(v, v) * .7;
  c += (hv(uv * R + fract(t) * 91.) - .5) * .025;
  c *= smoothstep(66., 65.5, b);
  O = vec4(sqrt(max(c, 0.)), 1);
}
