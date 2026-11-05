// ---- Shared song definition (source of truth for both HTML and EXE builds) ----
// 128 BPM, 16 steps per bar. Bars 0..64, then a short tail.
var SR = 44100, BPM = 128, ST = 60 / BPM / 4, BAR = ST * 16, SONGLEN = 124;

// chord tones (3 voices) + bass root. order: a f c g d e
var CH = [[57,60,64,33],[57,60,65,29],[55,60,64,36],[55,59,62,31],[57,62,65,38],[56,59,64,28]];
var PROG = "afcgafcgafcgafcgafcgafcgafcgafcg" + "dafedafe" + "afcgafcg" + "dafedafe" + "afcgafcg" + "a";

// melodies: note+octave . length in 16th steps
var LEAD_A = "e5.4 a5.2 b5.2 c6.4 b5.2 a5.2 a5.6 g5.2 f5.4 e5.2 f5.2 g5.4 e5.2 c5.2 e5.4 g5.2 c6.2 b5.6 a5.2 g5.4 d5.4 " +
             "e5.4 a5.2 b5.2 c6.4 d6.2 e6.2 f6.4 e6.2 d6.2 c6.4 a5.4 g5.4 c6.2 e6.2 d6.4 c6.2 b5.2 b5.4 g5.2 a5.2 b5.8";
var LEAD_B = "d5.4 f5.4 a5.4 d6.4 c6.6 b5.2 a5.4 e5.4 f5.4 a5.4 c6.4 f6.4 e6.8 d6.4 b5.4 " +
             "a5.2 d6.2 f6.4 e6.2 d6.2 a5.4 c6.4 e6.4 a6.8 g6.2 f6.2 e6.2 c6.2 a5.4 c6.4 b5.4 g#5.4 e5.8";

// instruments: 0 kick 1 snare 2 hat 3 open hat 4 bass 5 arp(note=chord idx) 6 lead
// event: [step, instrument, note, lengthSteps, velocity]
function songEvents() {
  var E = [], b, k, s0, ci, root, pat, v;
  function mel(str, s) {
    str.split(" ").forEach(function (tk) {
      var p = tk.split("."), n = p[0], l = +p[1];
      E.push([s, 6, 12 * (+n[n.length - 1] + 1) + "c d ef g a b".indexOf(n[0]) + (n[1] == "#"), l, 1]);
      s += l;
    });
  }
  for (b = 0; b < 65; b++) {
    s0 = b * 16; ci = "afcgde".indexOf(PROG[b]); root = CH[ci][3];
    // arp
    if (b == 64) E.push([s0, 5, ci, 24, .9]);
    else for (k = 0; k < 16; k++) E.push([s0 + k, 5, ci, 1, (k & 1 ? .55 : 1) * Math.min(1, (b * 16 + k + 4) / 40)]);
    // bass
    pat = b < 4 ? "" : b < 8 ? "o-------o-------" : (b < 16 || (b >= 32 && b < 40)) ? "o.O.o.O.o.O.o.O." : "o.oOo.oOo.oOo.oO";
    if (b == 64) E.push([s0, 4, root, 16, 1]);
    else for (k = 0; k < 16; k++) if (pat[k] == "o" || pat[k] == "O") {
      for (v = 1; pat[k + v] == "-"; v++);
      E.push([s0 + k, 4, root + (pat[k] == "O" ? 12 : 0), v, b < 8 ? .6 : 1]);
    }
    // drums
    if ((b >= 8 && b < 32) || (b >= 36 && b < 64)) for (k = 0; k < 16; k += 4) E.push([s0 + k, 0, 0, 4, 1]);
    if (b == 64) E.push([s0, 0, 0, 4, 1]);
    if (b == 15 || b == 31 || b == 39 || b == 55)
      for (k = 4; k < 16; k++) { if (k == 4 || k >= 8) E.push([s0 + k, 1, 0, 1, .35 + .65 * k / 16]); }
    else if ((b >= 16 && b < 32) || (b >= 40 && b < 64)) { E.push([s0 + 4, 1, 0, 1, 1]); E.push([s0 + 12, 1, 0, 1, 1]); }
    if (b >= 8 && b < 64) for (k = 0; k < 16; k++) {
      if (k % 4 == 2) E.push([s0 + k, 3, 0, 1, .8]);
      else if (b >= 40 || (b >= 16 && b < 32 && k & 1)) E.push([s0 + k, 2, 0, 1, k & 1 ? .5 : .8]);
    }
  }
  mel(LEAD_A, 16 * 16); mel(LEAD_A, 24 * 16); mel(LEAD_B, 32 * 16); mel(LEAD_A, 40 * 16);
  mel(LEAD_B, 48 * 16); mel(LEAD_A, 56 * 16); mel("a5.24", 64 * 16);
  return E;
}
