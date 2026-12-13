# III. A black sun emerging through a column of turbulent, rising gas.
# Heat displaces two finer octaves. The corona and the floor feed the same
# emission function, leaving a sharp dark silhouette through the plasma.
.section .rodata
.balign 32
limb_mask:
    .irp i,0,2,4,6
        .fill 4,4,\i
        .fill 4,4,\i+1
    .endr
.section .bss
sun_x:     .skip 4
sun_y:     .skip 4
sun_r:     .skip 4
advection: .skip 4
heat:      .skip 4
.text
fire:
    sub rsp,8
    # Open a window onto the next shot during the last bar.
    cmp dword ptr [at_part],28*BEAT
    jb 1f
    movss xmm0,[phase]
    sf subss,xmm0,32
    movss [phase],xmm0
    call menger
    movss xmm0,[phase]
    sf addss,xmm0,32
    movss [phase],xmm0
1:
    movss xmm0,[phase]
    sf mulss,xmm0,114
    lookup xmm1,xmm0
    sf mulss,xmm1,53
    movss [sun_x],xmm1
    lookup xmm1,xmm0,1024
    sf mulss,xmm1,34
    sf subss,xmm1,50
    sf movss,xmm2,7
    subss xmm2,[phase]
    maxss xmm2,[zeros]
    mulss xmm2,xmm2
    sf mulss,xmm2,5.25
    addss xmm1,xmm2
    movss [sun_y],xmm1
    sf mulss,xmm0,1.43
    lookup xmm1,xmm0
    sf mulss,xmm1,23
    sf addss,xmm1,117
    movss xmm0,[kick]
    sf mulss,xmm0,9
    addss xmm1,xmm0
    movss xmm2,[riser]
    movaps xmm3,xmm2
    mulss xmm3,xmm3
    sf mulss,xmm3,188
    addss xmm1,xmm3
    sf mulss,xmm2,310
    addss xmm1,xmm2
    movss [sun_r],xmm1
    movss xmm1,[phase]
    sf mulss,xmm1,81
    movss [advection],xmm1
    movss xmm1,[snare]
    sf mulss,xmm1,0.135
    sf addss,xmm1,0.84
    movss [heat],xmm1
    mov edi,offset fire_row
    call screen
    call prominences
    call embers
    add rsp,8
    ret

fire_row:
    raster
    vx ymm13,advection
    vx ymm12,sun_y
    vsubps ymm12,ymm15,ymm12
    vmulps ymm12,ymm12,ymm12
.flame:
    vx ymm0,sun_x
    vsubps ymm0,ymm14,ymm0
    vfmadd213ps ymm0,ymm0,ymm12
    vsqrtps ymm0,ymm0
    vx ymm1,sun_r
    vsubps ymm0,ymm0,ymm1                 # signed distance from the limb
    vf vmulps,ymm1,ymm13,0.13
    vaddps ymm1,ymm1,ymm14
    vf vmulps,ymm2,ymm15,0.63
    vaddps ymm2,ymm2,ymm13
    sample ymm3,ymm1,ymm2,ymm4,ymm5
    vf vmulps,ymm1,ymm14,2
    vf vfmadd231ps,ymm1,ymm3,64
    vf vfnmadd231ps,ymm1,ymm13,0.20
    vf vmulps,ymm2,ymm15,1.04
    vf vfmadd231ps,ymm2,ymm13,1.53
    vf vfmadd231ps,ymm2,ymm3,31
    sample ymm4,ymm1,ymm2,ymm5,ymm6
    vf vmulps,ymm1,ymm14,3.8
    vf vfmadd231ps,ymm1,ymm4,57
    vf vfmadd231ps,ymm1,ymm3,80
    vf vmulps,ymm2,ymm15,2
    vf vfmadd231ps,ymm2,ymm13,2.88
    vf vfmadd231ps,ymm2,ymm3,70
    sample ymm5,ymm1,ymm2,ymm6,ymm7
    vf vmulps,ymm1,ymm3,0.72
    vf vfmadd231ps,ymm1,ymm4,0.48
    vf vfmadd231ps,ymm1,ymm5,0.27
    vf vmulps,ymm2,ymm15,0.0048
    vf vsubps,ymm2,ymm2,0.29
    vaddps ymm2,ymm2,ymm1                 # flame front
    vx ymm6,heat
    vf vfnmadd231ps,ymm6,ymm0,0.012
    vf vfmadd231ps,ymm6,ymm1,0.91
    vmaxps ymm2,ymm2,ymm6
    vmaxps ymm2,ymm2,[zeros]
    vf vaddps,ymm6,ymm0,0.5
    sat ymm6,ymm6
    vmulps ymm2,ymm2,ymm6
    vmulps ymm2,ymm2,ymm2
    # The limb is continuous even where the corona is cold.
    vmulps ymm7,ymm0,ymm0
    vf vaddps,ymm8,ymm7,2
    vrcpps ymm8,ymm8
    vf vfmadd231ps,ymm2,ymm8,10
    vf vaddps,ymm7,ymm7,970
    vrcpps ymm7,ymm7
    vmulps ymm7,ymm7,ymm6
    vf vfmadd231ps,ymm2,ymm7,130
    # A thin halo catches the shadowed side.
    vfmadd231ps ymm2,ymm8,ymm8
    vf vmulps,ymm3,ymm2,2.14
    vmulps ymm4,ymm2,ymm2
    vf vmulps,ymm4,ymm4,0.37
    vmulps ymm5,ymm2,ymm4
    vf vmulps,ymm5,ymm5,0.14
    # Smoke, and a cool blue-black umbra.
    vf vaddps,ymm1,ymm1,0.86
    vmulps ymm1,ymm1,ymm1
    vmulps ymm1,ymm1,ymm6
    vf vfmadd231ps,ymm3,ymm1,0.034
    vf vfmadd231ps,ymm4,ymm1,0.005
    vf vfmadd231ps,ymm5,ymm1,0.006
    vf vaddps,ymm5,ymm5,0.0024
    cmp dword ptr [at_part],28*BEAT
    jae .eclipse
    put8 rsi,ymm3,ymm4,ymm5,ymm6,ymm7,ymm8,ymm9
