# IX. Dive into a repelling fixed point of z -> z^2 + c. Integrate the
# complex derivative alongside each orbit for lighting the escape contours.
.section .rodata
.balign 16
orbits:
    .float -0.54,0.525,-0.43234605948,0.28154781943
    .float -0.85,0.22,-0.55398868423,0.10436544685
    .float -0.72,0.35,-0.50030317357,0.17494696070
.section .bss
.balign 16
j_coeff: .skip 16
j_res:   .skip 4
j_pal:   .skip 4
zoom_c: .skip 4
zoom_s: .skip 4
j_off:  .skip 4
j_litx: .skip 4
j_lity: .skip 4
.text
julia:
    movss xmm0,[phase]
    xor eax,eax
    cmp dword ptr [at_part],BEAT*16
    jb 1f
    mov eax,16
    cmp dword ptr [at_part],BEAT*24
    jb 2f
    mov eax,32
    sf subss,xmm0,22
    sf mulss,xmm0,1.56
    jmp 1f
2:  sf subss,xmm0,12
    sf mulss,xmm0,2.4
1:  movaps xmm1,[orbits+rax]
    movaps [j_coeff],xmm1
    mov [j_pal],eax
    sf mulss,xmm0,-0.279
    movss [rsp-4],xmm0
    fld dword ptr [rsp-4]
    fld st(0)
    frndint
    fxch st(1)
    fsub st,st(1)
    f2xm1
    fld1
    faddp
    fscale
    fstp dword ptr [rsp-4]
    fstp st(0)
    movss xmm2,[rsp-4]
    movss xmm0,[kick]
    sf mulss,xmm0,-0.0002
    sf addss,xmm0,0.00365
    mulss xmm2,xmm0
    sf movss,xmm1,1.8
    divss xmm1,xmm2
    movss [j_res],xmm1
    movss xmm0,[phase]
    sf mulss,xmm0,128
    lookup xmm1,xmm0,1024
    mulss xmm1,xmm2
    movss [zoom_c],xmm1
    lookup xmm1,xmm0
    mulss xmm1,xmm2
    movss [zoom_s],xmm1
    sf mulss,xmm0,-1.34
    lookup xmm1,xmm0
    movss [j_lity],xmm1
    lookup xmm1,xmm0,1024
    movss [j_litx],xmm1
    movss xmm0,[phase]
    sf mulss,xmm0,0.086
    movss [j_off],xmm0
    value halo,0.183
    mov edi,offset julia_row
    sub rsp,8
    call screen
    cmp dword ptr [at_part],28*BEAT
    jb 1f
    call implode
1:  add rsp,8
    ret

# Approximate binary log by linear interpolation on the mantissa.
.macro log2v reg
    vpsubd \reg,\reg,[ones]
    vcvtdq2ps \reg,\reg
    vf vmulps,\reg,\reg,1.1920928955e-7
.endm
julia_row:
    raster
    sub rsp,64
    vmovups [rsp+32],ymm15
.julia8:
    vmovups [rsp],ymm14
    vf vaddps,ymm0,ymm14,92
    vf vsubps,ymm1,ymm15,37
    vx ymm2,zoom_c
    vx ymm3,zoom_s
    rotate2 ymm0,ymm1,ymm2,ymm3,ymm4
    vx ymm2,j_coeff+8
    vx ymm3,j_coeff+12
    vaddps ymm0,ymm0,ymm2
    vaddps ymm1,ymm1,ymm3
    vx ymm10,j_coeff
    vx ymm11,j_coeff+4
    vmovaps ymm2,[ones]
    vxorps ymm3,ymm3,ymm3
    vxorps ymm12,ymm12,ymm12
    splat ymm14,64
    mov edi,194
.orbit:
    vmulps ymm4,ymm0,ymm0
    vmulps ymm5,ymm1,ymm1
    vaddps ymm6,ymm4,ymm5
    vcmplt_oqps ymm13,ymm6,ymm14
    vmovmskps eax,ymm13
    test eax,eax
    je .paint
    vmulps ymm8,ymm0,ymm2
    vfnmadd231ps ymm8,ymm1,ymm3
    vmulps ymm9,ymm1,ymm2
    vfmadd231ps ymm9,ymm0,ymm3
    vaddps ymm8,ymm8,ymm8
    vaddps ymm9,ymm9,ymm9
    vsubps ymm4,ymm4,ymm5
    vaddps ymm4,ymm4,ymm10
    vmulps ymm5,ymm0,ymm1
    vaddps ymm5,ymm5,ymm5
    vaddps ymm5,ymm5,ymm11
    vblendvps ymm0,ymm0,ymm4,ymm13
    vblendvps ymm1,ymm1,ymm5,ymm13
    vblendvps ymm2,ymm2,ymm8,ymm13
    vblendvps ymm3,ymm3,ymm9,ymm13
    vandps ymm7,ymm13,[ones]
    vaddps ymm12,ymm12,ymm7
    dec edi
    jne .orbit
