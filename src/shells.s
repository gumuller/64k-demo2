# A score for the exploding particles. Time in beats counting from the start
# of the big drop, x, y, scale, palette slot, number of individual comets.
.section .rodata
.balign 16
shell_rgb:
    .float 2.92,0.82,0.149,0
    .float 0.102,1.67,2.4,0
    .float 1.82,0.068,0.469,0
    .float 0.228,0.311,2.75,0
    .float 1.04,1.42,2.41,0
bursts:
    .short  0,755,168,174,0,410
    .short  2,242,171,157,1,443
    .short  4,464,121,110,2,352
    .short  7,820,103,112,3,242
    .short  8,664,139,145,1,416
    .short 10,240,221,172,0,330
    .short 12,511,142,146,2,303
    .short 13,342,132,165,3,328
    .short 14,701,146,182,0,367
    .short 16,480,270,484,4,1326
    .short 24,480,270,367,0,949
    .short 28,480,270,448,1,1003
    .short 32,480,270,633,0,2143
    .short 32,480,270,384,4,1271
    .short 33,172,126,180,1,432
    .short 34,781,172,189,2,458
    .short 35,303,217,232,3,517
    .short 36,646,120,164,1,325
    .short 37,411,264,210,0,371
bursts_end:
.section .bss
shell_x: .skip 4
shell_y: .skip 4
shell_scale: .skip 4
shell_grav: .skip 4
shell_v: .skip 4
shell_g: .skip 4
shell_a: .skip 4
.text
fireworks:
    mov r15d,offset bursts
.shell:
    movzx eax,word ptr [r15]
    add eax,288
    cvtsi2ss xmm1,eax
    movss xmm0,[beats]
    subss xmm0,xmm1
    ucomiss xmm0,[zeros]
    jb .no_more
    sf mulss,xmm0,0.24
    ucomiss xmm0,[ones]
    jae .advance_shell
    movzx eax,word ptr [r15+2]
    mov ebx,eax
    cvtsi2ss xmm8,eax
    movss [shell_x],xmm8
    movzx eax,word ptr [r15+4]
    imul ebx,eax
    cvtsi2ss xmm9,eax
    movss [shell_y],xmm9
    movzx eax,word ptr [r15+6]
    add ebx,eax
    cvtsi2ss xmm2,eax
    movzx r14d,word ptr [r15+8]
    shl r14d,4
    movzx ebp,word ptr [r15+10]
    # Cubic drag, quadratic gravity, and the derivative of each for trails.
    sf movss,xmm3,1
    subss xmm3,xmm0
    movaps xmm1,xmm3
    mulss xmm3,xmm3
    mulss xmm1,xmm3
    movaps xmm4,xmm1
    sf mulss,xmm4,-1
    sf addss,xmm4,1
    mulss xmm4,xmm2
    movss [shell_scale],xmm4
    movaps xmm5,xmm0
    mulss xmm5,xmm5
    sf mulss,xmm5,105
    movss [shell_grav],xmm5
    sf mulss,xmm0,0.62
    movss [shell_g],xmm0
    mulss xmm2,xmm3
    sf mulss,xmm2,0.0058
    movss [shell_v],xmm2
    sf mulss,xmm3,1.45
    movss [shell_a],xmm3
    mulss xmm1,xmm1
    vbroadcastss xmm2,xmm1
    movaps xmm10,[shell_rgb+r14]
    mulps xmm10,xmm2
    sf movss,xmm11,18
    call glint
.comet:
    randf xmm0
    randf xmm1
    randf xmm2
    randf xmm3
    sf mulss,xmm0,4096
    cvtss2si eax,xmm0
    and eax,4095
    movss xmm8,[sine+rax*4]
    add eax,1024
    and eax,4095
    movss xmm9,[sine+rax*4]
    sf movss,xmm0,1
    vfnmadd231ss xmm0,xmm1,xmm1
    sqrtss xmm0,xmm0
    sf mulss,xmm2,0.45
    sf addss,xmm2,0.55
    mulss xmm0,xmm2
    mulss xmm8,xmm0
    mulss xmm9,xmm0
    movaps xmm10,xmm8
    movaps xmm11,xmm9
    mulss xmm10,[shell_v]
    mulss xmm11,[shell_v]
    addss xmm11,[shell_g]
    mulss xmm8,[shell_scale]
    mulss xmm9,[shell_scale]
    addss xmm9,[shell_grav]
    addss xmm8,[shell_x]
    addss xmm9,[shell_y]
    mulss xmm3,xmm3
    sf addss,xmm3,0.046
    mulss xmm3,[shell_a]
    vbroadcastss xmm12,xmm3
    mulps xmm12,[shell_rgb+r14]
    movaps xmm2,xmm12
    movaps xmm0,xmm8
    movaps xmm1,xmm9
    mov r8d,4
    call mote
    mov ecx,28
1:  movaps xmm0,xmm8
    movaps xmm1,xmm9
    movaps xmm2,xmm12
    call speck
    subss xmm8,xmm10
    subss xmm9,xmm11
    sf movss,xmm0,0.899
    vbroadcastss xmm0,xmm0
    mulps xmm12,xmm0
    dec ecx
    jnz 1b
    dec ebp
    jne .comet
.advance_shell:
    add r15d,12
    cmp r15d,offset bursts_end
    jb .shell
.no_more:
    ret
