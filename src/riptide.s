# RIPTIDE :: a 64 KiB Linux intro
# GNU as, x86-64 in Intel syntax. One assembly unit, no external assets.
.intel_syntax noprefix
.equ W,            960
.equ H,            540
.equ RATE,         48000
.equ STEP,         4500                 # one sixteenth at 160 BPM
.equ BEAT,         STEP*4
.equ BAR,          BEAT*4
.equ PART,         BAR*8
.equ PARTS,        11
.equ LENGTH,       PARTS*PART
.equ THREADS,      6                    # including the calling thread
.equ PIXELS,       W*H

.include "math.inc"
.include "player.s"
.include "workers.s"
.include "score.s"
.include "stage.s"
.include "noise.s"
.include "sparks.s"
.include "space.s"
.include "logo.s"
.include "swarm.s"
.include "fire.s"
.include "menger.s"
.include "prism.s"
.include "pool.s"
.include "coast.s"
.include "mercury.s"
.include "julia.s"
.include "finale.s"
.include "shells.s"
.include "finish.s"
.section .note.GNU-stack,"",@progbits