.paint:
    # Normalize z * conjugate(dz) for the contour normal.
    vmulps ymm4,ymm0,ymm2
    vfmadd231ps ymm4,ymm1,ymm3
    vmulps ymm5,ymm1,ymm2
    vfnmadd231ps ymm5,ymm0,ymm3
    vmulps ymm7,ymm4,ymm4
    vfmadd231ps ymm7,ymm5,ymm5
    vrsqrtps ymm7,ymm7
    vx ymm8,j_litx
    vx ymm9,j_lity
    vmulps ymm8,ymm8,ymm4
    vfmadd231ps ymm8,ymm9,ymm5
    vmulps ymm8,ymm8,ymm7
    vf vmulps,ymm8,ymm8,0.5
    vf vaddps,ymm8,ymm8,0.5
    sat ymm8,ymm8
    vandnps ymm8,ymm13,ymm8
    # Smooth sub-pixel filaments with the derivative distance estimate.
    vmulps ymm11,ymm6,ymm7
    vx ymm9,j_res
    vmulps ymm11,ymm11,ymm9
    # Continuous iteration coloring. Nested logs remove escape boundaries.
    vmaxps ymm6,ymm6,ymm14
    log2v ymm6
    vmulps ymm11,ymm11,ymm6
    vaddps ymm11,ymm11,[ones]
    vrcpps ymm11,ymm11
    vandnps ymm11,ymm13,ymm11
    log2v ymm6
    vsubps ymm12,ymm12,ymm6
    vf vmulps,ymm10,ymm12,0.209
    wave ymm10,ymm10,ymm1,ymm2
    vf vmulps,ymm10,ymm10,0.5
    vf vaddps,ymm10,ymm10,0.5
    vmulps ymm9,ymm10,ymm10
    vmulps ymm9,ymm9,ymm9
    vmulps ymm9,ymm9,ymm9
    vmulps ymm9,ymm9,ymm9
    vmulps ymm9,ymm9,ymm9
    vf vmulps,ymm10,ymm10,0.47
    vf vaddps,ymm10,ymm10,0.42
    vf vfmadd231ps,ymm10,ymm9,0.73
    vf vmulps,ymm0,ymm12,0.042
    vx ymm1,j_off
    vsubps ymm0,ymm0,ymm1
    wave ymm0,ymm0,ymm1,ymm2
    vf vmulps,ymm0,ymm0,0.5
    vf vaddps,ymm0,ymm0,0.5
    vsubps ymm1,ymm0,[ones]
    vmulps ymm1,ymm1,ymm1
    vmulps ymm0,ymm0,ymm0
    vmulps ymm2,ymm8,ymm8
    vmulps ymm3,ymm2,ymm2
    vmulps ymm4,ymm3,ymm3
    vmulps ymm4,ymm4,ymm4
    vmulps ymm4,ymm4,ymm4
    vf vmulps,ymm5,ymm0,1.29
    vf vaddps,ymm5,ymm5,0.018
    vmulps ymm5,ymm5,ymm3
    vf vfmadd231ps,ymm5,ymm4,0.62
    vf vmulps,ymm6,ymm1,0.18
    vf vfmadd231ps,ymm6,ymm0,0.148
    vf vaddps,ymm6,ymm6,0.041
    vmulps ymm6,ymm6,ymm2
    vf vfmadd231ps,ymm6,ymm4,0.37
    vf vmulps,ymm7,ymm1,1.24
    vf vaddps,ymm7,ymm7,0.035
    vmulps ymm7,ymm7,ymm2
    vf vfmadd231ps,ymm7,ymm4,0.21
    vmulps ymm5,ymm5,ymm10
    vmulps ymm6,ymm6,ymm10
    vmulps ymm7,ymm7,ymm10
    vf vfmadd231ps,ymm5,ymm11,0.293
    vf vfmadd231ps,ymm6,ymm11,0.098
    vf vfmadd231ps,ymm7,ymm11,0.014
    cmp dword ptr [j_pal],0
    je 1f
    cmp dword ptr [j_pal],16
    je 2f
    vmovaps ymm1,ymm6
    vmovaps ymm6,ymm5
    vmovaps ymm5,ymm7
    vmovaps ymm7,ymm1
    vf vfmadd231ps,ymm7,ymm6,0.575
    jmp 1f
