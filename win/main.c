// ---- INLEED demo: Windows EXE host (OpenGL 3.3 + waveOut + GDI text layer) ----
// Shaders, song events and texts come from data.h, generated from src/ by build.mjs.
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <mmsystem.h>
#include <GL/gl.h>
#include <math.h>
#include "data.h"   // small texts + layout of RAW
#include "blob.h"   // events, wordmark, shaders as plain bytes (no runtime unpacking)

#define SR 44100
#define BPM 128
#define ST (60.0 / BPM / 4)
#define BAR (ST * 16)
#define SONGLEN 124
#define NS (SR * SONGLEN)
#define W 1280
#define H 720

// ---------------- GL entry points ----------------
typedef char GLchar;
#define GL_FRAGMENT_SHADER 0x8B30
#define GL_VERTEX_SHADER 0x8B31
#define GL_FRAMEBUFFER 0x8D40
#define GL_READ_FRAMEBUFFER 0x8CA8
#define GL_DRAW_FRAMEBUFFER 0x8CA9
#define GL_COLOR_ATTACHMENT0 0x8CE0
#define GL_RGBA16F 0x881A
#define GL_HALF_FLOAT 0x140B
#define GL_TEXTURE0 0x84C0
#define GL_CLAMP_TO_EDGE 0x812F
#define GL_LINEAR_MIPMAP_LINEAR 0x2703
#define GL_BGRA 0x80E1
#define WGL_CONTEXT_MAJOR_VERSION_ARB 0x2091
#define WGL_CONTEXT_MINOR_VERSION_ARB 0x2092
#define WGL_CONTEXT_PROFILE_MASK_ARB 0x9126

static const char *glNames[] = {
  "glCreateShader", "glShaderSource", "glCompileShader", "glCreateProgram", "glAttachShader", "glLinkProgram",
  "glUseProgram", "glGetUniformLocation", "glUniform2f", "glUniform4f", "glUniform1i", "glGenFramebuffers",
  "glBindFramebuffer", "glFramebufferTexture2D", "glGenerateMipmap", "glActiveTexture", "glGenVertexArrays",
  "glBindVertexArray", "glBlitFramebuffer", "glGetShaderInfoLog"
};
static PROC glf[20];
#define glCreateShader ((GLuint(APIENTRY*)(GLenum))glf[0])
#define glShaderSource ((void(APIENTRY*)(GLuint,GLsizei,const GLchar**,const GLint*))glf[1])
#define glCompileShader ((void(APIENTRY*)(GLuint))glf[2])
#define glCreateProgram ((GLuint(APIENTRY*)(void))glf[3])
#define glAttachShader ((void(APIENTRY*)(GLuint,GLuint))glf[4])
#define glLinkProgram ((void(APIENTRY*)(GLuint))glf[5])
#define glUseProgram ((void(APIENTRY*)(GLuint))glf[6])
#define glGetUniformLocation ((GLint(APIENTRY*)(GLuint,const GLchar*))glf[7])
#define glUniform2f ((void(APIENTRY*)(GLint,GLfloat,GLfloat))glf[8])
#define glUniform4f ((void(APIENTRY*)(GLint,GLfloat,GLfloat,GLfloat,GLfloat))glf[9])
#define glUniform1i ((void(APIENTRY*)(GLint,GLint))glf[10])
#define glGenFramebuffers ((void(APIENTRY*)(GLsizei,GLuint*))glf[11])
#define glBindFramebuffer ((void(APIENTRY*)(GLenum,GLuint))glf[12])
#define glFramebufferTexture2D ((void(APIENTRY*)(GLenum,GLenum,GLenum,GLuint,GLint))glf[13])
#define glGenerateMipmap ((void(APIENTRY*)(GLenum))glf[14])
#define glActiveTexture ((void(APIENTRY*)(GLenum))glf[15])
#define glGenVertexArrays ((void(APIENTRY*)(GLsizei,GLuint*))glf[16])
#define glBindVertexArray ((void(APIENTRY*)(GLuint))glf[17])
#define glBlitFramebuffer ((void(APIENTRY*)(GLint,GLint,GLint,GLint,GLint,GLint,GLint,GLint,GLbitfield,GLenum))glf[18])
#define glGetShaderInfoLog ((void(APIENTRY*)(GLuint,GLsizei,GLsizei*,GLchar*))glf[19])

