# VI. Damped two-dimensional wave equation. Sample it at a fixed 240 Hz,
# independent of display refresh. Two moving wakes enter halfway through.
.equ PSTRIDE, (W+16)*4
.equ PSIZE, (H+2)*PSTRIDE
.section .rodata
rebound: .float 1,-0.73,0.44,-0.211
.section .bss
.balign 64
pool_data: .skip 2*PSIZE
.equ pool0,pool_data+PSTRIDE+32
.equ pool1,pool0+PSIZE
pool_now:  .skip 8
pool_old:  .skip 8
pool_t:    .skip 4
drift:     .skip 4
drift2:    .skip 4
wake_x:    .skip 8
wake_y:    .skip 8
water_mix: .skip 4
refract:   .skip 4
# Music has already been mastered when the picture starts. Reuse an
# otherwise idle mixing bus as a full-resolution refraction map.
.equ below,synthbus
.text
prepool:
    # Spread the 135 pre-roll ticks over the tail of the kaleidoscope.
    # Direct seeks still rebuild the exact same initial water state.
    mov eax,[at_part]
    sub eax,PART-135*200
    jb 1f
    sub rsp,8
    xor edx,edx
    mov ecx,200
    div ecx
    mov r12d,eax
    jmp .pool_target
1:  ret

pool:
    sub rsp,8
    mov eax,[at_part]
    xor edx,edx
    mov ecx,200
    div ecx
    lea r12d,[rax+135]
.pool_target:
    cmp dword ptr [pool_t],0
    je .still
    cmp r12d,[pool_t]
    jae .evolve
.still:
    mov dword ptr [pool_t],0
    mov edi,offset pool_data
    xor eax,eax
    mov ecx,PSIZE/4
    rep stosq
    mov qword ptr [pool_now],offset pool0
    mov qword ptr [pool_old],offset pool1
.evolve:
    cmp r12d,[pool_t]
    jbe .water_frame
    mov ebp,[pool_t]
    inc dword ptr [pool_t]
    mov eax,ebp
    xor edx,edx
    mov ecx,45
    div ecx
    # Counter-impulses from the returning water column make a packet of
    # capillary rings rather than a single depression.
    cmp edx,36
    ja .tracks
    mov r14d,eax
    mov eax,edx
    xor edx,edx
    mov ecx,12
    div ecx
    test edx,edx
    jnz .tracks
    mov r13d,eax
    mov eax,r14d
    imul ebx,eax,0x51389031
    mov edx,ebx
    shr edx,16
    xor ebx,edx
    add ebx,129
    randf xmm0
    randf xmm1
    randf xmm2
    sf mulss,xmm0,860
    sf addss,xmm0,50
    sf mulss,xmm1,450
    sf addss,xmm1,40
    sf mulss,xmm2,0.42
    sf addss,xmm2,0.22
    cmp r14d,3
    jne 1f
    sf movss,xmm0,480
    sf movss,xmm1,270
    sf movss,xmm2,1.3
1:  mulss xmm2,[rebound+r13*4]
    call impulse
.tracks:
    cmp ebp,1575
    jb .waves
    xor ebx,ebx
1:  lea eax,[rbp+rbp*2]
    mov edx,ebx
    shl edx,9
    add eax,edx
    and eax,4095
    movss xmm0,[sine+rax*4]
    sf mulss,xmm0,316
    sf addss,xmm0,480
    lea eax,[rbp+rbp*4]
    add eax,edx
    and eax,4095
    movss xmm1,[sine+rax*4]
    sf mulss,xmm1,166
    sf addss,xmm1,270
    movss [wake_x+rbx],xmm0
    movss [wake_y+rbx],xmm1
    sf movss,xmm2,0.052
    call impulse
    add ebx,4
    cmp ebx,8
    jne 1b
.waves:
    mov rsi,[pool_now]
    mov rdi,[pool_old]
    mov [pool_now],rdi
    mov [pool_old],rsi
    splat ymm6,0.42
    splat ymm7,0.311
    splat ymm8,0.991
    mov edx,H
1:  mov ecx,W/8
2:  vmovups ymm0,[rsi-4]
    vaddps ymm0,ymm0,[rsi+4]
    vaddps ymm0,ymm0,[rsi-PSTRIDE]
    vaddps ymm0,ymm0,[rsi+PSTRIDE]
    vmulps ymm0,ymm0,ymm6
    vfmadd231ps ymm0,ymm7,[rsi]
    vfnmadd231ps ymm0,ymm8,[rdi]
    vmovaps [rdi],ymm0
    add rsi,32
    add rdi,32
    dec ecx
    jne 2b
    add rsi,64
    add rdi,64
    dec edx
    jne 1b
    vzeroupper
    jmp .evolve

