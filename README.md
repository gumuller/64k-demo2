# RIPTIDE

A 64K demoscene intro written in **x86-64 assembly** for Linux.
Eleven movements in **2 minutes 12 seconds**, set to *Undercurrent*,
an original 160 BPM track. The 58,760-byte executable generates every
pixel and sound, including the type, textures and drum kit.

**Contains flashing lights, rapid zooms and loud music.**

<!-- repository -->
[![Chrome RIPTIDE logo, particle braid, black sun, ocean, Julia spiral and galaxy](docs/images/riptide.webp)](docs/MAKING-OF.md)

**[Download the Linux demo and source](release/riptide-linux-x86_64.tar.xz?raw=true)** ·
**[Read the illustrated making-of](docs/MAKING-OF.md)** ·
[Jump to the cue sheet](#cue-sheet)

Extract the download and open the resulting `riptide` directory.
If you cloned the repository, run [`make`](#build-and-check) first.

<!-- /repository -->
## Play

```sh
./riptide
./riptide -w
```

The first command starts fullscreen. The second runs in a resizable
window. The player needs AVX2, FMA, glibc and SDL2. It draws at 960 × 540
and scales to fit the display. Allow about 200 MiB of working memory
plus the SDL driver. The 64 KiB limit applies to the complete ELF on disk,
including its headers. The executable needs no asset files.

| Key | Action |
| --- | --- |
| Space | Pause or resume |
| ← / → | Previous or next movement |
| R | Restart |
| F or F11 | Switch between windowed and fullscreen |
| Esc or Q | Quit |

Use `-s` to start at a time in milliseconds, `-n` to stop after a number
of frames, and `-m` to mute. For the water sequence, try
`./riptide -w -s 60000`. If audio is unavailable the player follows a
high-resolution timer. Run `./riptide -h` for the option list.

## Cue sheet

| Start | Movement |
| ---: | --- |
| 0:00 | Transmission · chrome letters dissolve into a star tunnel |
| 0:12 | Swarm · 163,840 particles braid and change winding number |
| 0:24 | Black sun · a turbulent fire front, plasma loops and an eclipse |
| 0:36 | Recursion · fly through a four-level Menger sponge |
| 0:48 | Overdrive · eight mirrored sectors of a rotating inversion fractal |
| 1:00 | Rain · wave interference, reflected ripples and twin wakes |
| 1:12 | Horizon · a meteor shower over a striped sunrise and rolling sea |
| 1:24 | Mercury · twelve liquid lobes and a reflecting checkerboard |
| 1:36 | Orbit trap · three Julia dives collapse into 129,600 particles |
| 1:48 | Ignition · particle surf, fireworks and a 196,608-star spiral |
| 2:00 | Return · reassembly and a little sine scroller |

## Build and check

Use GNU Make, GNU binutils and the SDL2 development library. The linker
expects the usual x86-64 glibc loader at `/lib64/ld-linux-x86-64.so.2`.

```sh
make
make size
make check
make check-full
```

The build fails above 65,536 bytes. `make check` runs the timeline at
2 fps, checks the audio length, compares seeks against continuous renders,
and drives the keyboard handler with SDL dummy devices. `make check-full`
also renders all 7,920 frames at 60 fps and counts the bytes as they pass
through a pipe. These checks do not need a display, speakers or FFmpeg.

## Capture

The following optional targets write to `dist/`. The demo never reads
these files.

| Command | Output | Tools |
| --- | --- | --- |
| `make movie` | `riptide.mp4` at 60 fps with stereo audio | FFmpeg with libx264 and AAC, ffprobe |
| `make music` | `undercurrent.flac` at 48 kHz, stereo | FFmpeg |
| `make preview` | `riptide.png` with twelve stills | FFmpeg |
| `make release` | `riptide-linux-x86_64.tar.xz` with binary and source | GNU tar and xz |

For custom captures, `-v 60` writes raw RGBA frames to stdout and
`-a` writes interleaved stereo float32 little-endian samples. Both accept
`-s`. For example, to capture one PNG without opening a window, run

```sh
./riptide -s 35520 -v 60 -n 1 | ffmpeg -f rawvideo -pixel_format rgba -video_size 960x540 -i pipe:0 -frames:v 1 eclipse.png
```

## Inside

All demo code is GNU assembler in Intel syntax. Start at
[`src/riptide.s`](src/riptide.s). SDL2 handles the window, presentation,
audio device, timing, threads and semaphores. The CPU renders the full
image, including the ray marching, particles, glow and tone mapping.

* [`patterns.inc`](src/patterns.inc) holds the 88-bar score.
  [`score.s`](src/score.s) builds wavetables, synthesizes the voices and
  drums, then mixes the track with sidechain ducking, a stereo room and
  a dotted-eighth delay.
* [`stage.s`](src/stage.s) takes a sample index. A sixteenth is exactly
  4,500 samples. Camera and light envelopes read the same drum patterns
  as the synth. Offline capture uses integer frame times.
* [`pool.s`](src/pool.s) integrates a damped wave equation at 240 Hz.
  Its surface normals refract both adjacent scenes. The separate ocean
  in [`coast.s`](src/coast.s) reflects a freshly rendered sky.
* [`workers.s`](src/workers.s) distributes strips of pixels across up to
  six threads. [`finish.s`](src/finish.s) diffuses bright areas at two
  scales before mapping the floating-point image to 8-bit channels.
