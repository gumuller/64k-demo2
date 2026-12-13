.include "patterns.inc"
# Synth engine. All timekeeping uses sample frames, with phase in unsigned
# 32-bit turns. The extra bar and a half in each bus holds release tails.
.equ TAIL, 131072
.equ N, LENGTH+TAIL
.section .rodata
.balign 16
# Damped cymbal modes, at 5180, 6340, 8417 and 10489 Hz.
metal_a: .float 1.4220721,1.28104856,0.85881259,0.37964254
metal_b: .float 0.833569,0.900601,0.9025,0.933156
.section .bss
.balign 64
soundtrack: .skip N*8
synthbus:   .skip N*8
bassbus:    .skip N*8
duck:       .skip N*4
delay:      .skip STEP*3*8
room:       .skip 4096*8
.balign 64
sine:       .skip 4096*4
saw:        .skip 4096*4
pitch:      .skip 128*4
kick_w:     .skip BEAT*4
snare_w:    .skip BEAT*4
hat_w:      .skip STEP*4
open_w:     .skip BEAT*4
splash_w:   .skip BAR*4
duck_w:     .skip BEAT*4
metal_z1:   .skip 16
metal_z2:   .skip 16
smp_start:  .skip 4
.text
# Wavetable generation, also used to rotate point clouds.
make_tables:
    fldpi
    fadd st,st
    mov dword ptr [rsp-4],4096
    fidiv dword ptr [rsp-4]
    xor eax,eax
1:  mov [rsp-4],eax
    fild dword ptr [rsp-4]
    fmul st,st(1)
    fsin
    fstp dword ptr [sine+rax*4]
    inc eax
    cmp eax,4096
    jne 1b
    fstp st(0)
    # A tapered Fourier saw. The taper keeps the top of the spectrum soft.
    xor ecx,ecx
2:  inc ecx
    cvtsi2ss xmm1,ecx
    sf movss,xmm2,1.0
    divss xmm2,xmm1
    sf subss,xmm2,0.05882353
    xor eax,eax
    xor edx,edx
3:  movss xmm0,[sine+rdx*4]
    mulss xmm0,xmm2
    addss xmm0,[saw+rax*4]
    movss [saw+rax*4],xmm0
    add edx,ecx
    and edx,4095
    inc eax
    cmp eax,4096
    jne 3b
    cmp ecx,16
    jne 2b
    sf movss,xmm0,731558.0
    xor eax,eax
4:  cvtss2si edx,xmm0
    mov [pitch+rax*4],edx
    sf mulss,xmm0,1.05946309436
    inc eax
    cmp eax,128
    jne 4b
    ret

# Produce one percussion kit from oscillators, pitched transients and noise.
# xmm8..15 are independent decay envelopes. Each is a one-pole recurrence.
.macro sinus dest,acc
    mov edx,\acc
    shr edx,20
    movss \dest,[sine+rdx*4]
.endm
.macro clip reg,tmp
    movaps \tmp,\reg
    mulss \tmp,\tmp
    sf addss,\tmp,1
    rsqrtss \tmp,\tmp
    mulss \reg,\tmp
.endm
make_kit:
    mov esi,0x651012
    xor ecx,ecx
    xor r8d,r8d
    xor r9d,r9d
    xor r10d,r10d
    pxor xmm5,xmm5
    pxor xmm6,xmm6
    pxor xmm7,xmm7
    .irp i,8,9,10,11,12,13,14,15
        sf movss,xmm\i,1
    .endr
