# VII. A synthwave dawn. Three procedural ridgelines sit against a striped
# sun. The finished sky doubles as the reflection map for the sea.
.equ HORIZON,286
.section .bss
.balign 64
ridge0:     .skip W*4
ridge1:     .skip W*4
ridge2:     .skip W*4
altitude:   .skip 4
travel:     .skip 4
sunset_dx:  .skip 4
sunset_r:   .skip 4
tide:       .skip 4
.text
coast:
    sub rsp,8
    movss xmm0,[phase]
    sf mulss,xmm0,81
    sf subss,xmm0,1310
    lookup xmm1,xmm0
    sf mulss,xmm1,87
    movss [sunset_dx],xmm1
    movss xmm1,[phase]
    sf mulss,xmm1,3.1
    sf addss,xmm1,37
    movss [altitude],xmm1
    movss xmm1,[phase]
    sf mulss,xmm1,7.7
    movss [travel],xmm1
    sf mulss,xmm1,3.2
    movss [tide],xmm1
    movss xmm1,[kick]
    sf mulss,xmm1,3.4
    sf addss,xmm1,101
    movss [sunset_r],xmm1
    value halo,0.158
    # Distinct parallax as we travel parallel to the distant shore.
    vmovaps ymm14,[xstart]
    vx ymm15,travel
    vx ymm13,sunset_dx
    xor eax,eax
1:  vsubps ymm7,ymm14,ymm13
    absv ymm7,ymm7
    vf vmulps,ymm7,ymm7,0.172
    vf vaddps,ymm7,ymm7,29
    vsubps ymm0,ymm14,ymm15
    splat ymm1,131
    sample ymm2,ymm0,ymm1,ymm3,ymm4
    vf vaddps,ymm2,ymm2,1.05
    vmulps ymm2,ymm2,ymm7
    vmovaps [ridge0+rax],ymm2
    vf vfnmadd231ps,ymm0,ymm15,0.5
    splat ymm1,648
    sample ymm2,ymm0,ymm1,ymm3,ymm4
    vf vaddps,ymm2,ymm2,0.89
    vmulps ymm2,ymm2,ymm7
    vf vsubps,ymm2,ymm2,12
    vmovaps [ridge1+rax],ymm2
    vf vfnmadd231ps,ymm0,ymm15,0.79
    splat ymm1,394
    sample ymm2,ymm0,ymm1,ymm3,ymm4
    vf vaddps,ymm2,ymm2,0.66
    vmulps ymm2,ymm2,ymm7
    vf vsubps,ymm2,ymm2,21
    vmovaps [ridge2+rax],ymm2
    vf vaddps,ymm14,ymm14,8
    add eax,32
    cmp eax,W*4
    jne 1b
    mov edi,offset sky_row
    mov esi,HORIZON
    mov edx,4
    call parallel
    # Streaks belong to the sky, so they also show up on the water.
    call perseids
    mov edi,offset sea_row
    mov esi,H-HORIZON
    mov edx,4
    call parallel
    movss xmm0,[phase]
    sf ucomiss,xmm0,30.5
    jb 1f
    call flyback
1:
    add rsp,8
    ret

.section .rodata
.balign 16
meteor_colors:
    .float 1.48,1.66,3.8,0
    .float 3.64,1.26,0.64,0
    .float 1.53,0.68,1.84,0
    .float 0.28,1.43,2.4,0
# Start in beats, initial position, travel in x, intensity in percent.
shower:
    .short  1, 980,-39,508,109
    .short  3, 531,-48,381, 27
    .short  8, 644,-45,510, 68
    .short 13,1022,-11,557, 89
    .short 15, 830,-52,372, 33
    .short 16, 440,-50,478,116
    .short 19, 713,-30,422, 16
    .short 20,1075,-34,581,151
    .short 21, 526,-21,423, 55
    .short 23, 971,-65,366, 34
    .short 24, 737,-32,510, 89
    .short 25, 389,-25,326, 38
    .short 26,1141,-61,677, 95
    .short 26, 890,-34,508, 30
    .short 27, 381,-41,347,122
    .short 27, 742,-50,549, 35
    .short 28, 985,-63,549, 51
    .short 28,1101,-27,610,204
    .short 28, 430,-64,380, 46
    .short 29, 814,-28,454, 48
    .short 29, 542,-47,439, 66
    .short 30, 772,-53,533,140