.next_flame:
    advance .flame
.eclipse:
    vf vmulps,ymm0,ymm0,-0.054
    sat ymm0,ymm0
    vx ymm1,riser
    vmulps ymm0,ymm0,ymm1
    vmovaps ymm1,[rsi]
    vmovaps ymm2,[rsi+32]
    vmovaps ymm10,[rsi+64]
    vmovaps ymm11,[rsi+96]
    put8 rsi,ymm3,ymm4,ymm5,ymm6,ymm7,ymm8,ymm9
    .set off,0
    .irp i,1,2,10,11
        vmovaps ymm3,[limb_mask+off]
        vpermps ymm3,ymm3,ymm0
        vfmadd213ps ymm\i,ymm3,[rsi+off]
        vmovaps [rsi+off],ymm\i
        .set off,off+32
    .endr
    jmp .next_flame

.section .rodata
.balign 16
ember_rgb: .float 2.8,0.418,0.037,0
limb_rgb:  .float 5.2,1.45,0.22,0
.text
embers:
    sf movss,xmm15,1
    subss xmm15,[riser]
    sf mulss,xmm15,1.45
    minss xmm15,[ones]
    mov ebx,7109
    mov ebp,5200
.ember:
    randf xmm8
    randf xmm9
    randf xmm10
    randf xmm11
    randf xmm12
    # Motions are parametric so that a skipped frame never stalls a spark.
    sf mulss,xmm8,1150
    sf subss,xmm8,95
    movaps xmm0,xmm10
    sf mulss,xmm0,0.223
    sf addss,xmm0,0.039
    mulss xmm0,[phase]
    addss xmm0,xmm9
    roundss xmm1,xmm0,9
    subss xmm0,xmm1
    sf movss,xmm9,1
    subss xmm9,xmm0
    sf mulss,xmm11,4096
    sf mulss,xmm0,3700
    addss xmm0,xmm11
    lookup xmm13,xmm0
    sf mulss,xmm13,52
    addss xmm8,xmm13
    lookup xmm13,xmm0,1024
    sf mulss,xmm13,0.47
    # Most of the cinders burn out on the way up.
    movaps xmm1,xmm9
    sf mulss,xmm9,612
    sf subss,xmm9,50
    sf addss,xmm1,0.062
    mulss xmm1,xmm1
    mulss xmm12,xmm12
    mulss xmm12,xmm12
    sf addss,xmm12,0.03
    mulss xmm12,xmm1
    mulss xmm12,xmm15
    vbroadcastss xmm12,xmm12
    vmulps xmm12,xmm12,[ember_rgb]
    test ebp,31
    jne .streak
    movaps xmm0,xmm8
    movaps xmm1,xmm9
    movaps xmm2,xmm12
    mov r8d,5
    call mote
.streak:
    movaps xmm0,xmm10
    mulss xmm0,xmm0
    sf mulss,xmm0,10
    cvtss2si ecx,xmm0
    inc ecx
1:  movaps xmm0,xmm8
    movaps xmm1,xmm9
    movaps xmm2,xmm12
    call speck
    addss xmm8,xmm13
    sf addss,xmm9,0.94
    sf movss,xmm0,0.86
    vbroadcastss xmm0,xmm0
    vmulps xmm12,xmm12,xmm0
    dec ecx
    jne 1b
    dec ebp
    jne .ember

    # A hot spot orbits along the eclipse.
    movss xmm0,[phase]
    sf mulss,xmm0,245
    lookup xmm8,xmm0,1024
    lookup xmm9,xmm0
    mulss xmm8,[sun_r]
    mulss xmm9,[sun_r]
    addss xmm8,[sun_x]
    addss xmm9,[sun_y]
    sf addss,xmm8,480
    sf addss,xmm9,270
    vmovaps xmm10,[limb_rgb]
    movss xmm11,[snare]
    sf mulss,xmm11,24
    sf addss,xmm11,12
    jmp glint