.kit_loop:
    imul esi,esi,1664525
    add esi,1013904223
    cvtsi2ss xmm0,esi
    sf mulss,xmm0,4.65661287308e-10
    movaps xmm1,xmm0
    subss xmm1,xmm5                         # high pass
    movaps xmm5,xmm0
    subss xmm0,xmm6
    sf mulss,xmm0,0.47
    addss xmm6,xmm0
    movaps xmm0,xmm6
    subss xmm0,xmm7                         # band pass
    movaps xmm2,xmm0
    sf mulss,xmm2,0.048
    addss xmm7,xmm2
    # Excite four independent modes with the noise transient. Keep a dry
    # component for the stick contact and the snare wires.
    vbroadcastss xmm2,xmm1
    movaps xmm3,[metal_z1]
    movaps xmm4,[metal_z2]
    vfmadd231ps xmm2,xmm3,[metal_a]
    vfnmadd231ps xmm2,xmm4,[metal_b]
    movaps [metal_z2],xmm3
    movaps [metal_z1],xmm2
    haddps xmm2,xmm2
    haddps xmm2,xmm2
    sf mulss,xmm2,0.066
    movaps xmm3,xmm1
    sf mulss,xmm3,0.634
    addss xmm3,xmm2
    movaps xmm2,xmm3
    sf mulss,xmm2,0.6
    addss xmm2,xmm0
    mulss xmm2,xmm15
    movss [splash_w+rcx*4],xmm2
    sf mulss,xmm15,0.99992
    cmp ecx,BEAT
    jae .next_kit
    movaps xmm2,xmm3
    mulss xmm2,xmm14
    movss [open_w+rcx*4],xmm2
    sf mulss,xmm14,0.99963
    cmp ecx,STEP
    jae 1f
    movaps xmm2,xmm3
    mulss xmm2,xmm13
    movss [hat_w+rcx*4],xmm2
    sf mulss,xmm13,0.99823
1:  # Bass drum pitch sweep and very short beater.
    movaps xmm2,xmm8
    sf mulss,xmm2,11184811
    cvtss2si eax,xmm2
    lea r8d,[r8+rax+4294967]
    sinus xmm2,r8d
    sf mulss,xmm2,1.78
    movaps xmm3,xmm1
    mulss xmm3,xmm10
    sf mulss,xmm3,0.23
    addss xmm2,xmm3
    mulss xmm2,xmm9
    clip xmm2,xmm4
    movss [kick_w+rcx*4],xmm2
    movss [duck_w+rcx*4],xmm9
    # Tuned snare head, non-integer overtone and metallic wires.
    movaps xmm2,xmm8
    sf mulss,xmm2,7158279
    cvtss2si eax,xmm2
    lea r9d,[r9+rax+16464041]
    add r10d,29527900
    sinus xmm2,r9d
    sinus xmm4,r10d
    sf mulss,xmm4,0.48
    addss xmm2,xmm4
    mulss xmm2,xmm11
    sf mulss,xmm2,1.55
    sf mulss,xmm0,1.58
    sf mulss,xmm1,0.27
    addss xmm0,xmm1
    mulss xmm0,xmm12
    addss xmm2,xmm0
    clip xmm2,xmm4
    movss [snare_w+rcx*4],xmm2
    sf mulss,xmm8,0.9989
    sf mulss,xmm9,0.999744
    sf mulss,xmm10,0.993
    sf mulss,xmm11,0.99949
    sf mulss,xmm12,0.99969
.next_kit:
    inc ecx
    cmp ecx,BAR
    jne .kit_loop
    ret

# Mix a mono one-shot into the stereo percussion bus.
.macro shot sample,len,l,r,offset=0
    mov esi,offset \sample
    mov ecx,\len
    sf movss,xmm0,\l
    sf movss,xmm1,\r
    unpcklps xmm0,xmm1
    mov edi,[smp_start]
    lea rdi,[soundtrack+rdi*8+8*(\offset)]
    call one_shot
.endm
one_shot:
    movd xmm1,[rsi]
    unpcklps xmm1,xmm1
    mulps xmm1,xmm0
    movq xmm2,[rdi]
    addps xmm1,xmm2
    movq [rdi],xmm1
    add rdi,8
    add rsi,4
    dec ecx
    jnz one_shot
    ret

# A pair of vibrating modes fall towards the tuned drum pitch. Retain the
# same stick transient across the kit and pan the individual drums.
play_fills:
    mov r11d,offset fills
.tom:
    movzx edi,word ptr [r11]
    imul edi,edi,STEP/2
    lea rdi,[soundtrack+rdi*8]
    movzx eax,byte ptr [r11+2]
    cvtsi2ss xmm5,dword ptr [pitch+rax*4]
    movsx eax,byte ptr [r11+3]
    cvtsi2ss xmm1,eax
    sf mulss,xmm1,0.0058
    sf movss,xmm2,1
    movaps xmm0,xmm2
    subss xmm0,xmm1
    addss xmm2,xmm1
    unpcklps xmm0,xmm2
    movzx eax,byte ptr [r11+4]
    cvtsi2ss xmm6,eax
    sf mulss,xmm6,0.00336
    unpcklps xmm6,xmm6
    mulps xmm6,xmm0
    xor ecx,ecx
    xor r8d,r8d
    xor r9d,r9d
    sf movss,xmm7,1.42
    sf movss,xmm8,0.46
