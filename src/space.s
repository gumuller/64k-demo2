# A drifting, back-lit field of interstellar dust. Shared between several
# movements, with the camera, light level and star speed controlled separately.
.section .bss
dust_level: .skip 4
dust_dx:    .skip 4
dust_dy:    .skip 4
tilt:       .skip 4
star_dist:  .skip 4
star_speed: .skip 4
star_light: .skip 4
star_cos:   .skip 4
star_sin:   .skip 4
.section .rodata
.balign 16
twinkle:
    .float 0.39,0.64,1.3,0
    .float 1.65,0.63,0.31,0
    .float 0.58,1.04,1.36,0
    .float 0.82,0.72,1.33,0
.text
outer_space:
    movss xmm0,[beats]
    sf mulss,xmm0,7.8
    movss [dust_dx],xmm0
    sf mulss,xmm0,-0.636
    movss [dust_dy],xmm0
    sf mulss,xmm0,15
    lookup xmm0,xmm0
    sf mulss,xmm0,0.23
    sf addss,xmm0,0.27
    movss [tilt],xmm0
    mov edi,offset space_row
    jmp screen

space_row:
    raster
    vx ymm13,dust_dx
    vx ymm12,dust_dy
    vx ymm11,dust_level
    vx ymm10,tilt
.nebula:
    vaddps ymm1,ymm14,ymm13
    vaddps ymm2,ymm15,ymm12
    sample ymm0,ymm1,ymm2,ymm3,ymm4
    vf vmulps,ymm1,ymm14,2.4
    vf vmulps,ymm2,ymm15,2.4
    vf vfmadd231ps,ymm1,ymm0,120
    vf vfnmadd231ps,ymm2,ymm0,160
    vf vfmadd231ps,ymm1,ymm13,1.3
    vaddps ymm2,ymm2,ymm12
    sample ymm3,ymm1,ymm2,ymm4,ymm5
    vmovaps ymm1,ymm15
    vfmadd231ps ymm1,ymm14,ymm10
    vf vfmadd231ps,ymm1,ymm0,124
    vf vfmadd231ps,ymm1,ymm3,60
    vmulps ymm1,ymm1,ymm1
    vmulps ymm5,ymm14,ymm14
    vf vfmadd231ps,ymm1,ymm5,0.033
    vf vaddps,ymm1,ymm1,1800
    vrcpps ymm1,ymm1
    vf vmulps,ymm1,ymm1,2400
    vf vfnmadd231ps,ymm3,ymm0,0.56
    vf vaddps,ymm3,ymm3,0.84
    vmaxps ymm3,ymm3,[zeros]
    vmulps ymm3,ymm3,ymm3
    vmulps ymm1,ymm1,ymm3
    vmulps ymm1,ymm1,ymm11
    # Copper and electric blue scatter on opposite sides of the nebula.
    vf vmulps,ymm2,ymm14,0.0026
    vf vfmadd231ps,ymm2,ymm0,0.68
    vf vaddps,ymm2,ymm2,0.42
    sat ymm2,ymm2
    vsubps ymm0,ymm2,[ones]
    vmulps ymm0,ymm0,ymm0
    vmulps ymm3,ymm2,ymm2
    vf vaddps,ymm3,ymm3,0.084
    vf vmulps,ymm4,ymm0,0.62
    vf vaddps,ymm4,ymm4,0.115
    vf vmulps,ymm5,ymm0,1.62
    vf vaddps,ymm5,ymm5,0.49
    vmulps ymm3,ymm3,ymm1
    vmulps ymm4,ymm4,ymm1
    vmulps ymm5,ymm5,ymm1
    vf vaddps,ymm5,ymm5,0.0038
    put8 rsi,ymm3,ymm4,ymm5,ymm0,ymm1,ymm2,ymm6
    advance .nebula

# Seeded 3D star tunnel. Stars move in Z with perspective and camera roll.
# Bright ones leave short velocity trails, with a handful of point flares.
starfield:
    movss xmm0,[beats]
    sf mulss,xmm0,38
    lookup xmm1,xmm0,1024
    movss [star_cos],xmm1
    lookup xmm1,xmm0
    movss [star_sin],xmm1
    mov ebx,89491
    mov ebp,11264
.star:
    randf xmm8
    randf xmm9
    randf xmm10
    randf xmm11
    sf subss,xmm8,0.5
    sf subss,xmm9,0.5
    sf mulss,xmm8,821
    sf mulss,xmm9,541
    movaps xmm0,xmm8
    movaps xmm1,xmm9
    mulss xmm0,[star_cos]
    mulss xmm1,[star_sin]
    mulss xmm8,[star_sin]
    mulss xmm9,[star_cos]
    addss xmm9,xmm8
    subss xmm0,xmm1
    movaps xmm8,xmm0
    subss xmm10,[star_dist]
    roundss xmm0,xmm10,9
    subss xmm10,xmm0
    sf addss,xmm10,0.015
    sf movss,xmm15,1
    divss xmm15,xmm10
    mulss xmm8,xmm15
    mulss xmm9,xmm15
    movaps xmm13,xmm8
    movaps xmm14,xmm9
    sf addss,xmm8,480
    sf addss,xmm9,270
    cvttss2si eax,xmm8
    cmp eax,W
    jae .next_star
    cvttss2si eax,xmm9
    cmp eax,H
    jae .next_star
    mulss xmm11,xmm11
    mulss xmm11,xmm11
    sf addss,xmm11,0.034
    sf movss,xmm0,1.015
    subss xmm0,xmm10
    mulss xmm0,xmm11
    mulss xmm0,[star_light]
    vbroadcastss xmm12,xmm0
    mov eax,ebp
    and eax,3
    shl eax,4
    vmulps xmm12,xmm12,[twinkle+rax]
    test ebp,127
    jne 1f
    vmovaps xmm0,xmm8
    vmovaps xmm1,xmm9
    vmovaps xmm2,xmm12
    mov r8d,4
    call mote
1:  mulss xmm15,[star_speed]
    movaps xmm0,xmm15
    sf minss,xmm0,45
    cvtss2si ecx,xmm0
    inc ecx
    sf mulss,xmm13,-0.002
    sf mulss,xmm14,-0.002
.starlight:
    vmovaps xmm0,xmm8
    vmovaps xmm1,xmm9
    vmovaps xmm2,xmm12
    call speck
    addss xmm8,xmm13
    addss xmm9,xmm14
    sf movss,xmm0,0.86
    vbroadcastss xmm0,xmm0
    vmulps xmm12,xmm12,xmm0
    dec ecx
    jne .starlight
.next_star:
    dec ebp
    jne .star
    ret

titles:
    sub rsp,8
    value halo,0.092
    value dust_level,0.136
    call outer_space
    value star_light,3
    movss xmm0,[phase]
    sf mulss,xmm0,0.061
    movss xmm1,[phase]
    sf subss,xmm1,22
    maxss xmm1,[zeros]
    cmp dword ptr [part_num],0
    je 1f
    sf movss,xmm1,10
    subss xmm1,[phase]
    maxss xmm1,[zeros]
1:  movaps xmm2,xmm1
    mulss xmm2,xmm2
    sf mulss,xmm2,0.022
    addss xmm0,xmm2
    movss [star_dist],xmm0
    sf mulss,xmm1,1.2
    sf addss,xmm1,0.68
    movss [star_speed],xmm1
    call starfield
    call wordmark
    call shatter
    call scroll
    add rsp,8
    ret
