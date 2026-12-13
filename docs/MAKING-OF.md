# Making RIPTIDE fit in 64 KiB

[Back to the demo](../README.md) · [Music](#the-score-is-the-clock) · [Particles](#from-letters-to-particles) · [Fire](#setting-a-sun-on-fire) · [Fractals](#through-the-eclipse) · [Water](#three-ways-to-make-a-liquid) · [Rebuild the pictures](#try-it-yourself)

At **0:35.460** you can already see the next scene through the hole in the sun.
A little later, the tunnel opens onto a kaleidoscope. Its lines bend under
the first raindrops. The same ripples then break up the reflection of a
sunrise. This was the idea behind RIPTIDE. Give each effect a second job
in the following shot, so the cuts feel like one continuous journey.

![A black sun opens to reveal a blue Menger sponge, then the camera passes through the opening.](images/eclipse.webp)

*34.100 s, 35.460 s and 36.060 s. The cube is already moving during the eclipse.*

The constraint was **65,536 bytes for the entire executable**. One
uncompressed RGBA frame at 960 × 540 would take 2,073,600 bytes. The
stereo music would take another 50,688,000. The file stores the instructions
for making those things, from the coordinates of the letters to the drum hits.
Every image on this page comes from those instructions.

## Where the bytes went

This is the stripped x86-64 Linux build made with GNU binutils 2.47.
Use `wc -c riptide` for the competition size and `size -A riptide` for the
breakdown. Linker versions and alignment can shift the numbers.

| On disk | Bytes | Contents |
| --- | ---: | --- |
| `.text` | 36,378 | Player, synth, rendering and effects |
| `.rodata` | 15,776 | Score, outlines, palettes, constants and strings |
| `.data` | 8 | Initial window flags and frame limit |
| Rest of the file | 6,598 | ELF headers, dynamic linking, section tables, padding |
| **Complete ELF** | **58,760** | **6,776 bytes to spare** |

[The entry unit](../src/riptide.s) assembles the whole program with GNU
`as` in Intel syntax. [The Makefile](../Makefile) links it directly with
`ld`, starting at `_start`. The loader resolves SDL2 for the window,
texture presentation, audio, clock and worker primitives. Every synth
voice and every pixel effect runs in assembly on the CPU. There is no
executable packer. Debug symbols stay in `build/riptide.dbg`.

Two small decisions pay off across the whole program.

* **Share constants.** Most floating-point instructions need their constants
  in registers or memory. In [math.inc](../src/math.inc), `sf` and `vf`
  send literals to mergeable read-only sections with 4-byte and 32-byte
  entries. The linker can fold repeated bit patterns. A line like
  `sf mulss,xmm0,0.25` becomes a multiply with a RIP-relative memory operand.
* **Give temporary data a lifetime.** The ELF reserves 205,662,224 bytes
  in `.bss` (about 196 MiB). This is zero-initialized memory with no
  corresponding block of zeros in the file. The synth needs large mixing
  buffers only at startup. After mastering, `madvise(MADV_DONTNEED)`
  lets Linux discard their pages. Later, the pool borrows the address of
  `synthbus` to hold the image seen through the water.

## The score is the clock

A 160 BPM track at 48 kHz has a useful property. Every sixteenth note
falls on an integer sample frame. One sample frame holds both stereo
channels. The same numbers drive the tracker, cameras and video exporter.

| Unit | Sample frames | Time |
| --- | ---: | ---: |
| Sixteenth note | 4,500 | 93.75 ms |
| Quarter note | 18,000 | 375 ms |
| Bar of 4/4 | 72,000 | 1.5 s |
| Movement of eight bars | 576,000 | 12 s |
| Eleven movements | 6,336,000 | 132 s |

For example, the first bar inside the blue sponge at 0:36 is stored in
[patterns.inc](../src/patterns.inc) as four bytes.

```asm
.byte Fm, 8,6,PAD+ARP+FAST+CRASH
```

The bytes select a chord, a drum pattern, a bass phrase and a set of
switches. The entire **order list** takes 88 × 4 = 352 bytes. Chords,
patterns, melodies and fills live in separate reusable tables. Each kit
pattern holds five 16-bit masks, one per drum lane. Bit zero plays first.
Here is pattern 8, read left to right in time.

```text
             1e&a 2e&a 3e&a 4e&a
kick   1111  x... x... x... x...
snare  1010  .... x... .... x...
hat    5555  x.x. x.x. x.x. x.x.
open   4444  ..x. ..x. ..x. ..x.
ghost  0000  .... .... .... ....
```

The four digits beside each lane are hexadecimal. In the bass phrases
the high nibble is a semitone offset and the low nibble gives the gate in
sixteenths. For instance, `0xc2` plays an octave up for an eighth note.
In the lead melody a byte of 1 ties the preceding eighth into the next.

Both `compose` in [score.s](../src/score.s) and `trigger` in
[stage.s](../src/stage.s) use `bt` to read the drum bits. The picture
can even anticipate a hit slightly. For a distance `d` measured in
sixteenths from a drum hit, the visual envelope uses

```text
u = clamp(2.5 × d + 0.5, 0, 1)
strength = 1.2 × u² × (3 − 2u) × (1 − d/4)⁴
```

The renderer checks the next step, the current step and up to three
previous ones, keeping the strongest response. The shutter starts to
open 18.75 ms early. A snare roll stays bright without adding every
flash together. Watch the strand width in Swarm and the heat of the
corona in Black Sun. Editing a snare bit changes both the sound and the
animation wherever that pattern is used.

### Synthesizing Undercurrent

The score starts in F minor. The broken kick patterns under the braid
give way to four-on-the-floor drums in the tunnel. At 1:00 the drums
almost disappear, leaving room for the first rings on the water. In
Ignition, the lead answers its earlier phrase over faster arpeggios.
The closing bars strip the harmony down to an open fifth.

[The synth](../src/score.s) makes the whole stereo track before playback.
Here is a path through the code if you want to hear what each stage does.

| Routine | What to listen for | How it works |
| --- | --- | --- |
| `make_tables` | Smooth oscillators under a bright saw | x87 `fsin` builds 4,096 samples. Summing harmonics 1 to 16 with weights `1/k − 1/17` makes the tapered saw. |
| `make_kit` | Bass drum punch, snare wires, metallic hats | A falling pitch and a short click form the kick. Filtered noise excites four damped resonances. The snare adds two pitched modes. |
| `voice` | Wide pads, plucks, a rough bass with a steady bottom | Detuned saws beat against each other. A pluck loses modulation depth as it decays. A centered sub holds the pitch when the saws cancel. |
| `voice` with `EDGE` or `SOLO` | Changing growl and short power chords | A 7:2 phase modulator feeds a swept state-variable filter. The stabs drive a root and fifth through saturation and a band-pass filter. |
| `master` | A pulse in the low end and echoes between beats | A kick envelope ducks the pitched parts. The delayed stereo channels swap sides on each repeat. |

The oscillators count one turn as 2³². A note at frequency `f` adds about
`f × 2³² / 48000` per sample. Unsigned overflow wraps the phase for free.
The top 12 bits index the table. The camera gets cosines from that same
sine table by adding 1,024 to an index.

Pre-rendering the music makes two useful tricks cheap. The ducking ramp
can begin **120 samples before** each kick, a 2.5 ms head start. The
audio callback then only has to copy stereo frames, even when the picture
is busy marching rays. The dotted-eighth delay spans 13,500 samples
(281.25 ms). A second pair of shorter feedback paths, 2,411 and 3,613
samples long, gives the instruments a room. After DC removal the mixer
uses a bounded curve, `x / sqrt(1 + x²)`, followed by smoothing, headroom
and the final fade.

### Keeping the camera smooth

[The player](../src/player.s) asks SDL for 512 sample frames per callback.
Following that cursor exactly would make a camera jump in roughly 10.7 ms
steps. Instead, the player advances a high-resolution counter, carries the
remainder of each division and corrects one sixteenth of the timing error
towards the middle of the audio block. Large errors trigger a resync.
During ordinary playback the position can only move forward.

For offline rendering, frame `n` starts at
`start + floor(n × 48000 / fps)`. At 60 fps that is exactly 800 sample
frames per image. A slow frame changes the time it takes to render the
movie without changing the movement of the camera.

## From letters to particles

[The title](../src/logo.s) starts with byte-sized polygon vertices on a
232 × 40 grid. Each crossing toggles a bit on a scanline. A running XOR
fills the letters and leaves the counters in R, P and D open. Two passes
over a 2,048 × 512 grid estimate the distance to the edge, charging three
units for a horizontal or vertical step and four for a diagonal. The sign
records which side of the outline a sample landed on.

Four rotated subpixel samples soften the silhouette. Differences between
nearby distances give the bevel its normal, which selects a color from a
blue, white and amber reflection gradient. For the explosion, `shatter`
samples the same field every three texels and throws the lit points into
[the star tunnel](../src/space.s). Running that local clock backwards
rebuilds the title at the end.

### A knot with 163,840 points

In [swarm.s](../src/swarm.s), the camera looks at 2,048 cross sections,
each carrying 80 strands. One parameter `t` walks the centerline.

```text
r = 149 + 77 cos(qt)
center = (r cos(pt), r sin(pt), 104 sin(qt))
```

With `(p,q) = (2,3)` this makes a trefoil. The centerline blends into a
figure eight, changes winding numbers while that figure is fully visible,
then opens out into a (3,5) knot. Switching the curve alone would make
every strand jump to a new angle. Around beat 11, the code also blends
the local radial direction that orients the strands.

Each strand gets a seeded offset, radius and color. Rotation, turbulence
and travelling crests of light change with the musical phase. Reusing the
same seeds gives the points an identity between frames, even after a seek.

![The braid as sharp points, just its diffuse light, and the final combination.](images/glow.webp)

*14.600 s. Direct light, halo alone, then both. Each panel goes through the display curve separately.*

[The smallest sprite](../src/sparks.s), `speck`, splits a point's light
between four pixels. At fractional coordinates `(u,v)` the weights are

```text
(1−u)(1−v)    u(1−v)
(1−u)v        uv
```

They sum to one. A point can slide across a pixel boundary without
popping in brightness. Larger particles use a soft quartic falloff.
With additive blending, dense crossings become the brightest parts of
the image automatically.

## Setting a sun on fire

![Black Sun with a smooth floor and corona, then displaced flames, then sparks and a plasma loop.](images/fire.webp)

*28.610 s. Zeroed noise table, restored noise table, then particle passes.*

[The noise generator](../src/noise.s) starts with the seed `0xc0ffee`.
A linear congruential generator fills a lattice. The program builds a
periodic 1,024 × 1,024 texture from seven layers of value noise, starting
at eight cells across and doubling to 512. Between corners it interpolates
with `f²(3 − 2f)`, which has zero slope at both ends. Amplitude starts at
0.72 and falls by a factor of 0.597 each octave. This sum is a form of
fractal Brownian motion, often shortened to fBm.

The expensive part happens once. The `sample` macro wraps texture
coordinates with a ten-bit mask and fetches eight values with
`vgatherdps`. [The fire pass](../src/fire.s) samples the texture three
times at increasing scales. Each earlier value displaces the next set
of coordinates. This *domain warping* makes small tongues of flame curl
around the larger plumes. Scrolling the lookups upwards supplies the flow.

Two shapes control where the gas glows. One grows hotter down the screen.
The other follows the signed distance from a moving circle. The hotter
value wins at each pixel. Clipping against the circle keeps the sun dark
inside, while a narrow highlight follows the rim. Red increases roughly
with the emission, green with its square and blue with its cube. That is
why the bright cores turn white. Finally 5,200 embers rise across the
frame and each active prominence sends 7,024 points between two places
on the rim.

## Through the eclipse

During the last bar of Black Sun, `fire` calls `menger` first with local
time shifted back by 32 beats. The next camera gets to run from beat −4
to zero behind the widening sun. On the downbeat the same camera keeps
going. The same timing trick connects several of the later scenes.

![A blue cube tunnel opens onto pink rings. The rings fold into a rotating kaleidoscope.](images/tunnel.webp)

*43.700 s, 47.600 s and 52.700 s. The tunnel exit moves towards the eye.*

### A sponge made of holes

A Menger sponge can be described by removing three perpendicular square
tunnels from each cell. [The marcher](../src/menger.s) asks how far a
ray can safely travel before it could encounter solid material. Fold
each coordinate into the nearest unit cell and take its absolute value.

```text
a = abs(p − round(p))
clearance = 1/6 − median(a.x, a.y, a.z)
```

Why the median? A point is inside a tunnel if **at least two** coordinates
are smaller than the half-width. That is exactly the test that the middle
of the three values passes. Four vector min/max instructions implement
`med3`. Repeating the test at scales 1, 3, 9 and 27, scaling the
clearances back to world units and taking their maximum cuts the nested
holes. Another maximum adds the outside bounds. A ray leaving the solid
behind can see the next scene through the far end.

### A kaleidoscope with seven iterations

[Overdrive](../src/prism.s) folds the screen into eight matching sectors
by taking the absolute values of the rotated coordinates and sorting the
pair. Inside a sector, the core loop repeats this operation seven times.

```text
p = abs(p) / clamp(dot(p,p), 0.235, 2) − animated_offset
```

Clamping the divisor keeps the center finite. At each iteration,
distances to a circle, a diamond and an axis contribute light. These
are orbit traps. A point glows when its path passes close to a shape,
even if it wanders far away later. The rhythm changes the radii, offsets
and rotation. The entire pattern keeps moving under the first raindrops.

## Three ways to make a liquid

### Rain at 1:00

![A grayscale water height field, its horizontal and vertical differences in red and green, and the final blue and gold water.](images/water.webp)

*68.500 s. The two bright points in the right panel are moving sources. Follow their wakes back through the other panels.*

[Rain](../src/pool.s) is the scene with a persistent physical state. A
damped wave equation moves the surface up and down at each pixel. Two
arrays hold the current height `h` and the previous height `old`. Add
the four neighboring heights to get `S`. One step is

```text
velocity = h − old
laplacian = S − 4h
next = h + 0.991 × velocity + 0.42 × laplacian
     = 0.42 × S + 0.311 × h − 0.991 × old
```

The velocity carries the wave forward. The Laplacian pulls a high point
towards its neighbors. The factor 0.991 bleeds off energy. The expanded
form explains the three numbers loaded just above `.waves`' inner loop.
The code can overwrite the old buffer because it only needs the *current*
neighbors. A zero border handles the edges. Swapping pointers costs less
than copying 518,400 heights after every tick.

The solver runs at **240 Hz**, one step per 200 audio frames. A drop lands
every 45 ticks, exactly an eighth note. Its pressure fades to zero over
an eight-pixel radius. Four impulses at offsets 0, 12, 24 and 36 ticks,
with strengths 1, −0.73, 0.44 and −0.211, imitate the rebound of the water
column. That produces a packet of rings from one drop. Halfway through
the movement two moving lights begin to disturb the surface continuously.

A height by itself says very little about a reflection. The important
quantity is the **slope**. These four instructions in `pool_row` find two
centered differences for eight neighboring pixels.

```asm
vmovups ymm0,[rdx-4]
vmovups ymm1,[rdx-PSTRIDE]
vsubps ymm0,ymm0,[rdx+4]
vsubps ymm1,ymm1,[rdx+PSTRIDE]
```

The red and green channels of the middle panel visualize those two
vectors. They bend the image underneath, displace a noise pattern on
the bottom and move the reflections of a wide blue light and a tighter
gold one across the surface.

**Seeking is the catch.** Jumping straight to 1:11 needs all the waves
from the preceding 11 seconds. The target tick is
`135 + floor(samples_within_Rain / 200)`. During playback, `prepool`
spreads the first 135 ticks over the tail of Overdrive. A cold seek starts
from zero and computes all missing ticks. A backwards seek clears the
arrays if the target is earlier than the current simulation. At 1:11 both
paths should arrive at tick 2,775. The test suite compares the two images
byte for byte.

### Horizon at 1:12

![Rain gives way to the coastline. A yellow sun is refracted by the last rings, then reflected by the sea.](images/horizon.webp)

*70.500 s, 71.100 s and 72.300 s. The pool first bends the image of the sea. Then the sea takes over.*

The first and last bars of Rain render the neighboring scenes into a
temporary image. As the coast emerges, the mix follows `u²(3 − 2u)`.
The refraction strength falls with the complementary weight, so the last
rings stop bending the horizon just in time for the cut.

[The ocean](../src/coast.s) needs waves all the way to the horizon.
It projects each row onto a plane and evaluates seven directional swells
there. Long waves perturb the coordinates of the short ones. Noise
breaks their regular spacing. The sky, three ridgelines, banded sun and
meteors are drawn first. The sea reads the completed sky through those
displaced coordinates. When a meteor crosses the sky it gets a reflection
for free. Near the horizon the reflected light dominates. Near the eye
more of the deep blue water shows through.

### Mercury at 1:24

![Three views of a continuous rippling chrome surface above a reflected checkerboard.](images/mercury.webp)

*85.000 s, 87.017 s and 92.400 s. The lobes merge wherever their fields overlap strongly enough.*

[Mercury](../src/mercury.s) uses twelve moving metaballs. For each
source with center `cᵢ` and radius `rᵢ`, let `dᵢ` be the distance from
the point `p` to that center. The visible surface is the level set

```text
F(p) = Σ (rᵢ / dᵢ)⁴ = 1
```

Nearby sources pull the surface out towards one another. A ray outside
the shape takes a conservative step of approximately
`0.374 × (F^(−1/4) − 1)`. The constant is slightly below the smallest
animated radius. For a single sphere of radius `r`, multiplying that
parenthesis by `r` gives exactly the distance to its surface.

The outward normal is proportional to `Σ rᵢ⁴(p − cᵢ) / dᵢ⁶`. Computing
it directly saves extra field evaluations for finite differences. It
reflects two amber strips, a cool overhead light and the floor. To see the
object reflected **in** the floor, the renderer mirrors the eye across
the plane at 1.61, puts it at 3.22 and traces the field again. Filtering
the two square waves of the checkerboard softens the distant tiles.

## Turning the Julia set into a galaxy

![A green and magenta Julia set separates into particles and spirals inward.](images/collapse.webp)

*106.200 s, 107.240 s and 107.670 s. Each point inherits the color of a real pixel from the fractal.*

[The three dives](../src/julia.s) each target a repelling fixed point of
a different quadratic map. A fixed point satisfies `z² + c = z`. Keeping
one in view gives the camera detail to chase as the field of view shrinks.
For each pixel start with its complex coordinate `z` and a derivative
`D = 1`. Both updates use the previous value of `z`.

```text
D_next = 2 z D
z_next = z² + c
```

The loop stops a lane at radius 8 and runs at most 194 iterations.
Normalizing `z × conjugate(D)` gives a direction for lighting the escape
contours. The derivative also estimates how thin a filament looks at
the current zoom. Nested logarithms smooth the coloring across integer
iteration boundaries.

In the last bar, `implode` takes a copy of the moving fractal, samples
every second row and column, then spins the 480 × 270 samples inward.
The 129,600 particles keep their original light. Using a copy matters.
Drawing back into the source would make later particles sample the
earlier trails.

![Fireworks over a glowing dot landscape, a galaxy turning edge-on and the returning chrome logo above a sine scroller.](images/coda.webp)

*112.030 s, 118.000 s and 126.700 s. The last shot brings the opening letters back together.*

[Ignition](../src/finale.s) starts with a rolling mesh of points. The
camera then rolls through a differentially rotating disk of 384 rings
with 512 points apiece. Four dense arms make its rotation easy to read.
[The fireworks](../src/shells.s) have their own small event list. For
normalized age `t`, a burst expands as `1 − (1 − t)³` and falls as
`t²`. The derivatives set the direction and length of the streaks.
Under the returning chrome logo, the greetings reuse the subtitle's
hand-drawn 5 × 7 alphabet. Each column of the scroller rides the sum of
two sine waves.

## Getting a frame onto the screen

A picture moves through three stages. They share a linear floating-point
buffer, so a hot pixel can still contribute its full brightness to nearby
pixels before the image is reduced to eight bits per channel.

1. **Render independent rows.** [The worker pool](../src/workers.s)
   lets the calling thread and up to five helpers claim strips with
   `lock xadd`, typically four rows at a time. A strip full of rays through
   the sponge can take much longer than empty sky. Workers that finish
   early take another strip. A semaphore barrier finishes each pass
   before another reads its output.
2. **Add particles in a fixed order.** Row kernels use eight 32-bit floats
   per AVX2 register. The `put8` macro interleaves separate R, G and B
   vectors into 16 bytes per pixel, with a fourth float for alignment.
   Sprites that may touch the same pixels accumulate serially. This avoids
   races and keeps the order of floating-point additions repeatable.
3. **Diffuse and pack.** [The final pass](../src/finish.s) averages 4 × 4
   blocks into a 240 × 135 image. Two Kawase-style blurs sample successively
   wider neighborhoods. The renderer keeps both, bilinearly upsamples them,
   adds them to the direct light and applies a vignette and the transition
   flash. For a positive channel value `L`, the display curve is roughly
   `clamp(269 × fade × (sqrt(L / (L + 0.75)) − 0.052), 0, 255)`.
   It compresses the brightest cores while preserving the fine spray around
   them. The last stores produce the same RGBA bytes for SDL and for capture.

## Try it yourself

Build from the repository root on x86-64 Linux with AVX2, FMA, GNU Make,
GNU binutils and the SDL2 development library. The [README](../README.md)
lists the controls and capture options. The demo has flashing light and
loud music. Use `-m` to watch silently.

```sh
make
./riptide -w -m -s 34200
./riptide -w -m -s 59000
./riptide -w -m -s 105500
```

Each command starts just before a handoff. For an experiment, set the
last three entries of `rebound` in [pool.s](../src/pool.s) to zero,
rebuild with `make` and look at the first centered drop. The following
rings change even though the timing and position of the drop are identical.
Restore the original coefficients for the release build.

To reproduce the figures, install FFmpeg with libwebp and run

```sh
make -f docs/figures.mk figures
```

[The figure program](figures.s) assembles the actual renderer with an
alternate entry point. It changes one input at a time or visualizes an
intermediate buffer. [The recipe](figures.mk) takes the remaining shots
from `riptide -v` and uses FFmpeg to scale, tile and encode the images.
Neither the figure program nor the illustrations are linked into RIPTIDE.

### How to check the whole show

```sh
make size
make check
make check-full
```

The quick suite checks invalid arguments, the audio length, the 2 fps
timeline, the pool seek and the final fade back to the opening black frame.
[The input test](../tests/controls.s) wraps only `SDL_PollEvent`, feeding
the real player pause, seek, fullscreen, restart and quit events on dummy
devices. The full check streams all 7,920 frames through a pipe and counts
**16,422,912,000 bytes** without saving a raw movie. This catches an early
exit or a stalled renderer. The side-by-side pictures above help check
what the bytes actually look like.