.tom_head:
    movaps xmm0,xmm5
    vfmadd231ss xmm0,xmm5,xmm7
    cvtss2si eax,xmm0
    add r8d,eax
    sf mulss,xmm0,1.591
    cvtss2si eax,xmm0
    add r9d,eax
    sinus xmm0,r8d
    sinus xmm1,r9d
    vfmadd231ss xmm0,xmm1,xmm8
    movss xmm1,[snare_w+rcx*4]
    sf mulss,xmm1,0.18
    vfmadd231ss xmm0,xmm1,xmm7
    sf mulss,xmm0,1.18
    clip xmm0,xmm2
    unpcklps xmm0,xmm0
    movq xmm1,[rdi+rcx*8]
    vfmadd231ps xmm1,xmm0,xmm6
    movq [rdi+rcx*8],xmm1
    mulps xmm6,[tom_decay]
    sf mulss,xmm7,0.9981
    sf mulss,xmm8,0.99946
    inc ecx
    cmp ecx,BEAT
    jne .tom_head
    add r11d,5
    cmp r11d,offset fills_end
    jb .tom
    ret

compose:
    push rbp
    push rbx
    push r12
    push r13
    push r14
    push r15
    call make_kit
    call play_fills
    xor r12d,r12d                            # absolute step
.row:
    imul eax,r12d,STEP
    mov [smp_start],eax
    mov r13d,r12d
    shr r13d,4                               # bar
    mov r14d,r12d
    and r14d,15                              # sixteenth
    movzx r15d,byte ptr [order+r13*4+3]
    movzx ebp,byte ptr [order+r13*4]
    lea ebp,[rbp+rbp*4+chord_bank]
    movzx ebx,byte ptr [order+r13*4+1]
    imul ebx,ebx,10
    add ebx,offset kit
    bt word ptr [rbx],r14w
    jnc 1f
    shot kick_w,BEAT,0.91,0.91
    mov edi,[smp_start]
    lea rdi,[duck+rdi*4]
    test r12d,r12d
    jz 3f
    # Look ahead 2.5 ms to smooth the leading edge of each kick.
    mov ecx,120
2:  cvtsi2ss xmm1,ecx
    sf mulss,xmm1,0.0083333333
    movss [rdi+rcx*4-484],xmm1
    dec ecx
    jne 2b
3:
    mov esi,offset duck_w
    mov ecx,BEAT/2
    rep movsq
1:  bt word ptr [rbx+2],r14w
    jnc 2f
    shot snare_w,BEAT,0.655,0.655,31
    shot snare_w,BEAT/2,0.12,0.04,619
    shot snare_w,BEAT/2,0.045,0.13,931
2:  bt word ptr [rbx+4],r14w
    jnc 4f
    test r14d,1
    jnz 3f
    shot hat_w,STEP,0.135,0.095
    jmp 4f
3:  shot hat_w,STEP,0.057,0.098,133
4:  bt word ptr [rbx+6],r14w
    jnc 5f
    shot open_w,BEAT,0.106,0.139,82
5:  bt word ptr [rbx+8],r14w
    jnc 6f
    shot snare_w,BEAT,0.138,0.104,123
6:  test r14d,r14d
    jnz .bass
    test r15d,CRASH
    jz 7f
    shot splash_w,BAR,0.178,0.154
    shot splash_w,BAR,0.052,0.111,719
7:  test r15d,LIFT
    jz 8f
    # Reverse a whole cymbal and pitch a resonant oscillator into the cut.
    mov edi,[smp_start]
    lea rdi,[synthbus+rdi*8]
    mov ecx,BAR
    xor edx,edx
    mov eax,r13d
    shr eax,3
    cmp r13d,51
    jne 1f
    mov eax,11