# Short-lived prominence loops. An ensemble of particles moves between
# two footpoints on the limb, with a different period on each field line.
.section .rodata
.balign 16
jet_color:  .float 2.4,0.61,0.104,0
eruptions:  # starting beat, angle in turns/4096, height, spread
    .short  1, 2385,129,41
    .short  3, 3997,186,32
    .short  6, 2369,127,30
    .short  9,  122,165,44
    .short 12, 1985,198,35
    .short 14, 3696,146,34
    .short 16, 2184,128,26
    .short 18, 4092,179,39
    .short 20, 2050,174,32
    .short 22, 4075,211,41
    .short 24, 2244,182,46
    .short 26,  186,152,34
eruptions_end:
.text
prominences:
    mov r15d,offset eruptions
.jet:
    movzx eax,word ptr [r15]
    cvtsi2ss xmm1,eax
    movss xmm0,[phase]
    subss xmm0,xmm1
    ucomiss xmm0,[zeros]
    jb .jet_done
    sf mulss,xmm0,0.226
    ucomiss xmm0,[ones]
    jae .next_jet
    movzx ebx,word ptr [r15+2]
    cvtsi2ss xmm1,ebx
    movaps xmm2,xmm0
    sf mulss,xmm2,-203
    addss xmm1,xmm2
    lookup xmm8,xmm1,1024
    lookup xmm9,xmm1
    movaps xmm12,xmm0
    sf mulss,xmm12,1.56
    sf mulss,xmm0,2048
    lookup xmm13,xmm0
    movzx eax,word ptr [r15+4]
    cvtsi2ss xmm10,eax
    mulss xmm10,xmm13
    movzx eax,word ptr [r15+6]
    cvtsi2ss xmm11,eax
    mulss xmm11,xmm13
    movss xmm0,[snare]
    sf mulss,xmm0,0.22
    sf addss,xmm0,0.17
    mulss xmm0,xmm13
    vbroadcastss xmm14,xmm0
    mulps xmm14,[jet_color]
    movaps xmm15,xmm12
    sf mulss,xmm15,4220
    mov ebp,7024
.plasma:
    randf xmm0
    randf xmm1
    randf xmm2
    randf xmm3
    sf mulss,xmm3,0.35
    sf addss,xmm3,0.81
    vfmadd231ss xmm0,xmm12,xmm3
    roundss xmm3,xmm0,9
    subss xmm0,xmm3
    sf mulss,xmm0,2
    sf subss,xmm0,1
    movaps xmm4,xmm0
    sf mulss,xmm4,1024
    lookup xmm4,xmm4,1024
    movaps xmm6,xmm0
    sf mulss,xmm6,1840
    lookup xmm6,xmm6
    # Project a bundle of bent, pulsating arches into the local frame.
    movaps xmm3,xmm0
    sf mulss,xmm3,7440
    addss xmm3,xmm15
    lookup xmm3,xmm3
    sf mulss,xmm3,4
    mulss xmm1,xmm1
    mulss xmm1,xmm1
    movaps xmm5,xmm1
    sf mulss,xmm5,-0.64
    sf addss,xmm5,0.94
    movaps xmm7,xmm6
    sf mulss,xmm7,0.218
    addss xmm5,xmm7
    mulss xmm5,xmm10
    addss xmm5,xmm3
    mulss xmm5,xmm4
    mulss xmm4,xmm5
    sf mulss,xmm4,-0.465
    sf mulss,xmm6,1.58
    vfmadd231ss xmm4,xmm6,xmm11
    addss xmm5,[sun_r]
    sf subss,xmm5,4
    sf mulss,xmm1,61
    sf addss,xmm1,12
    sf subss,xmm2,0.5
    vfmadd231ss xmm4,xmm1,xmm2
    addss xmm4,xmm3
    vmulss xmm0,xmm5,xmm8
    vfnmadd231ss xmm0,xmm4,xmm9
    vmulss xmm1,xmm5,xmm9
    vfmadd231ss xmm1,xmm4,xmm8
    addss xmm0,[sun_x]
    addss xmm1,[sun_y]
    sf addss,xmm0,480
    sf addss,xmm1,270
    movaps xmm2,xmm14
    test ebx,0x7f00
    jne 1f
    mov r8d,4
    call mote
    jmp 2f
1:  call speck
2:  dec ebp
    jne .plasma
.next_jet:
    add r15d,8
    cmp r15d,offset eruptions_end
    jb .jet
.jet_done:
    ret