// ---------------- synth: 1:1 port of src/synth.js ----------------
static float L[NS], Rb[NS], ARP[NS], LEAD[NS], ER[NS];
static short PCM[NS * 2];
static unsigned seed = 1;
static double rnd(void) { seed = seed * 1664525u + 1013904223u; return seed / 2147483648.0 - 1; }
static double mtof(double m) { return 440 * pow(2, (m - 69) / 12); }
static void put(float *b, int k, double v) { if (k < NS) b[k] += (float)v; }
static double mn(double a, double b) { return a < b ? a : b; }
static double mx(double a, double b) { return a > b ? a : b; }

static void synth(void) {
  int e, i, j, i0, nt;
  double t, n, x, f, ph, env, dur, a, lo, bd, hi, sc, vel, PI = 3.14159265358979;
  for (e = 0; e < NEV; e++) {
    i0 = (int)(EV_S[e] * ST * SR); nt = EV_N[e]; dur = EV_L[e] * ST; vel = EV_V[e] / 255.0;
    ph = lo = bd = x = 0;
    switch (EV_I[e]) {
      case 0:
        for (j = 0; j < SR * .4; j++) {
          t = (double)j / SR; ph += (45 + 120 * exp(-t * 28)) / SR;
          a = sin(2 * PI * ph) * exp(-t * 7) * 1.4; a = tanh(a * 1.6) * .7 * vel;
          put(L, i0 + j, a); put(Rb, i0 + j, a);
        } break;
      case 1:
        for (j = 0; j < SR * .25; j++) {
          t = (double)j / SR; ph += 185.0 / SR;
          a = (rnd() * exp(-t * 16) * .45 + sin(2 * PI * ph) * exp(-t * 30) * .4) * vel;
          put(L, i0 + j, a); put(Rb, i0 + j, a);
        } break;
      case 2: case 3:
        sc = EV_I[e] == 2 ? 70 : 18;
        for (j = 0; j < SR * .2; j++) {
          t = (double)j / SR; f = rnd(); a = (f - x) * exp(-t * sc) * .12 * vel; x = f;
          put(L, i0 + j, a); put(Rb, i0 + j, a * .7);
        } break;
      case 4:
        f = mtof(nt);
        for (j = 0; j < (dur + .05) * SR; j++) {
          t = (double)j / SR; ph += f / SR; ph -= floor(ph);
          a = ph < .5 ? 1 : -1;
          sc = 2 * sin(PI * mn(.22, (180 + 2600 * exp(-t * 14)) / SR));
          lo += sc * bd; hi = a - lo - .35 * bd; bd += sc * hi;
          env = mn(1, t * 400) * (t < dur ? 1 : mx(0, 1 - (t - dur) * 20));
          a = lo * env * .32 * vel;
          put(L, i0 + j, a); put(Rb, i0 + j, a);
        } break;
      case 5:
        for (j = 0; j < (dur + .04) * SR; j++) {
          t = (double)j / SR; n = (double)(i0 + j) / SR;
          f = mtof(CHD[nt][(int)floor(n / (ST / 4)) % 3]);
          ph += f / SR; ph -= floor(ph);
          a = ph < .3 + .15 * sin(n * 1.7) ? 1 : -1;
          env = mn(1, t * 500) * exp(-t * (dur > 1 ? 1.2 : 9)) * (t < dur ? 1 : mx(0, 1 - (t - dur) * 25));
          put(ARP, i0 + j, a * env * .16 * vel);
        } break;
      case 6:
        for (j = 0; j < (dur + .1) * SR; j++) {
          t = (double)j / SR; n = (double)(i0 + j) / SR;
          f = mtof(nt + (t < .03 ? 12 : 0) + .3 * sin(2 * PI * 5.5 * t) * mn(1, mx(0, (t - .15) * 4)));
          ph += f / SR; ph -= floor(ph);
          a = ph < .3 + .18 * sin(n * 2.3) ? 1 : -1;
          env = mn(1, t * 300) * (.7 + .3 * exp(-t * 8)) * (t < dur ? 1 : mx(0, 1 - (t - dur) * 12));
          put(LEAD, i0 + j, a * env * .14 * vel);
        } break;
    }
  }
  lo = bd = 0;
  for (i = 0; i < NS; i++) {
    n = (double)i / SR / BAR;
    f = n < 8 ? 250 * pow(20, n / 8) : (n >= 32 && n < 40) ? 700 + 2300 * (.5 + .5 * cos((n - 32) * PI / 2)) : 5000;
    sc = 2 * sin(PI * f / SR);
    lo += sc * bd; hi = ARP[i] - lo - .6 * bd; bd += sc * hi;
    L[i] += (float)(lo * .8); Rb[i] += (float)lo;
  }
  j = (int)(3 * ST * SR);
  for (i = 0; i < NS; i++) ARP[i] = 0;
  for (i = 0; i < NS; i++) {
    ARP[i] = i >= j ? LEAD[i - j] + ER[i - j] * .4f : 0;
    ER[i] = i >= j ? ARP[i - j] * .4f : 0;
    PCM[i * 2] = (short)(tanh((L[i] + LEAD[i] + ARP[i] * .3 + ER[i] * .1) * .9) * 32767);
    PCM[i * 2 + 1] = (short)(tanh((Rb[i] + LEAD[i] + ER[i] * .3 + ARP[i] * .1) * .9) * 32767);
  }
}