1:  imul eax,eax,20
    movss xmm3,[sweeps+rax]
    movss xmm6,[sweeps+rax+4]
    movss xmm7,[sweeps+rax+8]
    movss xmm4,[sweeps+rax+12]
    movss xmm5,[sweeps+rax+16]
.liftloop:
    mulss xmm4,xmm5
    mulss xmm3,xmm6
    cvtss2si eax,xmm3
    add edx,eax
    mov eax,edx
    shr eax,20
    movss xmm0,[saw+rax*4]
    mulss xmm0,xmm7
    addss xmm0,[splash_w+rcx*4-4]
    mulss xmm0,xmm4
    unpcklps xmm0,xmm0
    movq xmm1,[rdi]
    addps xmm0,xmm1
    movq [rdi],xmm0
    add rdi,8
    dec ecx
    jne .liftloop
8:  test r15d,PAD
    jz .bass
    mov ebx,1
.padnote:
    movzx edi,byte ptr [rbp+rbx]
    mov ecx,BAR+12000
    xor esi,esi
    call voice
    inc ebx
    cmp ebx,5
    jne .padnote
.bass:
    movzx ebx,byte ptr [order+r13*4+2]
    shl ebx,4
    movzx ecx,byte ptr [basslines+rbx+r14]
    test ecx,ecx
    jz .arp
    mov edi,ecx
    shr edi,4
    movzx eax,byte ptr [rbp]
    add edi,eax
    and ecx,15
    imul ecx,ecx,STEP
    mov esi,3
    call voice
.arp:
    test r15d,ARP
    jz .lead
    mov ebx,r14d
    test r15d,FAST
    jnz 1f
    shr ebx,1
    jc .lead
1:  movzx ebx,byte ptr [notes_up+rbx]
    movzx edi,byte ptr [rbp+rbx+1]
    add edi,12
    mov ecx,STEP*5
    mov esi,1
    call voice
.lead:
    test r15d,SOLO
    jnz .stabs
    test r14d,1
    jnz .advance
    test r15d,LEAD
    jz .advance
    mov ebx,r12d
    shr ebx,1
    and ebx,63
    cmp r13d,72
    jb 1f
    add ebx,64
1:  movzx edi,byte ptr [melody+rbx]
    cmp edi,1
    jbe .advance
    xor ecx,ecx
2:  inc ebx
    add ecx,2*STEP
    cmp byte ptr [melody+rbx],1
    je 2b
    sub ecx,960
    # Double the returning tune with a bright, shorter pulse-width voice.
    # Leave the first statement exposed and bring in the octave in stages.
    cmp r13d,60
    jb 3f
    push rdi
    push rcx
    add edi,12
    mov esi,4
    call voice
    pop rcx
    pop rdi
3:
    mov esi,2
    call voice
    jmp .advance
.stabs:
    mov eax,r13d
    and eax,6
    shl eax,3
    movzx ecx,byte ptr [riff+rax+r14]
    test ecx,ecx
    jz .advance
    movzx edi,byte ptr [rbp]
    mov eax,ecx
    shr eax,4
    lea edi,[rdi+rax+12]
    and ecx,15
    imul ecx,ecx,STEP
    sub ecx,512
    mov esi,5
    call voice
.advance:
    inc r12d
    cmp r12d,LENGTH/STEP
    jne .row
    call master
    # Release the temporary mixer pages. The renderer can reuse the same
    # address range later without keeping a second copy of the song resident.
    mov edi,offset synthbus+4095
    and edi,-4096
    mov esi,offset sine
    and esi,-4096
    sub esi,edi
    mov edx,4                               # MADV_DONTNEED
    mov eax,28                              # madvise
    syscall
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    pop rbp
    ret

