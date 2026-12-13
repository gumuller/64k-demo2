# A periodic fBm atlas. Seven octaves of smooth interpolated noise are baked
# at startup and then advected at independent scales in the effects.
.section .rodata
.balign 32
mask10:  .fill 8,4,1023
mask10y: .fill 8,4,1047552
.section .bss
.balign 64
cloud:    .skip 1024*1024*4
lattice:  .skip 512*512*4
.text
make_noise:
    push rbx
    push rbp
    push r12
    push r13
    mov ecx,512*512
    mov eax,0xc0ffee
1:  imul eax,eax,1664525
    add eax,1013904223
    cvtsi2ss xmm0,eax
    sf mulss,xmm0,4.65661287308e-10
    movss [lattice+rcx*4-4],xmm0
    dec ecx
    jnz 1b
    mov r12d,8
    sf movss,xmm14,0.72
    sf movss,xmm15,0.0078125
.octave:
    xor r13d,r13d
    lea ebp,[r12-1]
    mov edi,offset cloud
.noiseline:
    cvtsi2ss xmm0,r13d
    mulss xmm0,xmm15
    cvttss2si eax,xmm0
    cvtsi2ss xmm1,eax
    subss xmm0,xmm1
    movaps xmm1,xmm0
    addss xmm1,xmm1
    sf movss,xmm2,3
    subss xmm2,xmm1
    mulss xmm0,xmm0
    mulss xmm0,xmm2
    lea edx,[rax+1]
    and edx,ebp
    shl eax,11
    shl edx,11
    lea rsi,[lattice+rax]
    lea rdx,[lattice+rdx]
    xor ecx,ecx
.noisepixel:
    cvtsi2ss xmm1,ecx
    mulss xmm1,xmm15
    cvttss2si ebx,xmm1
    cvtsi2ss xmm2,ebx
    subss xmm1,xmm2
    movaps xmm2,xmm1
    addss xmm2,xmm2
    sf movss,xmm3,3
    subss xmm3,xmm2
    mulss xmm1,xmm1
    mulss xmm1,xmm3
    lea eax,[rbx+1]
    and eax,ebp
    vmovss xmm2,[rsi+rbx*4]
    vmovss xmm3,[rdx+rbx*4]
    vmovss xmm4,[rsi+rax*4]
    vmovss xmm5,[rdx+rax*4]
    vsubss xmm4,xmm4,xmm2
    vsubss xmm5,xmm5,xmm3
    vfmadd231ss xmm2,xmm1,xmm4
    vfmadd231ss xmm3,xmm1,xmm5
    vsubss xmm3,xmm3,xmm2
    vfmadd231ss xmm2,xmm0,xmm3
    vfmadd213ss xmm2,xmm14,[rdi]
    movss [rdi],xmm2
    add rdi,4
    inc ecx
    cmp ecx,1024
    jne .noisepixel
    inc r13d
    cmp r13d,1024
    jne .noiseline
    add r12d,r12d
    addss xmm15,xmm15
    sf mulss,xmm14,0.597
    cmp r12d,512
    jbe .octave
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
