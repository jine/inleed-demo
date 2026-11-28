> [!WARNING]
> # ⚠️ This is NOT official Inleed content
>
> **This is a fan project. Nothing else, nothing more.**
>
> It is not made, endorsed, sponsored or approved by Inleed or Yelles AB, and it does not speak
> for the company in any way. The Inleed name and logo belong to their owner and appear here
> only as a tribute.
>
> It's made by one person, me, in my own time. I don't represent Inleed or anyone else.
> Wherever the text below says "we", "our" or "the Inleed crew", that's the demo playing a
> character. It means me, and nothing here is an official statement.

```
     ___ _   _ _     _____ _____ ____
    |_ _| \ | | |   | ____| ____|  _ \
     | ||  \| | |   |  _| |  _| | | | |
     | || |\  | |___| |___| |___| |_| |
    |___|_| \_|_____|_____|_____|____/

    -=[  h o s t   t h e   p l a n e t  ]=-
    realtime demo :: browser 15.5k :: win64 64000 bytes
```

# INLEED // host the planet

Two minutes. Two shaders. One synth. Zero bytes of stock anything.

This is our first ever demo. We're a hosting company, not a demogroup, so please lower
your expectations accordingly and then be pleasantly surprised.

- **Browser version:** `dist/inleed.html`, 15,543 bytes, single file. Click to boot, goes fullscreen.
- **Windows version:** `dist/inleed.exe`, 64,000 bytes, 64-bit, OpenGL 3.3. Esc to bail.
- **Soundtrack:** rendered on the fly from the page, 21.9 MB of WAV if you want it on your phone.

Watch it live at **https://demo.jine.nu** (bring headphones, the snare is loud).

---

## the brief

Someone at the office went "we should make a demo for the scene, with our logo and 8-bit music".
Nobody said no fast enough, so here's what we pinned down before writing a single line:

- **It has to feature Inleed and the logo.** The blue mark (those six slanted bars) is the star.
  Draw it, morph it, bounce it, whatever.
- **8-bit music.** We went full C64 SID: pulse waves with PWM, chord arpeggios fast enough to
  sound like chords, a filtered octave bass, noise drums. Upbeat, slightly euphoric, A minor.
- **64K max, as small as possible**, but never at the cost of skipping the procedural stuff.
  Everything you see and hear is generated: graphics are raymarched and computed per pixel,
  music is synthesized at startup.
- **Theme: hosting, servers, cyber.** Think the movie Hackers, think datacenters, think neon.
- **Both a browser version and a Windows exe**, sharing as much as possible.
- **About two minutes, then it ends.** With an end screen and greetings, like you're supposed to.
- **Make up the scroller text yourselves.** We did. Sorry.

## running order

128 BPM, one bar is 1.875 s. Everything cuts on the bar.

