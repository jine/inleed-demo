// ---- SID-flavoured software synth. Written C-style so win/main.c can mirror it 1:1. ----
// Renders the full song into two Float32Arrays (stereo).
function synth(E) {
  var N = SR * SONGLEN | 0, L = new Float32Array(N), R = new Float32Array(N),
      ARP = new Float32Array(N), LEAD = new Float32Array(N), PI = Math.PI,
      seed = 1, e, i, j, n, t, x, f, ph, env, dur, i0, a, lo, bd, hi, sc, vel, nt;
  function rnd() { seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0; return seed / 2147483648 - 1; }
  function mtof(m) { return 440 * Math.pow(2, (m - 69) / 12); }
  function put(buf, k, v) { if (k < N) buf[k] += v; }
  for (e = 0; e < E.length; e++) {
    i0 = E[e][0] * ST * SR | 0; nt = E[e][2]; dur = E[e][3] * ST; vel = E[e][4];
    ph = 0; lo = bd = 0; x = 0;
    switch (E[e][1]) {
      case 0: // kick: sine with pitch drop + click
        for (j = 0; j < SR * .4; j++) {
          t = j / SR; ph += (45 + 120 * Math.exp(-t * 28)) / SR;
          a = Math.sin(2 * PI * ph) * Math.exp(-t * 7) * 1.4;
          a = Math.tanh(a * 1.6) * .7 * vel;
          put(L, i0 + j, a); put(R, i0 + j, a);
        } break;
      case 1: // snare: noise + body
        for (j = 0; j < SR * .25; j++) {
          t = j / SR; ph += 185 / SR;
          a = (rnd() * Math.exp(-t * 16) * .45 + Math.sin(2 * PI * ph) * Math.exp(-t * 30) * .4) * vel;
          put(L, i0 + j, a); put(R, i0 + j, a);
        } break;
      case 2: case 3: // hats: highpassed noise
        sc = E[e][1] == 2 ? 70 : 18;
        for (j = 0; j < SR * .2; j++) {
          t = j / SR; f = rnd(); a = (f - x) * Math.exp(-t * sc) * .12 * vel; x = f;
          put(L, i0 + j, a); put(R, i0 + j, a * .7);
        } break;
      case 4: // bass: pulse through resonant lowpass with pluck envelope
        f = mtof(nt);
        for (j = 0; j < (dur + .05) * SR; j++) {
          t = j / SR; ph += f / SR; ph -= Math.floor(ph);
          a = ph < .5 ? 1 : -1;
          sc = 2 * Math.sin(PI * Math.min(.22, (180 + 2600 * Math.exp(-t * 14)) / SR));
          lo += sc * bd; hi = a - lo - .35 * bd; bd += sc * hi;
          env = Math.min(1, t * 400) * (t < dur ? 1 : Math.max(0, 1 - (t - dur) * 20));
          a = lo * env * .32 * vel;
          put(L, i0 + j, a); put(R, i0 + j, a);
        } break;
      case 5: // arp: fast SID chord arpeggio, pulse wave with slow PWM
        for (j = 0; j < (dur + .04) * SR; j++) {
          t = j / SR; n = (i0 + j) / SR;
          f = mtof(CH[nt][Math.floor(n / (ST / 4)) % 3]);
          ph += f / SR; ph -= Math.floor(ph);
          a = ph < .3 + .15 * Math.sin(n * 1.7) ? 1 : -1;
          env = Math.min(1, t * 500) * Math.exp(-t * (dur > 1 ? 1.2 : 9)) * (t < dur ? 1 : Math.max(0, 1 - (t - dur) * 25));
          put(ARP, i0 + j, a * env * .16 * vel);
        } break;
      case 6: // lead: PWM pulse, octave blip attack, delayed vibrato
        for (j = 0; j < (dur + .1) * SR; j++) {
          t = j / SR; n = (i0 + j) / SR;
          f = mtof(nt + (t < .03 ? 12 : 0) + .3 * Math.sin(2 * PI * 5.5 * t) * Math.min(1, Math.max(0, (t - .15) * 4)));
          ph += f / SR; ph -= Math.floor(ph);
          a = ph < .3 + .18 * Math.sin(n * 2.3) ? 1 : -1;
          env = Math.min(1, t * 300) * (.7 + .3 * Math.exp(-t * 8)) * (t < dur ? 1 : Math.max(0, 1 - (t - dur) * 12));
          put(LEAD, i0 + j, a * env * .14 * vel);
        } break;
    }
  }
  // arp bus: swept state-variable lowpass (intro opens up, break wobbles)
  lo = bd = 0;
  for (i = 0; i < N; i++) {
    n = i / SR / BAR;
    f = n < 8 ? 250 * Math.pow(20, n / 8) : (n >= 32 && n < 40) ? 700 + 2300 * (.5 + .5 * Math.cos((n - 32) * PI / 2)) : 5000;
    sc = 2 * Math.sin(PI * f / SR);
    lo += sc * bd; hi = ARP[i] - lo - .6 * bd; bd += sc * hi;
    L[i] += lo * .8; R[i] += lo;
  }
  // lead: ping-pong echo (dotted 8th)
  // (ARP buffer is re-used as the left echo line)
  j = 3 * ST * SR | 0;
  var EL = ARP.fill(0), ER = new Float32Array(N);
  for (i = 0; i < N; i++) {
    EL[i] = i >= j ? LEAD[i - j] + ER[i - j] * .4 : 0;
    ER[i] = i >= j ? EL[i - j] * .4 : 0;
    L[i] = Math.tanh((L[i] + LEAD[i] + EL[i] * .3 + ER[i] * .1) * .9);
    R[i] = Math.tanh((R[i] + LEAD[i] + ER[i] * .3 + EL[i] * .1) * .9);
  }
  return [L, R];
}