shower_end:
.text
perseids:
    mov r15d,offset shower
    xor ebp,ebp
.meteor:
    movzx eax,word ptr [r15]
    cvtsi2ss xmm1,eax
    movss xmm0,[phase]
    subss xmm0,xmm1
    ucomiss xmm0,[zeros]
    jb .after_shower
    sf mulss,xmm0,0.25
    ucomiss xmm0,[ones]
    jae .next_meteor
    movzx eax,word ptr [r15+2]
    cvtsi2ss xmm8,eax
    movsx eax,word ptr [r15+4]
    cvtsi2ss xmm9,eax
    movzx eax,word ptr [r15+6]
    cvtsi2ss xmm10,eax
    vfnmadd231ss xmm8,xmm10,xmm0
    movaps xmm11,xmm10
    sf mulss,xmm11,0.322
    vfmadd231ss xmm9,xmm11,xmm0
    sf mulss,xmm10,0.00155
    sf mulss,xmm11,0.00155
    sf movss,xmm1,1
    subss xmm1,xmm0
    mulss xmm0,xmm1
    mulss xmm0,xmm0
    movzx eax,word ptr [r15+8]
    cvtsi2ss xmm1,eax
    mulss xmm0,xmm1
    sf mulss,xmm0,0.16
    vbroadcastss xmm12,xmm0
    mulps xmm12,[meteor_colors+rbp]
    call above_ridges
    jbe .tail_only
    movaps xmm2,xmm12
    movaps xmm0,xmm8
    movaps xmm1,xmm9
    mov r8d,4
    call mote
    sf movss,xmm13,0.063
    vbroadcastss xmm13,xmm13
    vmulps xmm2,xmm12,xmm13
    movaps xmm0,xmm8
    movaps xmm1,xmm9
    mov r8d,13
    call mote
.tail_only:
    sf movss,xmm13,0.973
    vbroadcastss xmm13,xmm13
    mov ecx,197
.meteor_trail:
    call above_ridges
    jbe 1f
    movaps xmm0,xmm8
    movaps xmm1,xmm9
    movaps xmm2,xmm12
    call speck
1:
    addss xmm8,xmm10
    subss xmm9,xmm11
    mulps xmm12,xmm13
    dec ecx
    jne .meteor_trail
.next_meteor:
    add ebp,16
    and ebp,63
    add r15d,10
    cmp r15d,offset shower_end
    jb .meteor
.after_shower:
    ret

above_ridges:
    cvttss2si eax,xmm8
    cmp eax,W
    jb 1f
    xor eax,eax
    ret
1:  movss xmm0,[ridge0+rax*4]
    maxss xmm0,[ridge1+rax*4]
    maxss xmm0,[ridge2+rax*4]
    sf movss,xmm1,286
    subss xmm1,xmm9
    ucomiss xmm1,xmm0
    ret

# Close the vertical raster on the last snare roll. A little persistence
# leaves a scan line which then contracts horizontally on the pickup.
.section .rodata
.balign 32
phosphor: .float 2.87,0.86,1.26,0,2.87,0.86,1.26,0
.section .bss
collapse: .skip 4
burn:     .skip 4
span:     .skip 4
.text
flyback:
    sf subss,xmm0,30.5
    minss xmm0,[ones]
    movaps xmm1,xmm0
    sf mulss,xmm1,-2
    sf addss,xmm1,3
    mulss xmm0,xmm0
    mulss xmm0,xmm1
    sf movss,xmm1,1
    subss xmm1,xmm0
    sf maxss,xmm1,0.001
    sf movss,xmm2,1
    divss xmm2,xmm1
    movss [collapse],xmm2
    mulss xmm0,xmm0
    mulss xmm0,xmm0
    movss [burn],xmm0
    sf movss,xmm0,32
    subss xmm0,[phase]
    sf mulss,xmm0,2
    minss xmm0,[ones]
    mulss xmm0,xmm0
    sf mulss,xmm0,547
    sf addss,xmm0,29
    movss [span],xmm0
    mov edi,offset below
    mov esi,offset hdr
    mov ecx,PIXELS*2
    rep movsq
    mov edi,offset compress_row
    jmp screen

