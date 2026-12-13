# V. Inversion kaleidoscope. Eight mirrored sectors share a moving complex
# inversion. A thin circle of light is trapped after each reflection.
.section .bss
prism_x: .skip 4
prism_y: .skip 4
prism_c: .skip 4
prism_s: .skip 4
prism_k: .skip 4
prism_m: .skip 4
prism_a: .skip 4
prism_b: .skip 4
prism_r: .skip 4
prism_q: .skip 4
prism_h: .skip 4
.text
prism:
    movss xmm0,[phase]
    sf mulss,xmm0,111
    movss xmm1,[kick]
    sf mulss,xmm1,-0.00042
    sf addss,xmm1,0.00356
    lookup xmm2,xmm0,1024
    lookup xmm3,xmm0
    mulss xmm2,xmm1
    mulss xmm3,xmm1
    movss [prism_c],xmm2
    movss [prism_s],xmm3
    sf mulss,xmm0,-0.84
    lookup xmm1,xmm0,1024
    lookup xmm2,xmm0
    movss [prism_k],xmm1
    movss [prism_m],xmm2
    sf mulss,xmm0,0.62
    lookup xmm1,xmm0,1024
    lookup xmm2,xmm0
    sf mulss,xmm1,0.47
    sf addss,xmm1,0.56
    sf mulss,xmm2,0.68
    movss [prism_x],xmm1
    movss [prism_y],xmm2
    sf mulss,xmm0,1.37
    lookup xmm1,xmm0
    lookup xmm2,xmm0,1024
    sf mulss,xmm1,0.18
    sf addss,xmm1,1.14
    sf mulss,xmm2,0.27
    sf addss,xmm2,0.56
    movss [prism_a],xmm1
    movss [prism_b],xmm2
    movss xmm0,[snare]
    sf mulss,xmm0,0.054
    sf addss,xmm0,0.258
    movss [prism_r],xmm0
    movss xmm0,[phase]
    sf subss,xmm0,16
    andps xmm0,[absmask]
    sf mulss,xmm0,-0.28
    sf addss,xmm0,2.1
    maxss xmm0,[zeros]
    minss xmm0,[ones]
    movss [prism_q],xmm0
    movss xmm0,[phase]
    sf mulss,xmm0,215
    lookup xmm0,xmm0
    sf mulss,xmm0,0.5
    sf addss,xmm0,0.5
    movss [prism_h],xmm0
    value halo,0.19
    mov edi,offset prism_row
    jmp screen

prism_row:
    vmovaps ymm7,[ones]
    raster
    vx ymm13,prism_r
    vx ymm12,prism_a
    vx ymm11,prism_b
.prism_pix:
    vx ymm2,prism_c
    vx ymm3,prism_s
    vmovaps ymm0,ymm14
    vmovaps ymm1,ymm15
    rotate2 ymm0,ymm1,ymm2,ymm3,ymm4
    absv ymm0,ymm0
    absv ymm1,ymm1
    vmaxps ymm2,ymm0,ymm1
    vminps ymm1,ymm0,ymm1
    vmovaps ymm0,ymm2
    vx ymm2,prism_k
    vx ymm3,prism_m
    rotate2 ymm0,ymm1,ymm2,ymm3,ymm4
    vx ymm2,prism_x
    vx ymm3,prism_y
    vsubps ymm0,ymm0,ymm2
    vsubps ymm1,ymm1,ymm3
    vxorps ymm8,ymm8,ymm8
    vxorps ymm9,ymm9,ymm9
    vxorps ymm10,ymm10,ymm10
    splat ymm6,1.0
    mov edi,7
.invert:
    vmulps ymm2,ymm0,ymm0
    vfmadd231ps ymm2,ymm1,ymm1
    vf vmaxps,ymm3,ymm2,0.235
    vf vminps,ymm3,ymm3,2
    vdivps ymm3,ymm7,ymm3
    absv ymm0,ymm0
    absv ymm1,ymm1
    vfmsub213ps ymm0,ymm3,ymm12
    vfmsub213ps ymm1,ymm3,ymm11
    # Interpolate between circular and diamond-shaped orbit traps.
    absv ymm4,ymm0
    absv ymm5,ymm1
    vaddps ymm4,ymm4,ymm5
    vmulps ymm4,ymm4,ymm4
    vf vmulps,ymm4,ymm4,0.637
    vsubps ymm4,ymm4,ymm2
    vx ymm5,prism_q
    vfmadd231ps ymm2,ymm4,ymm5
    vsubps ymm2,ymm2,ymm13
    vmulps ymm2,ymm2,ymm2
    vf vaddps,ymm3,ymm2,0.00024
    vrcpps ymm3,ymm3
    vf vmulps,ymm3,ymm3,0.00019
    vmulps ymm3,ymm3,ymm6
    vaddps ymm8,ymm8,ymm3
    vf vaddps,ymm4,ymm2,0.008
    vrcpps ymm4,ymm4
    vf vmulps,ymm4,ymm4,0.00155
    vfmadd231ps ymm9,ymm6,ymm4
    vmulps ymm4,ymm0,ymm0
    vf vaddps,ymm4,ymm4,0.000048
    vrcpps ymm4,ymm4
    vf vmulps,ymm4,ymm4,0.000043
    vfmadd231ps ymm10,ymm6,ymm4
    vf vmulps,ymm6,ymm6,0.637
    dec edi
    jne .invert
    vmulps ymm3,ymm8,ymm8
    vmulps ymm9,ymm9,ymm9
    vmulps ymm10,ymm10,ymm10
    vf vmulps,ymm8,ymm8,0.124
    vf vfmadd231ps,ymm8,ymm3,1.53
    vf vmulps,ymm0,ymm8,2.8
    vf vfmadd231ps,ymm0,ymm9,0.41
    vf vfmadd231ps,ymm0,ymm10,0.081
    vmulps ymm1,ymm8,ymm8
    vf vmulps,ymm1,ymm1,0.94
    vf vfmadd231ps,ymm1,ymm10,0.52
    vf vmulps,ymm2,ymm10,3.8
    vf vfmadd231ps,ymm2,ymm9,1.76
    vf vfmadd231ps,ymm2,ymm8,0.036
    vx ymm3,prism_h
    vmulps ymm3,ymm3,ymm3
    vmovaps ymm4,ymm1
    vfmadd231ps ymm4,ymm3,ymm2
    vfmadd231ps ymm2,ymm3,ymm0
    vmovaps ymm1,ymm4
    put8 rsi,ymm0,ymm1,ymm2,ymm3,ymm4,ymm5,ymm6
    advance .prism_pix