| bars | what happens |
|---|---|
| 0–8 | **Boot.** A CRT terminal types its way through a fake BIOS, `ssh root@rack01.inleed.se`, ACCESS GRANTED, then the tube powers off into a dot. Arp filter slowly opens. |
| 8–16 | **The mark.** The six bars slide in from both sides, bounce on the kick, then straighten out, grow deep, sprout LEDs and logo-blue light strips and turn into server blades. The rack keeps growing a blade per beat while the camera dives in. |
| 16–32 | **Datacenter.** Endless aisle of racks, blinking LEDs (mostly blue, the odd amber one, because there's always one), wet-look floor reflections, data packets zipping along the cable trays. Camera cuts every 4 bars. |
| 32–40 | **Oldschool.** Plasma, copper bars, a checkerboard floor, a sine scroller and the logo mark bouncing like it's 1989. The kick drops out, the arp filter wobbles. |
| 40–56 | **Cyberspace.** A neon city of glyph-covered towers, Hackers style. ACCESS GRANTED. HOST THE PLANET. UPTIME 99.99%. The camera climbs over the skyline and dives back in. |
| 56–66 | **Finale.** The full Inleed wordmark with light rays, https://inleed.se, greetings, fade. |

## how it works

**One shader for everything.** `src/scene.glsl` holds all six scenes in a single fragment shader
and picks one based on time. The 3D parts are sphere-traced signed distance fields: the
datacenter is two boxes and a modulo, the city is one box per 4×4 cell with a height from a hash.
A second pass (`src/post.glsl`) does bloom from the mipmap chain, chromatic aberration, block
glitches and flashes on every cut, grain and a vignette.

**The logo is maths.** We took the coordinates straight out of our SVG and wrote the mark as a
2D distance function: two columns of three sheared boxes. Same function, extruded, gives the 3D
bars that morph into blades. The shear goes to zero, the right column widens to match the left,
depth goes up, and suddenly they're servers. The "inleed" letters are the real SVG paths, drawn
into a texture.

**Text is a texture.** Terminal, scroller, overlays and greetings are drawn every frame into a
1280×720 layer (canvas in the browser, GDI in the exe) that the shader samples. Red channel for
one kind of text, green for another, so the shader can treat them differently: CRT warp for the
terminal, sine wave for the scroller, glitch for the overlays.

**The synth.** `src/synth.js` and its 1:1 C twin in `win/main.c`. Seven instruments (kick,
snare, two hats, bass, arp, lead), a state-variable filter for the bass plucks and the arp
sweeps, an octave blip and delayed vibrato on the lead, a ping-pong echo, tanh on the master.
The song (`src/song.js`) is chords, two melodies and an arrangement that turns into about 2,800
note events. The whole track renders in about a second before you can click. Noise comes from a
plain LCG so both versions produce the same hiss.

**Sync** is just the kick and snare envelopes fed to the shader as uniforms. The grid pulses,
light strips flash, glitches fire on the snare.

**Packing the browser version:** esbuild minifies, deflate-raw squeezes, the result goes in as
base64 and a one-line loader runs it through `DecompressionStream` and `eval`. The boot screen
shows the page's own size, which changes the page's size, so the build loops until the
number it prints matches the file it writes. Takes two rounds.

**The exe** is plain C, cross-compiled with mingw-w64 from WSL. OpenGL 3.3 core, waveOut
for sound, the same two shaders, plus a generated header with the note events and texts.

## things that went wrong (the fun part)

- **The synth took 15 seconds to render.** Turned out that was just our Node test harness:
  running the code inside a `vm` context makes every global lookup slow. In plain function
  scope it's 1.1 s. We spent longer finding that than writing the bass.
- **The first exe was 131 MB.** `-fdata-sections` makes mingw's linker fold the big zeroed audio
  buffers from `.bss` into `.data`, so 120 MB of zeros got written into the file. Dropping one
  flag took it to 52 KB. (It happened twice, because we forgot.)
- **"HOST THE PLANET" didn't fit in its box.** Arial Black is very wide. The box now measures
  the text instead of trusting us.
- **Windows Defender called us a trojan.** `Trojan:Win32/Sabsik.TE.A!ml`. Our 27 KB exe looked
  exactly like malware to a machine-learning model: no C runtime, a custom entry point, data
  decompressed in memory via `cabinet.dll`, ASLR switched off to save bytes, and
  `GetAsyncKeyState` to check for Esc (the keylogger API, oops). We rebuilt it boring on purpose:
  standard WinMain, 64-bit, ASLR and DEP on, version info, a manifest, a real window procedure,
  nothing packed. Defender is happy now. It cost us 37 KB. Worth it.
- **The exe ended up at exactly 64,000 bytes.** We didn't aim for that. It's section alignment
  being funny. And yes, we had the "is 64k 64,000 or 65,536" argument. The scene says 65,536,
  so we're under the limit with room for 1,536 more bytes of regret.
- **The download button started the demo.** The size number on the button is its own element, so
  clicking the number counted as clicking the page, which boots the demo. Classic.
- **Uploading the WAV.** Our own hosting API caps uploads at 8 MB and the WAV is 21.9 MB. Chip noise
  barely compresses (18 MB zipped), so we split it in five, glued it back together on the
  server with `cat`, and checked the sha256 like paranoid people. It matched.
- **Canvas and GDI disagree about everything.** Baselines, font weights, colour order (GDI gives
  you BGRA). ClearType would have smeared colour fringes across our channel-masked text layer,
  so the exe asks for plain grayscale antialiasing, and draws the wordmark at 4x and averages
  it down because GDI can't antialias paths.
- **Browsers won't play audio until you click.** Hence "CLICK TO BOOT", which honestly looks
  better than an autoplay would have anyway.
- **We changed the boot screen font about nine times.** It's fine now. Don't ask.

## build it yourself

You need Node and, for the exe, mingw-w64. On WSL, Windows also has to run the result, obviously.

```bash
npm install
./build.sh
```

That produces `dist/inleed.html`, `dist/inleed-dev.html` (readable, open with `#40` on the
end of the URL to jump to bar 40) and `dist/inleed.exe`. `node tools/wav.mjs` renders the
soundtrack to `dist/inleed.wav`. `EXTRA=-DDEBUG win/build.sh` builds an exe that dumps ten
frames to BMP and quits, handy when you can't watch the screen.

Texts live in `src/script.js`, notes in `src/song.js`. Change a melody, rebuild, both versions
follow.

## greetings

All Inleed customers • the support crew • the dev team • the on-call heroes of the night shift •
every sysadmin who ever rebooted on a Friday • and you, for reading this far.

## credits

Concept, direction and opinions about fonts: jine
Everything else: the Inleed crew

<sub>Yes, this was made with the help of AI. C'mon, it's 2026.</sub>