compress_row:
    imul eax,edi,W*16
    lea rsi,[hdr+rax]
    vcvtsi2ss xmm0,xmm0,edi
    sf subss,xmm0,269.5
    vmulss xmm1,xmm0,xmm0
    vmulss xmm0,xmm0,[collapse]
    sf addss,xmm0,269.5
    vroundss xmm2,xmm0,xmm0,9
    vsubss xmm4,xmm0,xmm2
    vbroadcastss ymm4,xmm4
    vcvttss2si eax,xmm2
    vxorps ymm5,ymm5,ymm5
    cmp eax,H-1
    jb 1f
    xor eax,eax
    jmp 2f
1:  vx ymm5,burn
    vf vmulps,ymm5,ymm5,2
    vaddps ymm5,ymm5,[ones]
2:  imul eax,eax,W*16
    lea rdi,[below+rax]
    sf movss,xmm0,1.01
    vaddss xmm0,xmm0,xmm1
    vrcpss xmm0,xmm0,xmm0
    sf mulss,xmm0,4.7
    sf addss,xmm1,180
    vrcpss xmm1,xmm1,xmm1
    sf mulss,xmm1,22
    vaddss xmm0,xmm0,xmm1
    vmulss xmm0,xmm0,[burn]
    vbroadcastss ymm6,xmm0
    vmulps ymm6,ymm6,[phosphor]
    vx ymm7,span
    splat ymm8,-479
    mov ecx,W/2
3:  vmovaps ymm0,[rdi]
    vmovaps ymm1,[rdi+W*16]
    vsubps ymm1,ymm1,ymm0
    vfmadd231ps ymm0,ymm1,ymm4
    vmulps ymm0,ymm0,ymm5
    absv ymm1,ymm8
    vsubps ymm1,ymm7,ymm1
    vf vmulps,ymm1,ymm1,0.015625
    sat ymm1,ymm1
    vmulps ymm1,ymm1,ymm1
    vfmadd231ps ymm0,ymm6,ymm1
    vmovaps [rsi],ymm0
    vf vaddps,ymm8,ymm8,2
    add rsi,32
    add rdi,32
    dec ecx
    jne 3b
    ret

.macro ridge src,r,g,b
    vmovaps ymm0,[\src+rdx]
    vsubps ymm0,ymm0,ymm15
    vf vaddps,ymm0,ymm0,0.5
    sat ymm0,ymm0
    vf vmulps,ymm1,ymm6,\r
    vsubps ymm1,ymm1,ymm8
    vfmadd231ps ymm8,ymm0,ymm1
    vf vmulps,ymm1,ymm6,\g
    vsubps ymm1,ymm1,ymm9
    vfmadd231ps ymm9,ymm0,ymm1
    vf vmulps,ymm1,ymm6,\b
    vsubps ymm1,ymm1,ymm10
    vfmadd231ps ymm10,ymm0,ymm1
.endm
sky_row:
    raster
    mov eax,HORIZON
    sub eax,edi
    vcvtsi2ss xmm15,xmm15,eax
    vbroadcastss ymm15,xmm15
    vx ymm13,sunset_dx
    vx ymm12,altitude
    vsubps ymm12,ymm12,ymm15
    vf vmulps,ymm11,ymm15,-0.00345
    vf vaddps,ymm11,ymm11,1
    xor edx,edx
