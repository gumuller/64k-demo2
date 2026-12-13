# X. A point-sampled, rolling wave field followed by a collapsing galaxy.
.section .bss
.balign 64
wave_c:      .skip 4
wave_s:      .skip 4
wave_amp:    .skip 4
wave_tick:   .skip 4
wave_beat:   .skip 4
wave_shift:  .skip 4
.section .rodata
.balign 16
surf_dark:   .float 0.024,0.026,0.41,0
surf_warm:   .float 1.8,0.031,0.35,0
surf_white:  .float 0.168,1.22,1.53,0
.text
finale:
    sub rsp,8
    call last_sky
    cmp dword ptr [at_part],BEAT*16
    jae 1f
    call surf
    jmp 2f
1:  call vortex
2:  add rsp,8
    ret

last_sky:
    sub rsp,8
    value dust_level,0.027
    call outer_space
    value star_speed,0.5
    value star_light,0.74
    movss xmm0,[phase]
    sf mulss,xmm0,0.067
    movss [star_dist],xmm0
    call starfield
    add rsp,8
    ret

surf:
    movss xmm0,[phase]
    sf mulss,xmm0,197
    lookup xmm1,xmm0
    sf mulss,xmm1,179
    lookup xmm2,xmm1,1024
    movss [wave_c],xmm2
    lookup xmm2,xmm1
    movss [wave_s],xmm2
    sf mulss,xmm0,1.93
    cvtss2si eax,xmm0
    mov [wave_tick],eax
    movss xmm0,[phase]
    sf mulss,xmm0,2048
    cvtss2si eax,xmm0
    mov [wave_beat],eax
    movss xmm0,[kick]
    sf mulss,xmm0,0.246
    sf addss,xmm0,1
    movss [wave_amp],xmm0
    movss xmm0,[phase]
    sf mulss,xmm0,16
    roundss xmm1,xmm0,9
    subss xmm0,xmm1
    sf mulss,xmm0,7
    sf addss,xmm0,195
    movss [wave_shift],xmm0
    mov ebp,270
.surf_row:
    cvtss2si r12d,dword ptr [wave_shift]
    sf movss,xmm8,540
    divss xmm8,[wave_shift]
    movaps xmm9,xmm8
    mulss xmm9,[wave_c]
    movaps xmm10,xmm8
    mulss xmm10,[wave_s]
    movaps xmm11,xmm8
    sf mulss,xmm11,0.62
    vbroadcastss xmm11,xmm11
    lea r13d,[r12+r12*2]
    mov eax,r13d
    sub eax,[wave_tick]
    and eax,4095
    movss xmm12,[sine+rax*4]
    sf mulss,xmm12,471
    cvtss2si eax,xmm12
    add r13d,eax
    add r13d,[wave_tick]
    imul eax,r12d,7
    add eax,[wave_tick]
    and eax,4095
    movss xmm12,[sine+rax*4]
    sf mulss,xmm12,47
    sf addss,xmm12,100
    imul r14d,r12d,6
    sub r14d,[wave_tick]
    # Alternating swells carry a band of hot particles towards the eye.
    imul eax,r12d,5
    add eax,[wave_beat]
    and eax,4095
    movss xmm13,[sine+rax*4]
    sf mulss,xmm13,0.5
    sf addss,xmm13,0.5
    mulss xmm13,xmm13
    mulss xmm13,xmm13
    mulss xmm13,xmm13
    vbroadcastss xmm13,xmm13
    mulps xmm13,[surf_warm]
    addps xmm13,[surf_dark]
    mov ebx,-2030
