// ---- HTML runtime: WebGL2 + WebAudio + 2D text layer ----
var W = 1280, H = 720, cv = document.getElementById("c"), gl = cv.getContext("webgl2"),
    tc = document.createElement("canvas"), X = tc.getContext("2d"), msg = document.getElementById("m"),
    OFF = (+location.hash.slice(1) || 0) * BAR, AUD, KT = [], STT = [], ac, t0, ki = 0, si = 0;
cv.width = tc.width = W; cv.height = tc.height = H;

// ---------- text layer (mirrored by win/main.c using GDI) ----------
var WP = WORD.map(function (d) { return new Path2D(d); });
function font(px, mono) { X.font = mono ? "bold " + px + "px Consolas,monospace" : "900 " + px + "px 'Arial Black',Arial,sans-serif"; }
function drawText(t) {
  var b = t / BAR, i, l, s, n, x;
  X.setTransform(1, 0, 0, 1, 0, 0); X.globalAlpha = 1;
  X.fillStyle = "#000"; X.fillRect(0, 0, W, H);
  X.textBaseline = "middle"; X.textAlign = "left";
  if (b < 8) {                                   // terminal
    font(25, 1); X.fillStyle = "#f00";
    for (i = 0; i < TERM.length; i++) {
      l = TERM[i]; if (b < l[0]) break;
      s = l[1]; n = Math.min(s.length, (b - l[0]) * BAR * (s[0] == "$" ? 14 : 60) | 0);
      X.fillText(s.slice(0, n), 70, 80 + i * 36);
      x = 70 + X.measureText(s.slice(0, n)).width;
    }
    if (t * 3 & 1) X.fillRect(x + 2, 66 + (i - 1) * 36, 13, 26);
  } else if (b >= 32 && b < 40) {                // sine scroller
    font(76); X.fillStyle = "#f00";
    X.fillText(SCROLL, W - (t - 32 * BAR) * 420, 620);
  } else if (b >= 40 && b < 56) {                // hacker overlays
    font(84); X.fillStyle = "#0f0"; X.textAlign = "center";
    for (i = 0; i < OVER.length; i++) {
      l = b - OVER[i][0];
      if (l >= 0 && l < 2.6 && (l > .3 || t * 16 & 1)) {
        s = OVER[i][1]; X.fillText(s.slice(0, l * BAR * 18 | 0), 640, 360);
        x = X.measureText(s).width / 2 + 50;     // box fits the full text
        X.lineWidth = 4; X.strokeStyle = "#0f0"; X.strokeRect(640 - x, 360 - 75, x * 2, 150);
      }
    }
  } else if (b >= 56) {                          // finale
    X.fillStyle = "#0f0"; font(28, 1);
    X.fillText(GREETS, W - (b - 58) * BAR * 260, 672);
    font(38); X.textAlign = "center"; X.globalAlpha = Math.max(0, Math.min(1, b - 60));
    X.fillText(SITE, 640, 470);
    X.globalAlpha = 1; X.fillStyle = "#f00";
    X.setTransform(5.8, 0, 0, 5.8, 257.2, 181.1);
    WP.forEach(function (p) { X.fill(p); });
  }
}

// ---------- GL ----------
var HDR = "#version 300 es\nprecision highp float;\n";
function prog(fs) {
  var p = gl.createProgram();
  [[gl.VERTEX_SHADER, "void main(){gl_Position=vec4(vec2(gl_VertexID&1,gl_VertexID>>1)*4.-1.,0,1);}"], [gl.FRAGMENT_SHADER, fs]].forEach(function (a) {
    var s = gl.createShader(a[0]); gl.shaderSource(s, HDR + a[1]); gl.compileShader(s);
    if (!gl.getShaderParameter(s, gl.COMPILE_STATUS)) console.error(gl.getShaderInfoLog(s));
    gl.attachShader(p, s);
  });
  gl.linkProgram(p); return p;
}
function tex(u) {
  var t = gl.createTexture(); gl.activeTexture(gl.TEXTURE0 + u); gl.bindTexture(gl.TEXTURE_2D, t);
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, u ? gl.LINEAR : gl.LINEAR_MIPMAP_LINEAR);
  return t;
}
var P1 = prog(SCENE_FS), P2 = prog(POST_FS), FT = tex(0), TT = tex(1), FB = gl.createFramebuffer(),
    HF = gl.getExtension("EXT_color_buffer_float");
