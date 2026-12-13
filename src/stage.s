# Timeline. Everything, including the offline capture path, is addressed by
# audio sample number. Each movement occupies eight bars, or 32 beats.
.section .bss
.balign 64
hdr:       .skip PIXELS*16
part_num:  .skip 4
at_part:   .skip 4
beats:     .skip 4
phase:     .skip 4
kick:      .skip 4
snare:     .skip 4
riser:     .skip 4
.section .rodata
parts:
    .long titles,swarm,fire,menger,prism,pool,coast,mercury,julia,finale,titles
flashes:
    .float 0,0.076,0.14,0.012,0.115,0.005,0.004,0.126,0.058,0.185,0.146
.text
init_stage:
    call make_noise
    call make_logo
    call make_filaments
    ret

draw:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp,8
    mov eax,edi
    xor edx,edx
    mov ecx,PART
    div ecx
    mov [part_num],eax
    mov [at_part],edx
    cvtsi2ss xmm1,edi
    sf divss,xmm1,18000
    movss [beats],xmm1
    cvtsi2ss xmm0,edx
    sf divss,xmm0,18000
    movss [phase],xmm0
    # Look up kick and snare in the very same score used for audio.
    mov eax,edi
    xor edx,edx
    mov ecx,STEP
    div ecx
    mov esi,eax
    cvtsi2ss xmm7,edx
    sf divss,xmm7,4500
    xor ebx,ebx
    call trigger
    movss [kick],xmm0
    mov ebx,2
    call trigger
    movss [snare],xmm0

    value halo,0.33
    sf movss,xmm0,1
    movss xmm1,[beats]
    sf mulss,xmm1,2
    minss xmm0,xmm1
    sf movss,xmm1,352
    subss xmm1,[beats]
    sf mulss,xmm1,0.20
    minss xmm0,xmm1
    movss [fade],xmm0
    movss xmm1,[phase]
    sf subss,xmm1,28
    maxss xmm1,[zeros]
    sf mulss,xmm1,0.25
    mulss xmm1,xmm1
    movss [riser],xmm1
    mov eax,[part_num]
    sf movss,xmm0,1
    subss xmm0,[phase]
    maxss xmm0,[zeros]
    mulss xmm0,xmm0
    mulss xmm0,xmm0
    mulss xmm0,[flashes+rax*4]
    movss [flare],xmm0
    mov eax,[parts+rax*4]
    call rax
    cmp dword ptr [part_num],4
    jne 1f
    call prepool
1:
    cmp dword ptr [part_num],9
    jb 1f
    call fireworks
1:
    call finish
    vzeroupper
    add rsp,8
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

trigger:
    mov edx,esi
    movaps xmm1,xmm7
    xorps xmm0,xmm0
    mov ecx,4
    cmp esi,LENGTH/STEP-1
    jae 1f
    inc edx
    inc ecx
    sf subss,xmm1,1
1:  mov eax,edx
    shr eax,4
    movzx eax,byte ptr [order+rax*4+1]
    imul eax,eax,10
    mov edi,edx
    and edi,15
    bt word ptr [kit+rax+rbx],di
    jnc 2f
    # Ease the shutter open across the transient (19 ms either side).
    # Take the strongest active envelope, including during drum rolls.
    movaps xmm2,xmm1
    sf mulss,xmm2,2.5
    sf addss,xmm2,0.5
    maxss xmm2,[zeros]
    minss xmm2,[ones]
    movaps xmm3,xmm2
    sf mulss,xmm3,-2
    sf addss,xmm3,3
    mulss xmm2,xmm2
    mulss xmm2,xmm3
    movaps xmm3,xmm1
    sf mulss,xmm3,-0.25
    sf addss,xmm3,1
    mulss xmm3,xmm3
    mulss xmm3,xmm3
    mulss xmm2,xmm3
    maxss xmm0,xmm2
2:  sf addss,xmm1,1
    sub edx,1
    jb 3f
    dec ecx
    jne 1b
3:  sf mulss,xmm0,1.20
    ret