.surf_point:
    lea eax,[r13+rbx*4]
    and eax,4095
    movss xmm14,[sine+rax*4]
    lea eax,[rbx+rbx*8]
    add eax,r14d
    and eax,4095
    movss xmm15,[sine+rax*4]
    sf mulss,xmm15,44
    sf mulss,xmm14,91
    addss xmm14,xmm15
    mulss xmm14,[wave_amp]
    addss xmm14,xmm12
    cvtsi2ss xmm1,ebx
    vmulss xmm0,xmm1,xmm9
    vfnmadd231ss xmm0,xmm14,xmm10
    vmulss xmm1,xmm1,xmm10
    vfmadd231ss xmm1,xmm14,xmm9
    sf addss,xmm0,480
    sf addss,xmm1,165
    cvttss2si eax,xmm0
    cmp eax,W
    jae .surf_skip
    cvttss2si eax,xmm1
    cmp eax,H
    jae .surf_skip
    sf mulss,xmm14,-0.0045
    sf addss,xmm14,0.92
    maxss xmm14,[zeros]
    mulss xmm14,xmm14
    mulss xmm14,xmm14
    vbroadcastss xmm2,xmm14
    vfmadd132ps xmm2,xmm13,[surf_white]
    mulps xmm2,xmm11
    cmp r12d,520
    jae .surf_dot
    mov r8d,3
    cmp r12d,314
    ja .surf_mote
    mov r8d,5
.surf_mote:
    call mote
    jmp .surf_skip
.surf_dot:
    call speck
.surf_skip:
    add ebx,7
    cmp ebx,2030
    jl .surf_point
    movss xmm0,[wave_shift]
    sf addss,xmm0,7
    movss [wave_shift],xmm0
    dec ebp
    jne .surf_row
    ret

# A differential-rotation disk with four dense arms. The camera rolls
# through edge-on. Bright density waves run out through the dust.
.section .bss
galaxy_a:    .skip 4
galaxy_b:    .skip 4
galaxy_phi:  .skip 4
galaxy_ang:  .skip 4
galaxy_f:    .skip 4
galaxy_tx:   .skip 4
galaxy_ty:   .skip 4
galaxy_p:    .skip 4
.section .rodata
.balign 16
ice:    .float 0.036,0.28,1.63,0
cinder: .float 1.83,0.195,0.018,0
corona: .float 0.99,1.92,2.1,0
.text
vortex:
    movss xmm0,[phase]
    sf subss,xmm0,16
    movaps xmm7,xmm0
    sf mulss,xmm0,245
    lookup xmm1,xmm0,1024
    sf mulss,xmm1,461
    sf addss,xmm1,413
    lookup xmm2,xmm1
    lookup xmm3,xmm1,1024
    movss [galaxy_a],xmm2
    movss [galaxy_b],xmm3
    movaps xmm1,xmm7
    sf mulss,xmm1,112
    sf subss,xmm1,221
    lookup xmm2,xmm1
    lookup xmm3,xmm1,1024
    movss [galaxy_phi],xmm2
    movss [galaxy_ang],xmm3
    movaps xmm1,xmm7
    sf mulss,xmm1,473
    cvtss2si eax,xmm1
    mov [galaxy_tx],eax
    movaps xmm1,xmm7
    sf mulss,xmm1,2048
    cvtss2si eax,xmm1
    mov [galaxy_ty],eax
    movaps xmm1,xmm7
    sf mulss,xmm1,114
    lookup xmm1,xmm1
    sf mulss,xmm1,2.1
    sf addss,xmm1,42
    movss [galaxy_p],xmm1
    movss xmm0,[kick]
    sf mulss,xmm0,103
    sf addss,xmm0,764
    movss xmm1,[riser]
    sf mulss,xmm1,630
    subss xmm0,xmm1
    movss [galaxy_f],xmm0
    mov ebp,384
    mov ebx,312902
    movss xmm8,[galaxy_p]