# edi = note, ecx = gate in frames, esi = patch.
# xmm12 = attack state, xmm13 = attack pole, xmm14 = release slope.
# xmm15 is the stereo gain pair. r8,r10 are detuned running phases.
voice:
    push rbx
    push rbp
    push r12
    push r13
    mov r9d,[pitch+rdi*4]
    mov r11d,r9d
    mov eax,r9d
    shr eax,8
    add r9d,eax
    sub r11d,eax
    xor r8d,r8d
    xor r10d,r10d
    xor ebp,ebp
    xor r13d,r13d
    mov ebx,[pitch+rdi*4]
    mov edi,[smp_start]
    lea rdi,[synthbus+rdi*8]
    pxor xmm12,xmm12
    pxor xmm8,xmm8
    sf movss,xmm13,0.008
    sf movss,xmm14,0.001
    sf movss,xmm11,1.0
    test esi,esi
    jnz .not_pad
    sf movss,xmm13,0.00024
    sf movss,xmm14,0.00008333333
    sf movss,xmm15,0.062
    mov r8d,0x94800000
    mov r10d,0x60800000
    jmp .unison
.not_pad:
    cmp esi,1
    jne .not_bell
    sf movss,xmm14,0.0005
    sf movss,xmm15,0.105
    sf movss,xmm0,0.165
    test r12d,2
    je 1f
    movaps xmm1,xmm0
    movaps xmm0,xmm15
    movaps xmm15,xmm1
1:  unpcklps xmm15,xmm0
    sf movss,xmm9,930000000
    sf movss,xmm10,1
    jmp .note_loop
.not_bell:
    cmp esi,5
    je .drive
    cmp esi,4
    je .chip
    cmp esi,2
    jne .low
    sf movss,xmm15,0.179
    sf movss,xmm13,0.021
    sf movss,xmm14,0.0017
    mov r10d,0x48400000
    jmp .unison
.chip:
    sf movss,xmm13,0.033
    sf movss,xmm14,0.00072
    sf movss,xmm15,0.062
    sf movss,xmm10,1
    imul r13d,r12d,0x10000000
    jmp .unison
.drive:
    shr r9d,1
    shr r11d,1
    mov r10d,0x0cc00000
    xorps xmm9,xmm9
    sf movss,xmm13,0.046
    sf movss,xmm14,0.0017
    sf movss,xmm15,0.372
    jmp .unison
.low:
    add rdi,bassbus-synthbus
    sf movss,xmm15,0.362
    sf movss,xmm13,0.012
    sf movss,xmm14,0.0025
    mov eax,ebx
    shr eax,6
    add r9d,eax
    sub r11d,eax
    sf movss,xmm9,0.16
    test r15d,EDGE
    jz .unison
    sf movss,xmm9,0.71
    sf movss,xmm15,0.348
    xorps xmm5,xmm5
    xorps xmm6,xmm6
    sf movss,xmm7,1
    imul r13d,r12d,0x30000000
.unison:
    unpcklps xmm15,xmm15
.note_loop:
    add r8d,r9d
    add r10d,r11d
    add ebp,ebx
    cmp esi,1
    je .bell
    cmp esi,4
    je .pwm
    cmp esi,5
    je .fifths
    mov eax,r8d
    shr eax,20
    mov edx,r10d
    shr edx,20
    movss xmm0,[saw+rax*4]
    movss xmm1,[saw+rdx*4]
    unpcklps xmm0,xmm1
    cmp esi,3
    je .reese
    # Stereo pair of saws + centered fundamental. Vibrato and a second
    # pair of wider, octave-down oscillators on the lead.
    sinus xmm1,ebp
    unpcklps xmm1,xmm1
    mulps xmm1,[pair_half]
    addps xmm0,xmm1
    test esi,esi
    jz .gain
    add r13d,545819
    sinus xmm1,r13d
    cvtsi2ss xmm2,ebx
    mulss xmm2,xmm1
    sf mulss,xmm2,0.005
    cvtss2si edx,xmm2
    add r8d,edx
    add r10d,edx
    add ebp,edx
    # Keep a separate continuous octave-down phase, independent of vibrato.
    mov eax,ebx
    shr eax,1
    movd edx,xmm8
    add edx,eax
    movd xmm8,edx
    shr edx,20
    movss xmm1,[saw+rdx*4]
    sf mulss,xmm1,0.74
    unpcklps xmm1,xmm1
    addps xmm0,xmm1
    jmp .gain
