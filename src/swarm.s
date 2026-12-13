# II. A three-dimensional braid of 80 different particle streams. A local
# coordinate frame follows a morphing torus knot, with independent spin,
# turbulence and thickness at each of its 2048 cross sections.
.section .rodata
.balign 16
plumes:
    .float 0.008,0.42,1.3,0
    .float 0.009,0.95,0.97,0
    .float 0.042,0.135,1.28,0
    .float 0.51,0.89,1.1,0
    .float 1.4,0.098,0.006,0
    .float 1.1,0.16,0.014,0
    .float 1,0.009,0.117,0
    .float 1.4,0.57,0.06,0
.section .bss
.balign 64
filaments: .skip 80*32
braid_up:  .skip 16
cam_cos:   .skip 12
cam_sin:   .skip 12
cam_z:     .skip 4
morph:     .skip 4
particle_t:.skip 4
braid_t:   .skip 4
braid_w:   .skip 4
.text
make_filaments:
    push rbx
    mov ebx,81469
    mov ecx,79
1:  randf xmm0
    randf xmm1
    randf xmm2
    mov edx,ecx
    shl edx,5
    lea rdi,[filaments+rdx]
    sf subss,xmm0,0.5
    sf mulss,xmm0,928
    cvtss2si eax,xmm0
    test ecx,32
    jz 2f
    add eax,2048
2:  mov [rdi],eax
    sf mulss,xmm1,1.25
    sf addss,xmm1,0.19
    cmp ecx,64
    jb 3f
    shl dword ptr [rdi],2
    sf mulss,xmm1,2.38
3:  movss [rdi+4],xmm1
    mulss xmm2,xmm2
    sf mulss,xmm2,0.53
    sf addss,xmm2,0.057
    vbroadcastss xmm2,xmm2
    mov eax,ecx
    shr eax,3
    and eax,7
    shl eax,4
    vmulps xmm2,xmm2,[plumes+rax]
    vmovaps [rdi+16],xmm2
    dec ecx
    jns 1b
    pop rbx
    ret

# Rotation around the Y, X and Z axes, specified in table angles.
# Camera basis is held fixed while a frame is projected.
.MACRO rotation i,reg
    lookup xmm3,\reg,1024
    movss [cam_cos+4*\i],xmm3
    lookup xmm3,\reg
    movss [cam_sin+4*\i],xmm3
.endm
camera:
    rotation 0,xmm0
    rotation 1,xmm1
    rotation 2,xmm2
    ret
.macro axis a,b,i
    vmulss xmm3,\a,[cam_cos+4*\i]
    vfnmadd231ss xmm3,\b,[cam_sin+4*\i]
    vmulss \b,\b,[cam_cos+4*\i]
    vfmadd231ss \b,\a,[cam_sin+4*\i]
    vmovaps \a,xmm3
.endm
turn3:
    axis xmm0,xmm2,0
    axis xmm1,xmm2,1
    axis xmm0,xmm1,2
    vunpcklps xmm0,xmm0,xmm1
    vmovlhps xmm0,xmm0,xmm2
    ret

swarm:
    sub rsp,8
    value dust_level,0.012
    call outer_space
    value star_light,0.52
    value star_speed,0.22
    movss xmm0,[phase]
    sf mulss,xmm0,0.058
    movss [star_dist],xmm0
    call starfield

    movss xmm0,[phase]
    sf mulss,xmm0,73
    lookup xmm0,xmm0
    sf mulss,xmm0,595
    movss xmm1,[phase]
    sf mulss,xmm1,181
    lookup xmm1,xmm1
    sf mulss,xmm1,498
    movss xmm2,[phase]
    sf mulss,xmm2,104
    call camera
    xorps xmm0,xmm0
    xorps xmm1,xmm1
    sf movss,xmm2,1
    call turn3
    movaps [braid_up],xmm0
    movss xmm0,[phase]
    sf mulss,xmm0,272
    lookup xmm0,xmm0,1024
    sf mulss,xmm0,105
    sf addss,xmm0,658
    movss xmm1,[kick]
    sf mulss,xmm1,54
    subss xmm0,xmm1
    movss xmm1,[riser]
    sf mulss,xmm1,282
    subss xmm0,xmm1
    movss [cam_z],xmm0
    movss xmm0,[phase]
    sf subss,xmm0,11
    andps xmm0,[absmask]
    sf mulss,xmm0,-0.5
    sf addss,xmm0,2.55
    maxss xmm0,[zeros]
    minss xmm0,[ones]
    movss [morph],xmm0
    movss xmm0,[phase]
    sf mulss,xmm0,117
    cvtss2si eax,xmm0
    mov [particle_t],eax
    sf mulss,xmm0,2.45
    cvtss2si eax,xmm0
    mov [braid_t],eax
    movss xmm0,[snare]
    sf mulss,xmm0,17
    sf addss,xmm0,32
    movss [braid_w],xmm0
    mov ebx,0x459521
    mov ebp,2048
    mov r12d,[particle_t]
    movaps xmm14,[braid_up]
    sf movss,xmm10,738