gl.activeTexture(gl.TEXTURE0);
gl.texImage2D(gl.TEXTURE_2D, 0, HF ? gl.RGBA16F : gl.RGBA, W, H, 0, gl.RGBA, HF ? gl.HALF_FLOAT : gl.UNSIGNED_BYTE, null);
gl.bindFramebuffer(gl.FRAMEBUFFER, FB);
gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, FT, 0);

function draw(p, t, k, s, smp, unit) {
  gl.useProgram(p);
  gl.uniform2f(gl.getUniformLocation(p, "R"), W, H);
  gl.uniform4f(gl.getUniformLocation(p, "U"), t, k, s, 0);
  gl.uniform1i(gl.getUniformLocation(p, smp), unit);
  gl.drawArrays(gl.TRIANGLES, 0, 3);
}
function frame() {
  var t = ac.currentTime - t0 + OFF, k = 0, s = 0;
  if (t > SONGLEN) { document.exitFullscreen && document.exitFullscreen(); return; }
  while (ki < KT.length && KT[ki] <= t) ki++;
  while (si < STT.length && STT[si] <= t) si++;
  if (ki) k = Math.exp((KT[ki - 1] - t) * 8);
  if (si) s = Math.exp((STT[si - 1] - t) * 10);
  drawText(t);
  gl.activeTexture(gl.TEXTURE1); gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, gl.RGBA, gl.UNSIGNED_BYTE, tc);
  gl.bindFramebuffer(gl.FRAMEBUFFER, FB); gl.viewport(0, 0, W, H);
  draw(P1, t, k, s, "X", 1);
  gl.activeTexture(gl.TEXTURE0); gl.generateMipmap(gl.TEXTURE_2D);
  gl.bindFramebuffer(gl.FRAMEBUFFER, null);
  draw(P2, t, k, s, "S", 0);
  requestAnimationFrame(frame);
}

// ---------- precalc + start ----------
setTimeout(function () {
  var E = songEvents();
  E.forEach(function (e) { if (e[1] == 0) KT.push(e[0] * ST); if (e[1] == 1) STT.push(e[0] * ST); });
  KT.sort(function (a, b) { return a - b; }); STT.sort(function (a, b) { return a - b; });
  AUD = synth(E);
  function kb(n) { return "<b>" + (n > 1e6 ? (n / 1e6).toFixed(1) + " MB" : (n / 1e3).toFixed(1) + " KB") + "</b>"; }
  msg.innerHTML = "<span>CLICK TO BOOT &middot; " + kb(HTMLSIZE) + "<br><a href=inleed.exe download>DOWNLOAD EXE &middot; " + kb(EXESIZE) +
    "</a><i><a id=wv>DOWNLOAD WAV &middot; " + kb(44 + AUD[0].length * 4) + "</a><small>pre-rendered &middot; the demo plays it live</small></i></span>";
  wv.onclick = function () {                     // 16-bit stereo WAV built from the synth output
    var n = AUD[0].length, d = new DataView(new ArrayBuffer(44 + n * 4)), a = document.createElement("a"), i;
    [1179011410, 36 + n * 4, 1163280727, 544501094, 16, 131073, SR, SR * 4, 1048580, 1635017060, n * 4]
      .forEach(function (v, k) { d.setUint32(k * 4, v, 1); });
    for (i = 0; i < n; i++) { d.setInt16(44 + i * 4, AUD[0][i] * 32767, 1); d.setInt16(46 + i * 4, AUD[1][i] * 32767, 1); }
    a.href = URL.createObjectURL(new Blob([d])); a.download = "inleed.wav"; a.click();
  };
  onclick = function (e) {
    if (ac || e.target.closest("a")) return;
    msg.remove(); document.body.style.cursor = "none";
    document.documentElement.requestFullscreen && document.documentElement.requestFullscreen().catch(function () {});
    ac = new AudioContext();
    var buf = ac.createBuffer(2, AUD[0].length, SR), src = ac.createBufferSource();
    buf.copyToChannel(AUD[0], 0); buf.copyToChannel(AUD[1], 1);
    src.buffer = buf; src.connect(ac.destination); src.start(0, OFF);
    t0 = ac.currentTime; frame();
  };
}, 50);