// ---------------- GDI text layer: mirrors drawText() in src/main.js ----------------
static HDC tdc; static unsigned char *bits; static HFONT fMono25, fMono28, fBig76, fBig92, fBig38;
#define MW 460
#define MH 130
#define MX0 572
#define MY0 238
static unsigned char wmask[MH][MW];

static HFONT mkfont(int px, int mono) {
  return CreateFontA(-px, 0, 0, 0, mono ? FW_BOLD : FW_HEAVY, 0, 0, 0, 0, 0, 0, ANTIALIASED_QUALITY, 0, mono ? "Consolas" : "Arial Black");
}
static void txt(const char *s, int n, int x, int y, HFONT f, COLORREF c, UINT al) {
  SIZE sz; SelectObject(tdc, f); SetTextColor(tdc, c); SetTextAlign(tdc, al);
  GetTextExtentPoint32A(tdc, "M", 1, &sz);
  TextOutA(tdc, x, y - sz.cy / 2, s, n);
}
static void wordmark(void) {   // render "inleed" at 4x into a temp DIB, downsample to wmask
  BITMAPINFO bi = {{sizeof(BITMAPINFOHEADER), MW * 4, -MH * 4, 1, 32}};
  unsigned char *b; int i, x, y, k; POINT p[3];
  HDC dc = CreateCompatibleDC(0);
  HBITMAP bm = CreateDIBSection(dc, &bi, DIB_RGB_COLORS, (void **)&b, 0, 0);
  SelectObject(dc, bm); SelectObject(dc, GetStockObject(WHITE_BRUSH)); SetPolyFillMode(dc, WINDING);
  BeginPath(dc);
#define PX(v) (int)((WORDP[v] / 100.0 * 5.8 + 257.2 - MX0) * 4)
#define PY(v) (int)((WORDP[v] / 100.0 * 5.8 + 181.1 - MY0) * 4)
  for (i = 0; i < NWORD;) {
    switch (WORDP[i] / 100) {
      case 0: MoveToEx(dc, PX(i + 1), PY(i + 2), 0); i += 3; break;
      case 1: LineTo(dc, PX(i + 1), PY(i + 2)); i += 3; break;
      case 2: for (k = 0; k < 3; k++) { p[k].x = PX(i + 1 + k * 2); p[k].y = PY(i + 2 + k * 2); }
              PolyBezierTo(dc, p, 3); i += 7; break;
      default: CloseFigure(dc); i++;
    }
  }
  EndPath(dc); FillPath(dc);
  GdiFlush();
  for (y = 0; y < MH; y++) for (x = 0; x < MW; x++) {
    int s = 0, u, v;
    for (v = 0; v < 4; v++) for (u = 0; u < 4; u++) s += b[((y * 4 + v) * MW * 4 + x * 4 + u) * 4 + 1];
    wmask[y][x] = (unsigned char)(s / 16);
  }
  DeleteDC(dc); DeleteObject(bm);
}
static void drawText(double t) {
  double b = t / BAR, l; int i, n = 0, cx = 70, len; SIZE sz;
  memset(bits, 0, W * H * 4);
  if (b < 8) {
    for (i = 0; i < NTERM; i++) {
      const char *s = TERM_S[i];
      if (b < TERM_B[i]) break;
      len = lstrlenA(s);
      n = (int)((b - TERM_B[i]) * BAR * (s[0] == '$' ? 14 : 60)); if (n > len) n = len;
      txt(s, n, 70, 80 + i * 36, fMono25, RGB(255, 0, 0), TA_LEFT | TA_TOP);
      GetTextExtentPoint32A(tdc, s, n, &sz); cx = 70 + sz.cx;
    }
    if ((int)(t * 3) & 1) { RECT r = {cx + 2, 66 + (i - 1) * 36, cx + 15, 92 + (i - 1) * 36}; FillRect(tdc, &r, (HBRUSH)GetStockObject(WHITE_BRUSH)); }
  } else if (b >= 32 && b < 40) {
    txt(SCROLL, lstrlenA(SCROLL), (int)(W - (t - 32 * BAR) * 420), 620, fBig76, RGB(255, 0, 0), TA_LEFT | TA_TOP);
  } else if (b >= 40 && b < 56) {
    for (i = 0; i < NOVER; i++) {
      l = b - OVER_B[i];
      if (l >= 0 && l < 2.6 && (l > .3 || ((int)(t * 16) & 1))) {
        n = (int)(l * BAR * 18); len = lstrlenA(OVER_S[i]); if (n > len) n = len;
        txt(OVER_S[i], n, 640, 360, fBig92, RGB(0, 255, 0), TA_CENTER | TA_TOP);
        GetTextExtentPoint32A(tdc, OVER_S[i], len, &sz); cx = sz.cx / 2 + 50;   // box fits the full text
        SelectObject(tdc, GetStockObject(NULL_BRUSH));
        Rectangle(tdc, 640 - cx - 2, 360 - 77, 640 + cx + 2, 360 + 77);
        Rectangle(tdc, 640 - cx, 360 - 75, 640 + cx, 360 + 75);
      }
    }
  } else if (b >= 56) {
    double a = b - 60; a = a < 0 ? 0 : a > 1 ? 1 : a; int y, x;
    txt(GREETS, lstrlenA(GREETS), (int)(W - (b - 58) * BAR * 260), 672, fMono28, RGB(0, 255, 0), TA_LEFT | TA_TOP);
    txt(SITE, lstrlenA(SITE), 640, 470, fBig38, RGB(0, (int)(255 * a), 0), TA_CENTER | TA_TOP);
    GdiFlush();
    for (y = 0; y < MH; y++) for (x = 0; x < MW; x++) bits[((MY0 + y) * W + MX0 + x) * 4 + 2] = wmask[y][x];
  }
  GdiFlush();
}

