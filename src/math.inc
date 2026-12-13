# Constants in mergeable sections let us use immediate-looking floating point
# instructions and pay for a given bit pattern just once in the executable.
.macro sf op, d, v
    .pushsection .rodata.cst4,"aM",@progbits,4
    .balign 4
.Ls\@: .float \v
    .popsection
    \op \d, dword ptr [rip+.Ls\@]
.endm
.macro vf op, d, s, v
    .pushsection .rodata.cst32,"aM",@progbits,32
    .balign 32
.Lv\@:
    .rept 8
    .float \v
    .endr
    .popsection
    \op \d, \s, ymmword ptr [rip+.Lv\@]
.endm
.macro splat d, v
    sf vbroadcastss, \d, \v
.endm
.macro vx d,s
    vbroadcastss \d,dword ptr [rip+\s]
.endm
.macro absv d,s
    vandps \d,\s,[rip+absmask]
.endm
.macro sat d,s
    vmaxps \d, \s, [rip+zeros]
    vminps \d, \d, [rip+ones]
.endm
.macro frac d,s,tmp
    vroundps \tmp,\s,9
    vsubps \d,\s,\tmp
.endm
# Sine of an angle in turns, range reduction and corrected parabola.
# Arguments must be distinct except d may equal src.
.macro wave d,src,temp,a
    vroundps \temp,\src,8
    vsubps \d,\src,\temp
    absv \temp,\d
    vf vsubps, \temp,\temp,0.5
    vmulps \d,\d,\temp
    vf vmulps, \d,\d,-16.0
    absv \temp,\d
    splat \a,0.775
    vf vfmadd231ps, \a,\temp,0.225
    vmulps \d,\d,\a
.endm
# Store planar r,g,b vectors in the linear floating-point light buffer.
# The unused fourth lane follows B. All seven registers are destroyed.
.macro put8 ptr,r,g,b,t,u,v,w
    vunpcklps \t,\r,\g
    vunpckhps \u,\r,\g
    vunpcklps \v,\b,\b
    vunpckhps \w,\b,\b
    vshufps \r,\t,\v,0x44
    vshufps \g,\t,\v,0xee
    vshufps \b,\u,\w,0x44
    vshufps \v,\u,\w,0xee
    vperm2f128 \t,\r,\g,0x20
    vperm2f128 \u,\b,\v,0x20
    vperm2f128 \w,\r,\g,0x31
    vperm2f128 \b,\b,\v,0x31
    vmovaps [\ptr],\t
    vmovaps [\ptr+32],\u
    vmovaps [\ptr+64],\w
    vmovaps [\ptr+96],\b
.endm

.section .rodata
.balign 32
absmask:  .fill 8,4,0x7fffffff
signbit:  .fill 8,4,0x80000000
zeros:    .fill 8,4,0
ones:     .fill 8,4,0x3f800000
xstart:   .float -479.5,-478.5,-477.5,-476.5,-475.5,-474.5,-473.5,-472.5
fast_mxcsr: .long 0x9fc0
.text
.macro value label,val
    sf movss,xmm0,\val
    movss [rip+\label],xmm0
.endm
# A scalar sine or cosine in table units. Destroys eax.
.macro lookup dest,angle,off=0
    cvtss2si eax,\angle
    .if \off
        add eax,\off
    .endif
    and eax,4095
    movss \dest,[sine+rax*4]
.endm
# Coordinates for a full-width shader. x in ymm14, y in ymm15.
.macro raster
    imul eax,edi,W*16
    lea rsi,[hdr+rax]
    vcvtsi2ss xmm15,xmm15,edi
    vbroadcastss ymm15,xmm15
    vf vsubps,ymm15,ymm15,269.5
    vmovaps ymm14,[rip+xstart]
    mov ecx,W/8
.endm
.macro advance label
    vf vaddps,ymm14,ymm14,8
    add rsi,128
    dec ecx
    jnz \label
    ret
.endm
# Indexed load of a repeating 1024^2 texture. Preserve x and y.
.macro sample dest,x,y,a,b,tex=cloud
    vcvtps2dq \a,\x
    vcvtps2dq \b,\y
    vpand \a,\a,[rip+mask10]
    vpslld \b,\b,10
    vpand \b,\b,[rip+mask10y]
    vpor \a,\a,\b
    vpcmpeqd \b,\b,\b
    vgatherdps \dest,[\tex+\a*4],\b
.endm
.macro rotate2 x,y,c,s,t
    vmulps \t,\x,\c
    vfnmadd231ps \t,\y,\s
    vmulps \y,\y,\c
    vfmadd231ps \y,\x,\s
    vmovaps \x,\t
.endm