.sky:
    # Thin swept clouds, high-altitude starlight.
    vx ymm0,travel
    vaddps ymm0,ymm0,ymm14
    vf vmulps,ymm1,ymm15,4.35
    sample ymm2,ymm0,ymm1,ymm3,ymm4
    vf vmulps,ymm2,ymm2,0.67
    vf vaddps,ymm2,ymm2,0.89
    vmulps ymm2,ymm2,ymm2
    vmulps ymm3,ymm11,ymm11
    vmulps ymm3,ymm3,ymm11
    vmulps ymm3,ymm3,ymm2
    vf vmulps,ymm8,ymm3,1.33
    vf vaddps,ymm8,ymm8,0.005
    vmulps ymm9,ymm3,ymm3
    vf vmulps,ymm9,ymm9,0.127
    vf vaddps,ymm9,ymm9,0.009
    vf vmulps,ymm10,ymm2,0.037
    vf vfmadd231ps,ymm10,ymm11,0.173
    vf vaddps,ymm10,ymm10,0.061
    imul eax,edi,3840
    add eax,edx
    and eax,0xfffe0
    vmovups ymm4,[lattice+rax]
    vf vsubps,ymm4,ymm4,0.994
    vmaxps ymm4,ymm4,[zeros]
    vf vmulps,ymm4,ymm4,64
    vaddps ymm8,ymm8,ymm4
    vaddps ymm9,ymm9,ymm4
    vaddps ymm10,ymm10,ymm4
    # Atmospheric scatter and solar disk.
    vsubps ymm0,ymm14,ymm13
    vmulps ymm0,ymm0,ymm0
    vfmadd231ps ymm0,ymm12,ymm12
    vf vaddps,ymm1,ymm0,14000
    vrcpps ymm1,ymm1
    vf vmulps,ymm1,ymm1,21000
    vmulps ymm1,ymm1,ymm1
    vf vfmadd231ps,ymm8,ymm1,0.61
    vf vfmadd231ps,ymm9,ymm1,0.073
    vx ymm3,sunset_r
    vsqrtps ymm0,ymm0
    vsubps ymm0,ymm3,ymm0
    sat ymm0,ymm0
    vf vmulps,ymm2,ymm12,0.069
    frac ymm2,ymm2,ymm4
    vf vfnmadd231ps,ymm2,ymm12,0.0048
    vf vsubps,ymm2,ymm2,0.082
    vf vmulps,ymm2,ymm2,18
    sat ymm2,ymm2
    vmulps ymm0,ymm0,ymm2
    vf vmulps,ymm2,ymm12,-0.0047
    vf vaddps,ymm2,ymm2,0.54
    vmulps ymm2,ymm2,ymm2
    vfnmadd231ps ymm8,ymm8,ymm0
    vfnmadd231ps ymm9,ymm9,ymm0
    vfnmadd231ps ymm10,ymm10,ymm0
    vf vfmadd231ps,ymm8,ymm0,7
    vf vfmadd231ps,ymm9,ymm0,0.016
    vf vfmadd231ps,ymm10,ymm0,0.028
    vmulps ymm3,ymm0,ymm2
    vf vfmadd231ps,ymm9,ymm3,3.5
    vmulps ymm3,ymm3,ymm2
    vf vfmadd231ps,ymm10,ymm3,0.31
    # Three rows of ridges, more desaturated in the distance.
    vf vmulps,ymm6,ymm15,-0.0061
    vf vaddps,ymm6,ymm6,1.15
    vf vmaxps,ymm6,ymm6,0.18
    vf vfmadd231ps,ymm6,ymm1,0.29
    ridge ridge0,0.286,0.023,0.13
    ridge ridge1,0.052,0.007,0.084
    ridge ridge2,0.006,0.004,0.033
    # A thin band of warm mist on the waterline.
    vmulps ymm4,ymm15,ymm15
    vf vaddps,ymm4,ymm4,117
    vrcpps ymm4,ymm4
    vf vfmadd231ps,ymm8,ymm4,41
    vf vfmadd231ps,ymm9,ymm4,6
    put8 rsi,ymm8,ymm9,ymm10,ymm0,ymm1,ymm2,ymm3
    add edx,32
    advance .sky

# A packet of directional swells. The along-wind and cross-wind slopes
# share a phase. High-frequency waves have smaller amplitudes.
.macro swell x,z,speed,ax,az
    vf vmulps,ymm2,ymm0,\x
    vf vfmadd231ps,ymm2,ymm1,\z
    vf vfmadd231ps,ymm2,ymm11,\speed
    wave ymm2,ymm2,ymm3,ymm4
    vf vfmadd231ps,ymm6,ymm2,\ax
    vf vfmadd231ps,ymm7,ymm2,\az
.endm
sea_row:
    add edi,HORIZON
    raster
    sub edi,HORIZON-1
    vcvtsi2ss xmm15,xmm15,edi
    vbroadcastss ymm15,xmm15
    vf vaddps,ymm13,ymm15,61
    vmovaps ymm1,[ones]
    vdivps ymm13,ymm1,ymm13
    vf vmulps,ymm12,ymm13,469
    vx ymm11,phase