.section_loop:
    # First a (2,3) knot, then a lemniscate, then a (3,5) knot.
    lea eax,[r12+r12]
    lea edx,[r12+rax]
    cmp dword ptr [at_part],BEAT*11
    jb 1f
    mov eax,edx
    lea edx,[r12+r12*4]
1:  and eax,4095
    and edx,4095
    movss xmm1,[sine+rax*4]
    add eax,1024
    and eax,4095
    movss xmm0,[sine+rax*4]
    movss xmm7,[sine+rdx*4]
    add edx,1024
    and edx,4095
    movss xmm6,[sine+rdx*4]
    sf mulss,xmm6,77
    sf addss,xmm6,149
    sf mulss,xmm7,104
    xorps xmm2,xmm2
    call turn3
    movaps xmm13,xmm0
    vbroadcastss xmm6,xmm6
    vbroadcastss xmm7,xmm7
    vmulps xmm12,xmm13,xmm6
    vfmadd231ps xmm12,xmm14,xmm7
    mov eax,r12d
    and eax,4095
    movss xmm0,[sine+rax*4]
    sf mulss,xmm0,263
    lea eax,[r12+r12+512]
    and eax,4095
    movss xmm1,[sine+rax*4]
    sf mulss,xmm1,138
    lea eax,[r12+r12*2]
    and eax,4095
    movss xmm2,[sine+rax*4]
    sf mulss,xmm2,120
    call turn3
    subps xmm0,xmm12
    vbroadcastss xmm1,[morph]
    vfmadd231ps xmm12,xmm1,xmm0
    # Keep the local frame continuous when the knot changes winding
    # number behind the figure eight. Let the strands twist into place.
    cmp dword ptr [at_part],BEAT*11
    jb 1f
    cmp dword ptr [at_part],BEAT*17
    jae 1f
    lea eax,[r12+r12]
    and eax,4095
    movss xmm1,[sine+rax*4]
    add eax,1024
    and eax,4095
    movss xmm0,[sine+rax*4]
    xorps xmm2,xmm2
    call turn3
    subps xmm0,xmm13
    vbroadcastss xmm1,[morph]
    vfmadd231ps xmm13,xmm1,xmm0
1:
    lea eax,[r12+r12*4]
    sub eax,[braid_t]
    and eax,4095
    movss xmm15,[sine+rax*4]
    sf mulss,xmm15,16
    addss xmm15,[braid_w]
    imul r13d,r12d,7
    add r13d,[braid_t]
    lea eax,[r12+r12*2]
    add eax,[braid_t]
    and eax,4095
    movss xmm0,[sine+rax*4]
    sf mulss,xmm0,556
    cvtss2si eax,xmm0
    add r13d,eax
    # Traveling energy crests chase one another around the braid.
    lea eax,[r12+r12]
    sub eax,[braid_t]
    and eax,4095
    movss xmm11,[sine+rax*4]
    sf mulss,xmm11,0.61
    sf addss,xmm11,0.91
    mov r15d,offset filaments
.thread_loop:
    imul ebx,ebx,1664525
    add ebx,1013904223
    mov eax,ebx
    sar eax,24
    add eax,r13d
    add eax,[r15]
    and eax,4095
    vmovss xmm0,[sine+rax*4]
    add eax,1024
    and eax,4095
    vmovss xmm1,[sine+rax*4]
    mov edx,ebx
    shl edx,8
    sar edx,24
    vcvtsi2ss xmm2,xmm2,edx
    sf mulss,xmm2,0.035
    vfmadd231ss xmm2,xmm15,[r15+4]
    vmulss xmm0,xmm0,xmm2
    vmulss xmm1,xmm1,xmm2
    vbroadcastss xmm0,xmm0
    vbroadcastss xmm1,xmm1
    vfmadd213ps xmm0,xmm13,xmm12
    vfmadd231ps xmm0,xmm14,xmm1
    vshufps xmm1,xmm0,xmm0,0xaa
    vaddss xmm1,xmm1,[cam_z]
    vdivss xmm1,xmm10,xmm1
    vbroadcastss xmm1,xmm1
    vmulps xmm0,xmm0,xmm1
    vmulss xmm2,xmm1,xmm1
    vmulss xmm2,xmm2,xmm11
    vbroadcastss xmm2,xmm2
    vmulps xmm2,xmm2,[r15+16]
    vshufps xmm1,xmm0,xmm0,0x55
    sf addss,xmm0,480
    sf addss,xmm1,270
    test ebx,0x3f0
    jne 2f
    mov r8d,4
    call mote
    jmp 3f
2:  call speck
3:  add r15d,32
    cmp r15d,offset filaments+80*32
    jne .thread_loop
    add r12d,2
    dec ebp
    jne .section_loop
    add rsp,8
    ret