2:  vmovaps ymm1,ymm6
    vmovaps ymm6,ymm7
    vmovaps ymm7,ymm5
    vmovaps ymm5,ymm1
    vf vfmadd231ps,ymm7,ymm6,0.17
1:  put8 rsi,ymm5,ymm6,ymm7,ymm0,ymm1,ymm2,ymm3
    vmovups ymm14,[rsp]
    vmovups ymm15,[rsp+32]
    vf vaddps,ymm14,ymm14,8
    add rsi,128
    dec ecx
    jne .julia8
    add rsp,64
    ret

# The final set comes apart into 480 x 270 particles, each carrying its
# own light from the animated fractal. The inner points orbit fastest.
# Work from a copy to keep drawing order independent of the worker count.
implode:
    sub rsp,8
    mov edi,offset below
    mov esi,offset hdr
    mov ecx,PIXELS*2
    rep movsq
    movss xmm0,[phase]
    movss [rsp],xmm0
    sf subss,xmm0,32
    movss [phase],xmm0
    call last_sky
    movss xmm0,[rsp]
    movss [phase],xmm0
    sf subss,xmm0,28
    sf mulss,xmm0,0.25
    movaps xmm8,xmm0
    mulss xmm8,xmm8
    movaps xmm1,xmm0
    sf mulss,xmm1,3.8
    minss xmm1,[ones]
    sf movss,xmm2,1
    subss xmm2,xmm1
    vbroadcastss ymm2,xmm2
    xor eax,eax
    cmp dword ptr [at_part],30*BEAT
    jae 2f
1:  vmovaps ymm3,[hdr+rax]
    vmovaps ymm4,[below+rax]
    vsubps ymm4,ymm4,ymm3
    vfmadd231ps ymm3,ymm4,ymm2
    vmovaps [hdr+rax],ymm3
    add eax,32
    cmp eax,PIXELS*16
    jb 1b
2:  vzeroupper
    sf movss,xmm9,1
    subss xmm9,xmm8
    movaps xmm12,xmm9
    sf mulss,xmm12,2.4
    sf addss,xmm12,0.17
    mulss xmm12,xmm1
    vbroadcastss xmm12,xmm12
    movaps xmm13,xmm8
    sf mulss,xmm13,0.46
    mov ebx,0x3370445
    mov r15d,offset below
    mov r12d,-H/2
.infall_row:
    cvtsi2ss xmm10,r12d
    vmulss xmm14,xmm10,xmm10
    mov r13d,-W/2
.infall:
    cvtsi2ss xmm11,r13d
    randf xmm4
    randf xmm5
    movaps xmm2,xmm14
    vfmadd231ss xmm2,xmm11,xmm11
    sf mulss,xmm2,-0.022
    sf addss,xmm2,6030
    sf mulss,xmm4,670
    addss xmm2,xmm4
    mulss xmm2,xmm8
    lookup xmm0,xmm2
    lookup xmm1,xmm2,1024
    sf subss,xmm5,0.30
    vfnmadd213ss xmm5,xmm13,[ones]
    mulss xmm5,xmm9
    vmulss xmm3,xmm11,xmm1
    vfnmadd231ss xmm3,xmm10,xmm0
    mulss xmm1,xmm10
    vfmadd231ss xmm1,xmm11,xmm0
    sf movss,xmm0,480
    vfmadd231ss xmm0,xmm3,xmm5
    mulss xmm1,xmm5
    sf addss,xmm1,270
    vmulps xmm2,xmm12,[r15]
    test ebx,0x1fc00
    jnz 1f
    mov r8d,4
    call mote
    jmp 2f
1:  call speck
2:  add r15d,32
    add r13d,2
    cmp r13d,W/2
    jl .infall
    add r15d,W*16
    add r12d,2
    cmp r12d,H/2
    jl .infall_row
    movaps xmm1,xmm8
    mulss xmm1,xmm1
    vbroadcastss xmm0,xmm1
    vmulps xmm10,xmm0,[edge_glint]
    sf mulss,xmm1,131
    sf addss,xmm1,6
    movaps xmm11,xmm1
    sf movss,xmm8,480
    sf movss,xmm9,270
    add rsp,8
    jmp glint