.ring:
    cvtss2si r12d,xmm8
    movaps xmm0,xmm8
    sf addss,xmm0,24
    sf movss,xmm1,389000
    divss xmm1,xmm0
    cvtss2si r13d,xmm1
    sub r13d,[galaxy_tx]
    # Radial temperature and the shock front.
    movaps xmm0,xmm8
    sf mulss,xmm0,-0.00265
    sf addss,xmm0,1.02
    maxss xmm0,[zeros]
    minss xmm0,[ones]
    vbroadcastss xmm0,xmm0
    movaps xmm14,[cinder]
    movaps xmm1,[ice]
    subps xmm1,xmm14
    vfmadd231ps xmm14,xmm1,xmm0
    mov eax,r12d
    shl eax,4
    sub eax,[galaxy_ty]
    and eax,4095
    movss xmm0,[sine+rax*4]
    sf mulss,xmm0,0.5
    sf addss,xmm0,0.5
    .rept 5
    mulss xmm0,xmm0
    .endr
    vbroadcastss xmm0,xmm0
    vfmadd231ps xmm14,xmm0,[corona]
    # Particle density falls off at the rim.
    movaps xmm1,xmm8
    sf mulss,xmm1,-0.00145
    sf addss,xmm1,1.23
    mulss xmm1,xmm1
    vbroadcastss xmm1,xmm1
    mulps xmm14,xmm1
    movaps xmm15,xmm8
    sf mulss,xmm15,0.042
    sf addss,xmm15,7
    xor r14d,r14d
.cloudlet:
    randf xmm9
    randf xmm10
    randf xmm11
    sf subss,xmm9,0.5
    mulss xmm9,xmm15
    sf subss,xmm10,0.5
    mulss xmm10,xmm15
    addss xmm10,xmm8
    mov eax,r14d
    and eax,1023
    shl eax,2
    movss xmm12,[sine+rax*4]
    sf mulss,xmm12,0.5
    sf addss,xmm12,0.5
    .rept 3
    mulss xmm12,xmm12
    .endr
    # Lower the vertical dispersion at the heart of a stream.
    movaps xmm0,xmm12
    sf mulss,xmm0,-0.83
    sf addss,xmm0,1.56
    mulss xmm9,xmm0
    sf addss,xmm12,0.045
    mulss xmm11,xmm11
    mulss xmm11,xmm11
    sf addss,xmm11,0.153
    mulss xmm12,xmm11
    lea eax,[r14+r13]
    and eax,4095
    movss xmm0,[sine+rax*4]
    add eax,1024
    and eax,4095
    movss xmm1,[sine+rax*4]
    mulss xmm0,xmm10
    mulss xmm1,xmm10
    movaps xmm2,xmm1
    mulss xmm2,[galaxy_b]
    sf addss,xmm2,785
    movss xmm3,[galaxy_f]
    divss xmm3,xmm2
    mulss xmm1,[galaxy_a]
    addss xmm1,xmm9
    vmulss xmm4,xmm0,[galaxy_ang]
    vfnmadd231ss xmm4,xmm1,[galaxy_phi]
    mulss xmm1,[galaxy_ang]
    vfmadd231ss xmm1,xmm0,[galaxy_phi]
    mulss xmm4,xmm3
    mulss xmm1,xmm3
    movaps xmm0,xmm4
    sf addss,xmm0,480
    sf addss,xmm1,270
    mulss xmm12,xmm3
    mulss xmm12,xmm3
    vbroadcastss xmm2,xmm12
    mulps xmm2,xmm14
    test ebx,0x3f00
    jne 1f
    mov r8d,5
    call mote
    jmp 2f
1:  call speck
2:  add r14d,8
    cmp r14d,4096
    jb .cloudlet
    sf addss,xmm8,1.55
    dec ebp
    jne .ring
    sf movss,xmm8,480
    sf movss,xmm9,270
    movss xmm11,[snare]
    sf mulss,xmm11,28
    sf addss,xmm11,16
    movaps xmm10,[edge_glint]
    call glint
    mov r8d,96
    movaps xmm0,xmm8
    movaps xmm1,xmm9
    movaps xmm2,[ice]
    jmp mote