.sea:
    vmulps ymm0,ymm14,ymm13
    vmovaps ymm1,ymm12
    # A slow swell perturbs both the direction and depth of the shorter waves.
    vf vmulps,ymm2,ymm0,164
    vf vfmadd231ps,ymm2,ymm11,6
    vf vmulps,ymm3,ymm1,213
    vf vfmadd231ps,ymm3,ymm11,18
    sample ymm6,ymm2,ymm3,ymm4,ymm5
    vf vfmadd231ps,ymm0,ymm6,0.041
    vf vfmadd231ps,ymm1,ymm6,0.024
    vf vmulps,ymm7,ymm6,17
    vf vmulps,ymm6,ymm6,7
    swell 0.645,2.25,0.135,10.1,34
    swell -1.05,3.37,0.175,-8.7,29
    swell 1.69,5.51,-0.23,7.3,25
    # The long waves displace the short ones.
    vf vfmadd231ps,ymm1,ymm7,0.00029
    vf vfmadd231ps,ymm0,ymm6,0.0014
    swell -2.94,8.35,0.30,-6.9,19
    swell 3.85,9.95,0.369,5.4,14
    swell -7.3,14.4,-0.43,-6.2,12
    swell 8.9,20.72,0.532,4.6,11
    # Capillary ripples dephase the regular swells.
    vf vmulps,ymm0,ymm0,337
    vf vfmadd231ps,ymm0,ymm11,14
    vf vmulps,ymm1,ymm1,643
    vf vfmadd231ps,ymm1,ymm11,37
    sample ymm2,ymm0,ymm1,ymm3,ymm4
    vf vfmadd231ps,ymm7,ymm2,34
    vf vfmadd231ps,ymm6,ymm2,23
    vf vmulps,ymm3,ymm15,0.00473
    vf vaddps,ymm3,ymm3,0.094
    vmulps ymm6,ymm6,ymm3
    vmulps ymm7,ymm7,ymm3
    vf vmulps,ymm4,ymm14,0.00195
    vfmadd231ps ymm7,ymm6,ymm4
    vf vfmadd231ps,ymm6,ymm7,0.141
    # Reflected sky coordinates. Clamp to the available field of view.
    vmovaps ymm0,ymm14
    vf vfmadd231ps,ymm0,ymm6,2.1
    vf vaddps,ymm0,ymm0,479.5
    vmaxps ymm0,ymm0,[zeros]
    vf vminps,ymm0,ymm0,959
    vmovaps ymm1,ymm15
    vf vfmadd231ps,ymm1,ymm7,1.09
    absv ymm1,ymm1
    splat ymm3,285
    vsubps ymm1,ymm3,ymm1
    vmaxps ymm1,ymm1,[zeros]
    vroundps ymm1,ymm1,8
    vf vfmadd231ps,ymm0,ymm1,960
    vcvtps2dq ymm0,ymm0
    vpslld ymm0,ymm0,2
    vpcmpeqd ymm1,ymm1,ymm1
    vgatherdps ymm8,[hdr+ymm0*4],ymm1
    vpcmpeqd ymm1,ymm1,ymm1
    vgatherdps ymm9,[hdr+ymm0*4+4],ymm1
    vpcmpeqd ymm1,ymm1,ymm1
    vgatherdps ymm10,[hdr+ymm0*4+8],ymm1
    # Fresnel reflection and a cobalt tint in the deep water.
    vf vmulps,ymm3,ymm15,-0.00309
    vf vaddps,ymm3,ymm3,0.92
    vmulps ymm3,ymm3,ymm3
    vmulps ymm8,ymm8,ymm3
    vmulps ymm9,ymm9,ymm3
    vmulps ymm10,ymm10,ymm3
    vf vaddps,ymm9,ymm9,0.008
    vf vaddps,ymm10,ymm10,0.038
    vf vaddps,ymm2,ymm2,0.93
    vmulps ymm2,ymm2,ymm2
    vf vfmadd231ps,ymm10,ymm2,0.024
    vf vfmadd231ps,ymm9,ymm2,0.003
    put8 rsi,ymm8,ymm9,ymm10,ymm0,ymm1,ymm2,ymm3
    advance .sea