.fifths:
    # Two detuned takes. Drive the root and a fifth together through a
    # saturator, then through a cabinet bandpass and a fast palm mute.
    .irp i,2,3
        imul eax,r8d,\i
        imul edx,r10d,\i
        shr eax,20
        shr edx,20
        movss xmm\i,[saw+rax*4]
        movss xmm1,[saw+rdx*4]
        unpcklps xmm\i,xmm1
    .endr
    vfmadd231ps xmm2,xmm3,[fifth_level]
    mulps xmm2,[drive_level]
    movaps xmm0,xmm2
    vfmadd213ps xmm2,xmm2,[ones]
    rsqrtps xmm2,xmm2
    mulps xmm0,xmm2
    subps xmm0,xmm8
    vfmadd231ps xmm8,xmm0,[cab_hi]
    subps xmm0,xmm9
    vfmadd231ps xmm9,xmm0,[cab_lo]
    movaps xmm0,xmm9
    mulps xmm15,[mute_decay]
    jmp .gain
.pwm:
    # Subtract two band-limited saws at a changing phase offset.
    sinus xmm0,r13d
    add r13d,247911
    sf mulss,xmm0,576000000
    sf addss,xmm0,1275000000
    cvtss2si eax,xmm0
    add eax,ebp
    shr eax,20
    mov edx,ebp
    shr edx,20
    movss xmm0,[saw+rdx*4]
    subss xmm0,[saw+rax*4]
    mulss xmm0,xmm10
    sf mulss,xmm10,0.999893
    unpcklps xmm0,xmm0
    jmp .gain
.bell:
    # Two-operator phase modulation with separate index and amplitude decay.
    lea eax,[rbp+rbp]
    shr eax,20
    movss xmm0,[sine+rax*4]
    mulss xmm0,xmm9
    sf mulss,xmm9,0.99946
    cvtss2si eax,xmm0
    add eax,ebp
    shr eax,20
    movss xmm0,[sine+rax*4]
    mulss xmm0,xmm10
    sf mulss,xmm10,0.999818
    unpcklps xmm0,xmm0
    jmp .gain
.reese:
    # Low-end remains mono. Moving cancellation in the two saws is driven
    # into a saturator over a clean, phase-locked sub.
    movaps xmm1,xmm0
    shufps xmm1,xmm1,0x55
    addss xmm0,xmm1
    mulss xmm0,xmm9
    sf mulss,xmm9,0.999968
    sinus xmm2,ebp
    movaps xmm1,xmm2
    sf mulss,xmm1,0.44
    addss xmm0,xmm1
    sf mulss,xmm0,2.1
    clip xmm0,xmm3
    sf mulss,xmm0,0.79
    addss xmm0,xmm2
    sf mulss,xmm0,0.64
    test r15d,EDGE
    jz 1f
    # Growl above the bass. The 7:2 phase modulation sidebands feed a
    # resonant state-variable filter. Sweep the cutoff three times per
    # bar, with a separate downward envelope at each new gate.
    sinus xmm3,r13d
    add r13d,178957
    sf mulss,xmm3,0.087
    sf addss,xmm3,0.14
    mulss xmm3,xmm7
    sf addss,xmm3,0.042
    lea eax,[rbp*8]
    sub eax,ebp
    sinus xmm1,eax
    mulss xmm1,xmm7
    sf mulss,xmm1,1798000000
    cvtss2si eax,xmm1
    lea eax,[rax+rbp*2]
    sinus xmm1,eax
    sf mulss,xmm7,0.999922
    vfmadd231ss xmm6,xmm3,xmm5
    subss xmm1,xmm6
    movaps xmm2,xmm5
    sf mulss,xmm2,0.57
    subss xmm1,xmm2
    vfmadd231ss xmm5,xmm1,xmm3
    movaps xmm1,xmm5
    sf mulss,xmm1,1.49
    clip xmm1,xmm2
    sf mulss,xmm1,0.4
    addss xmm0,xmm1
1:
    unpcklps xmm0,xmm0
.gain:
    movaps xmm1,xmm11
    subss xmm1,xmm12
    mulss xmm1,xmm13
    addss xmm12,xmm1
    cvtsi2ss xmm1,ecx
    mulss xmm1,xmm14
    minss xmm1,xmm12
    unpcklps xmm1,xmm1
    mulps xmm0,xmm15
    mulps xmm0,xmm1
    movq xmm1,[rdi]
    addps xmm0,xmm1
    movq [rdi],xmm0
    add rdi,8
    dec ecx
    jne .note_loop
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret

.section .rodata
.balign 16
pair_half: .float 0.5,0.5,0,0
.macro stereo name,val
\name: .float \val,\val,0,0
.endm
stereo tom_decay,0.99968
stereo fifth_level,0.70
stereo drive_level,5.8
stereo cab_hi,0.015
stereo cab_lo,0.39
stereo mute_decay,0.999932
stereo echo_fb,0.386
stereo echo_lp,0.47
stereo smooth,0.76
stereo room_send,0.225
stereo room_mix,0.31
stereo verb_drum,0.21
stereo hipass,0.00232
stereo loudness,1.06
stereo headroom,0.898
.text
master:
    xor ecx,ecx
    xor esi,esi
    pxor xmm8,xmm8
    pxor xmm9,xmm9
    pxor xmm10,xmm10
    pxor xmm11,xmm11
    pxor xmm12,xmm12
1:  movq xmm0,[synthbus+rcx*8]
    movq xmm1,[soundtrack+rcx*8]
    # Dotted eighth ping-pong with treble damping.
    movq xmm2,[delay+rsi*8]
    shufps xmm2,xmm2,0xe1
    subps xmm2,xmm8
    mulps xmm2,[echo_lp]
    addps xmm8,xmm2
    movaps xmm2,xmm8
    mulps xmm2,[echo_fb]
    addps xmm0,xmm2
    movq [delay+rsi*8],xmm0
    inc esi
    cmp esi,STEP*3
    jb 2f
    xor esi,esi
2:  # Asymmetric delay lengths mixed by a lossless mid/side transform.
    lea eax,[rcx-2411]
    lea edx,[rcx-3613]
    and eax,4095
    and edx,4095
    movss xmm2,[room+rax*8]
    movss xmm3,[room+rdx*8+4]
    unpcklps xmm2,xmm3
    movaps xmm3,xmm2
    subps xmm3,xmm9
    mulps xmm3,[pair_half]
    addps xmm9,xmm3
    movaps xmm3,xmm9
    haddps xmm3,xmm3
    movaps xmm4,xmm9
    hsubps xmm4,xmm4
    unpcklps xmm3,xmm4
    mulps xmm3,[pair_half]
    movaps xmm4,xmm1
    mulps xmm4,[verb_drum]
    addps xmm4,xmm0
    mulps xmm4,[room_send]
    addps xmm4,xmm3
    mov eax,ecx
    and eax,4095
    movq [room+rax*8],xmm4
    mulps xmm2,[room_mix]
    addps xmm0,xmm2
    # Kick sidechain, DC removal and a soft, bounded output stage.
    movq xmm2,[bassbus+rcx*8]
    addps xmm0,xmm2
    movss xmm2,[duck+rcx*4]
    sf mulss,xmm2,-0.83
    sf addss,xmm2,1
    unpcklps xmm2,xmm2
    mulps xmm0,xmm2
    # Soften the noise band, leaving the kick and snare attacks intact.
    subps xmm1,xmm11
    mulps xmm1,[smooth]
    addps xmm11,xmm1
    addps xmm0,xmm11
    subps xmm0,xmm10
    movaps xmm2,xmm0
    mulps xmm2,[hipass]
    addps xmm10,xmm2
    mulps xmm0,[loudness]
    movaps xmm2,xmm0
    mulps xmm2,xmm2
    addps xmm2,[ones]
    rsqrtps xmm2,xmm2
    mulps xmm0,xmm2
    subps xmm0,xmm12
    mulps xmm0,[smooth]
    addps xmm12,xmm0
    movaps xmm0,xmm12
    mulps xmm0,[headroom]
    cmp ecx,160
    jae 3f
    cvtsi2ss xmm1,ecx
    sf mulss,xmm1,0.00625
    jmp 4f
3:  cmp ecx,LENGTH-RATE*2
    jb 5f
    mov eax,LENGTH
    sub eax,ecx
    cvtsi2ss xmm1,eax
    sf mulss,xmm1,0.00001041666667
4:  unpcklps xmm1,xmm1
    mulps xmm0,xmm1
5:  movq [soundtrack+rcx*8],xmm0
    inc ecx
    cmp ecx,LENGTH
    jne 1b
    ret