// ---------------- GL helpers ----------------
static GLuint prog(const char *fs) {
  static const char *hdr = "#version 330\n", *vs = "void main(){gl_Position=vec4(vec2(gl_VertexID&1,gl_VertexID>>1)*4.-1.,0,1);}";
  const char *src[2]; GLuint p = glCreateProgram(), s; int k;
  for (k = 0; k < 2; k++) {
    s = glCreateShader(k ? GL_FRAGMENT_SHADER : GL_VERTEX_SHADER);
    src[0] = hdr; src[1] = k ? fs : vs;
    glShaderSource(s, 2, src, 0); glCompileShader(s);
#ifdef DEBUG
    { char log[4096]; log[0] = 0; glGetShaderInfoLog(s, 4096, 0, log); if (log[0]) MessageBoxA(0, log, "shader", 0); }
#endif
    glAttachShader(p, s);
  }
  glLinkProgram(p); return p;
}
static void tex(GLuint t, int mip) {
  glBindTexture(GL_TEXTURE_2D, t);
  glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE); glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
  glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, mip ? GL_LINEAR_MIPMAP_LINEAR : GL_LINEAR);
  glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
}
static void draw(GLuint p, float t, float k, float s, const char *smp, int unit) {
  glUseProgram(p);
  glUniform2f(glGetUniformLocation(p, "R"), W, H);
  glUniform4f(glGetUniformLocation(p, "U"), t, k, s, 0);
  glUniform1i(glGetUniformLocation(p, smp), unit);
  glDrawArrays(GL_TRIANGLES, 0, 3);
}