.water_frame:
    cmp dword ptr [part_num],4
    je .pool_return
    # Continue the preceding kaleidoscope under the water, and let the next
    # shot emerge from below it. Render both on the same musical clock.
    mov dword ptr [water_mix],0
    movss xmm0,[phase]
    movss [rsp],xmm0
    cmp dword ptr [at_part],4*BEAT
    jb .under_prism
    cmp dword ptr [at_part],28*BEAT
    jb .plain_water
    sf subss,xmm0,32
    movss [phase],xmm0
    call coast
    movss xmm0,[rsp]
    sf subss,xmm0,28
    jmp .refraction
.under_prism:
    sf addss,xmm0,32
    movss [phase],xmm0
    call prism
    sf movss,xmm0,4
    subss xmm0,[rsp]
.refraction:
    sf mulss,xmm0,0.25
    movaps xmm1,xmm0
    sf mulss,xmm1,-2
    sf addss,xmm1,3
    mulss xmm0,xmm0
    mulss xmm0,xmm1
    movss [water_mix],xmm0
    sf movss,xmm1,1
    subss xmm1,xmm0
    sf mulss,xmm1,698
    movss [refract],xmm1
    movss xmm0,[rsp]
    movss [phase],xmm0
    mov edi,offset below
    mov esi,offset hdr
    mov ecx,PIXELS*2
    rep movsq
.plain_water:
    movss xmm0,[phase]
    sf mulss,xmm0,13
    movss [drift],xmm0
    sf mulss,xmm0,-0.831
    movss [drift2],xmm0
    movss xmm0,[water_mix]
    sf mulss,xmm0,-0.096
    sf addss,xmm0,0.27
    movss [halo],xmm0
    mov edi,offset pool_row
    call screen
    cmp dword ptr [pool_t],1575
    jbe 1f
    sf movss,xmm12,1
    subss xmm12,[water_mix]
    vbroadcastss xmm12,xmm12
    movss xmm8,[wake_x]
    movss xmm9,[wake_y]
    vmulps xmm10,xmm12,[edge_glint]
    sf movss,xmm11,18
    call glint
    movss xmm8,[wake_x+4]
    movss xmm9,[wake_y+4]
    vmulps xmm10,xmm12,[edge_gold]
    call glint
1:
.pool_return:
    add rsp,8
    ret

# Eight-pixel-radius smooth pressure impulse, centered at (xmm0,xmm1).
impulse:
    cvtss2si eax,xmm0
    cvtss2si edx,xmm1
    imul edx,edx,PSTRIDE
    lea edi,[rdx+rax*4-8*PSTRIDE-32]
    add rdi,[pool_now]
    mov ecx,-8
1:  mov eax,ecx
    imul eax,eax
    mov edx,-8
2:  mov esi,edx
    imul esi,esi
    add esi,eax
    cmp esi,64
    jae 3f
    cvtsi2ss xmm0,esi
    sf mulss,xmm0,-0.015625
    sf addss,xmm0,1.0
    mulss xmm0,xmm0
    vfmadd213ss xmm0,xmm2,[rdi]
    movss [rdi],xmm0
3:  add rdi,4
    inc edx
    cmp edx,8
    jl 2b
    add rdi,PSTRIDE-64
    inc ecx
    cmp ecx,8
    jl 1b
    ret

pool_row:
    imul edx,edi,PSTRIDE
    add rdx,[pool_now]
    raster
    vx ymm13,drift
    vx ymm12,drift2
.water:
    # Screen-space derivatives form the surface normal.
    vmovups ymm0,[rdx-4]
    vmovups ymm1,[rdx-PSTRIDE]
    vsubps ymm0,ymm0,[rdx+4]
    vsubps ymm1,ymm1,[rdx+PSTRIDE]
    cmp dword ptr [water_mix],0
    je 1f
    vx ymm11,refract
    vf vaddps,ymm2,ymm14,479.5
    vf vaddps,ymm3,ymm15,269.5
    vfmadd231ps ymm2,ymm11,ymm0
    vfmadd231ps ymm3,ymm11,ymm1
    vmaxps ymm2,ymm2,[zeros]
    vmaxps ymm3,ymm3,[zeros]
    vf vminps,ymm2,ymm2,959
    vf vminps,ymm3,ymm3,539
    vroundps ymm3,ymm3,8
    vf vfmadd231ps,ymm2,ymm3,960
    vcvtps2dq ymm11,ymm2
    vpslld ymm11,ymm11,2