static PIXELFORMATDESCRIPTOR pfd = {sizeof(pfd), 1, PFD_DRAW_TO_WINDOW | PFD_SUPPORT_OPENGL | PFD_DOUBLEBUFFER, 0, 32};
static WAVEFORMATEX wfx = {WAVE_FORMAT_PCM, 2, SR, SR * 4, 4, 16, 0};
static WAVEHDR wh = {(LPSTR)PCM, sizeof(PCM)};
static const int ctxAttr[] = {WGL_CONTEXT_MAJOR_VERSION_ARB, 3, WGL_CONTEXT_MINOR_VERSION_ARB, 3, WGL_CONTEXT_PROFILE_MASK_ARB, 1, 0};

static volatile int quit;
static LRESULT CALLBACK wndproc(HWND h, UINT m, WPARAM w, LPARAM l) {
  if ((m == WM_KEYDOWN && w == VK_ESCAPE) || m == WM_CLOSE || m == WM_DESTROY) { quit = 1; return 0; }
  if (m == WM_SETCURSOR) { SetCursor(0); return 1; }
  return DefWindowProcA(h, m, w, l);
}

int WINAPI WinMain(HINSTANCE hi, HINSTANCE hp, LPSTR cmd, int show) {
  int sw = GetSystemMetrics(SM_CXSCREEN), sh = GetSystemMetrics(SM_CYSCREEN), i, vw, vh;
  HWAVEOUT wo; MMTIME mt = {TIME_SAMPLES}; MSG msg; double t, lk = -99, ls = -99;
  GLuint vao, ft, tt, ot, fb[2], p1, p2;
  WNDCLASSA wc = {CS_OWNDC, wndproc, 0, 0, hi, 0, 0, (HBRUSH)GetStockObject(BLACK_BRUSH), 0, "InleedDemo"};
  RegisterClassA(&wc);
  HWND hw = CreateWindowExA(0, "InleedDemo", "Inleed Demo", WS_POPUP | WS_VISIBLE, 0, 0, sw, sh, 0, 0, hi, 0);
  HDC dc = GetDC(hw);
  HGLRC rc;
  BITMAPINFO bi = {{sizeof(BITMAPINFOHEADER), W, -H, 1, 32}};
  SetPixelFormat(dc, ChoosePixelFormat(dc, &pfd), &pfd);
  wglMakeCurrent(dc, wglCreateContext(dc));
  rc = ((HGLRC(WINAPI*)(HDC, HGLRC, const int *))wglGetProcAddress("wglCreateContextAttribsARB"))(dc, 0, ctxAttr);
  wglMakeCurrent(dc, rc);
  for (i = 0; i < 20; i++) glf[i] = wglGetProcAddress(glNames[i]);
  glClear(GL_COLOR_BUFFER_BIT); SwapBuffers(dc);

  // text layer
  tdc = CreateCompatibleDC(dc);
  SelectObject(tdc, CreateDIBSection(tdc, &bi, DIB_RGB_COLORS, (void **)&bits, 0, 0));
  SetBkMode(tdc, TRANSPARENT);
  SelectObject(tdc, CreatePen(PS_SOLID, 1, RGB(0, 255, 0)));
  fMono25 = mkfont(25, 1); fMono28 = mkfont(28, 1); fBig76 = mkfont(76, 0); fBig92 = mkfont(84, 0); fBig38 = mkfont(38, 0);
  wordmark();

  // GL resources
  p1 = prog(SCENE_FS); p2 = prog(POST_FS);
  glGenVertexArrays(1, &vao); glBindVertexArray(vao);
  glGenTextures(1, &ft); glGenTextures(1, &tt); glGenTextures(1, &ot); glGenFramebuffers(2, fb);
  glActiveTexture(GL_TEXTURE0 + 2); tex(ot, 0); glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA8, W, H, 0, GL_RGBA, GL_UNSIGNED_BYTE, 0);
  glBindFramebuffer(GL_FRAMEBUFFER, fb[1]); glFramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, ot, 0);
  glActiveTexture(GL_TEXTURE0 + 1); tex(tt, 0);
  glActiveTexture(GL_TEXTURE0); tex(ft, 1); glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA16F, W, H, 0, GL_RGBA, GL_HALF_FLOAT, 0);
  glBindFramebuffer(GL_FRAMEBUFFER, fb[0]); glFramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, ft, 0);

#ifdef DEBUG
  { // debug: render frames at fixed bars to shot_XX.bmp and quit (verifies the GL path without audio)
    static const float bars[] = {3, 9.2f, 13.5f, 18.5f, 25.5f, 35.1f, 41.5f, 44.5f, 49.8f, 62};
    static unsigned char px[W * H * 3]; char fn[16] = "shot_00.bmp"; int k; DWORD wr;
    unsigned char hdr[54] = {'B', 'M'}; *(int *)(hdr + 2) = 54 + sizeof(px); hdr[10] = 54; hdr[14] = 40;
    *(int *)(hdr + 18) = W; *(int *)(hdr + 22) = H; hdr[26] = 1; hdr[28] = 24;
    for (k = 0; k < 10; k++) {
      t = bars[k] * BAR; drawText(t);
      glActiveTexture(GL_TEXTURE0 + 1); glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA8, W, H, 0, GL_BGRA, GL_UNSIGNED_BYTE, bits);
      glBindFramebuffer(GL_FRAMEBUFFER, fb[0]); glViewport(0, 0, W, H); draw(p1, (float)t, .5f, 0, "X", 1);
      glActiveTexture(GL_TEXTURE0); glGenerateMipmap(GL_TEXTURE_2D);
      glBindFramebuffer(GL_FRAMEBUFFER, fb[1]); draw(p2, (float)t, .5f, 0, "S", 0);
      glReadPixels(0, 0, W, H, GL_BGR_EXT, GL_UNSIGNED_BYTE, px);
      fn[5] = '0' + k / 10; fn[6] = '0' + k % 10;
      HANDLE f = CreateFileA(fn, GENERIC_WRITE, 0, 0, CREATE_ALWAYS, 0, 0);
      WriteFile(f, hdr, 54, &wr, 0); WriteFile(f, px, sizeof(px), &wr, 0); CloseHandle(f);
    }
    return 0;
  }
#endif
  synth();
  waveOutOpen(&wo, WAVE_MAPPER, &wfx, 0, 0, 0);
  waveOutPrepareHeader(wo, &wh, sizeof(wh));
  waveOutWrite(wo, &wh, sizeof(wh));

  vw = sw; vh = sw * 9 / 16; if (vh > sh) { vh = sh; vw = sh * 16 / 9; }
  do {
    while (PeekMessageA(&msg, 0, 0, 0, PM_REMOVE)) DispatchMessageA(&msg);
    waveOutGetPosition(wo, &mt, sizeof(mt));
    t = mt.u.sample / (double)SR;
    for (i = 0; i < NEV; i++) if (EV_S[i] * ST <= t) {   // latest kick / snare for sync envelopes
      if (EV_I[i] == 0 && EV_S[i] * ST > lk) lk = EV_S[i] * ST;
      if (EV_I[i] == 1 && EV_S[i] * ST > ls) ls = EV_S[i] * ST;
    }
    drawText(t);
    glActiveTexture(GL_TEXTURE0 + 1); glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA8, W, H, 0, GL_BGRA, GL_UNSIGNED_BYTE, bits);
    glBindFramebuffer(GL_FRAMEBUFFER, fb[0]); glViewport(0, 0, W, H);
    draw(p1, (float)t, (float)exp((lk - t) * 8), (float)exp((ls - t) * 10), "X", 1);
    glActiveTexture(GL_TEXTURE0); glGenerateMipmap(GL_TEXTURE_2D);
    glBindFramebuffer(GL_FRAMEBUFFER, fb[1]);
    draw(p2, (float)t, (float)exp((lk - t) * 8), (float)exp((ls - t) * 10), "S", 0);
    glBindFramebuffer(GL_READ_FRAMEBUFFER, fb[1]); glBindFramebuffer(GL_DRAW_FRAMEBUFFER, 0);
    glClear(GL_COLOR_BUFFER_BIT);
    glBlitFramebuffer(0, 0, W, H, (sw - vw) / 2, (sh - vh) / 2, (sw + vw) / 2, (sh + vh) / 2, GL_COLOR_BUFFER_BIT, GL_LINEAR);
    SwapBuffers(dc);
  } while (t < SONGLEN - .2 && !quit);
  waveOutReset(wo); waveOutClose(wo);
  return 0;
}