1:
    vmovaps ymm2,ymm14
    vmovaps ymm3,ymm15
    vf vfmadd231ps,ymm2,ymm0,344
    vf vfmadd231ps,ymm3,ymm1,344
    # Refracted moving caustic network below the water.
    vaddps ymm4,ymm2,ymm13
    vaddps ymm5,ymm3,ymm12
    sample ymm6,ymm4,ymm5,ymm7,ymm8
    vf vmulps,ymm2,ymm2,1.74
    vf vmulps,ymm3,ymm3,1.74
    vsubps ymm2,ymm2,ymm13
    vsubps ymm3,ymm3,ymm12
    vf vfmadd231ps,ymm2,ymm6,89
    vf vfnmadd231ps,ymm3,ymm6,74
    sample ymm7,ymm2,ymm3,ymm8,ymm9
    # Low-frequency cross swells under the sharp wavefronts.
    vf vfmadd231ps,ymm0,ymm6,0.011
    vf vfmadd231ps,ymm1,ymm7,0.014
    vf vfmadd231ps,ymm7,ymm6,0.56
    vmulps ymm7,ymm7,ymm7
    vf vaddps,ymm7,ymm7,0.0035
    vrcpps ymm7,ymm7
    vf vmulps,ymm7,ymm7,0.000124
    vf vaddps,ymm6,ymm6,0.89
    vmulps ymm6,ymm6,ymm6
    vf vfmadd231ps,ymm7,ymm6,0.016
    # Two light sources in the environment. The first is a tall, cold
    # softbox. The second catches sharply on the leading edge of each ring.
    vf vmulps,ymm0,ymm0,9
    vf vmulps,ymm1,ymm1,9
    vf vfmadd231ps,ymm0,ymm14,0.00155
    vf vfmadd231ps,ymm1,ymm15,0.00155
    vf vaddps,ymm3,ymm0,0.64
    vf vaddps,ymm4,ymm1,0.42
    vmulps ymm3,ymm3,ymm3
    vmulps ymm4,ymm4,ymm4
    vf vfmadd231ps,ymm3,ymm4,0.36
    vf vaddps,ymm3,ymm3,0.021
    vrcpps ymm3,ymm3
    vf vmulps,ymm3,ymm3,0.021
    vmulps ymm3,ymm3,ymm3
    vf vsubps,ymm0,ymm0,0.51
    vf vaddps,ymm1,ymm1,0.34
    vmulps ymm0,ymm0,ymm0
    vfmadd231ps ymm0,ymm1,ymm1
    vf vaddps,ymm0,ymm0,0.035
    vrcpps ymm0,ymm0
    vf vmulps,ymm0,ymm0,0.035
    vmulps ymm0,ymm0,ymm0
    vmulps ymm0,ymm0,ymm0
    # Absorption in the water column. Fine highlights ride on the surface.
    vf vmulps,ymm8,ymm7,0.052
    vf vfmadd231ps,ymm8,ymm3,0.46
    vf vfmadd231ps,ymm8,ymm0,4.7
    vf vmulps,ymm9,ymm7,1.24
    vf vfmadd231ps,ymm9,ymm3,1.86
    vf vfmadd231ps,ymm9,ymm0,1.26
    vf vmulps,ymm10,ymm7,2.1
    vf vfmadd231ps,ymm10,ymm3,3.8
    vf vfmadd231ps,ymm10,ymm0,0.22
    cmp dword ptr [water_mix],0
    je 1f
    vx ymm2,water_mix
    .set channel,0
    .irp i,8,9,10
        vpcmpeqd ymm1,ymm1,ymm1
        vgatherdps ymm0,[below+channel+ymm11*4],ymm1
        vsubps ymm0,ymm0,ymm\i
        vfmadd231ps ymm\i,ymm0,ymm2
        .set channel,channel+4
    .endr
1:
    put8 rsi,ymm8,ymm9,ymm10,ymm0,ymm1,ymm2,ymm3
    add rdx,32
    advance .water
