# Additive sprites with subpixel centers. xmm0 and xmm1 are screen x and y.
# xmm2 = linear RGB energy. The caller keeps xmm8..15 across both routines.
# The two-by-two footprint is bilinear and conserves energy during motion.
.text
speck:
    vcvttss2si eax,xmm0
    vcvttss2si edx,xmm1
    cmp eax,W-1
    jae .miss
    cmp edx,H-1
    jae .miss
    vcvtsi2ss xmm3,xmm3,eax
    vcvtsi2ss xmm4,xmm4,edx
    vsubss xmm0,xmm0,xmm3
    vsubss xmm1,xmm1,xmm4
    imul edx,edx,W
    add eax,edx
    shl eax,4
    vbroadcastss xmm0,xmm0
    vbroadcastss ymm1,xmm1
    vmulps xmm4,xmm2,xmm0
    vsubps xmm5,xmm2,xmm4
    vinsertf128 ymm5,ymm5,xmm4,1
    vmulps ymm1,ymm1,ymm5
    vsubps ymm5,ymm5,ymm1
    vaddps ymm5,ymm5,[hdr+rax]
    vaddps ymm1,ymm1,[hdr+rax+W*16]
    vmovups [hdr+rax],ymm5
    vmovups [hdr+rax+W*16],ymm1
.miss:
    vzeroupper
    ret

# r8d = integer radius. Quartic falloff gives larger particles a soft edge.
# Additional scratch: edi, esi, r9d, r10d. Destination is clipped as a unit.
mote:
    vcvttss2si eax,xmm0
    vcvttss2si edx,xmm1
    sub eax,r8d
    sub edx,r8d
    lea r9d,[r8+r8+1]
    mov esi,W
    sub esi,r9d
    cmp eax,esi
    ja .miss
    mov esi,H
    sub esi,r9d
    cmp edx,esi
    ja .miss
    vcvtsi2ss xmm3,xmm3,eax
    vcvtsi2ss xmm4,xmm4,edx
    vsubss xmm0,xmm3,xmm0
    vsubss xmm1,xmm4,xmm1
    imul edx,edx,W
    add eax,edx
    shl eax,4
    add eax,offset hdr
    vcvtsi2ss xmm3,xmm3,r8d
    vmulss xmm3,xmm3,xmm3
    vrcpss xmm3,xmm3,xmm3
    mov r10d,r9d
1:  vmulss xmm4,xmm1,xmm1
    vmovaps xmm5,xmm0
    mov edi,eax
    mov esi,r9d
2:  vmovaps xmm6,xmm5
    vfmadd213ss xmm6,xmm5,xmm4
    vfnmadd213ss xmm6,xmm3,[rip+ones]
    vmaxss xmm6,xmm6,[rip+zeros]
    vmulss xmm6,xmm6,xmm6
    vmulss xmm6,xmm6,xmm6
    vbroadcastss xmm6,xmm6
    vfmadd213ps xmm6,xmm2,[rdi]
    vmovaps [rdi],xmm6
    add edi,16
    vaddss xmm5,xmm5,[rip+ones]
    dec esi
    jne 2b
    add eax,W*16
    vaddss xmm1,xmm1,[rip+ones]
    dec r10d
    jne 1b
    ret

# Anamorphic star glint centered on a projected sprite.
# xmm8,9 = x,y. xmm10 = RGB. xmm11 = length scale. Destroys ecx,esi,edi.
glint:
    mov ecx,-224
1:  vcvtsi2ss xmm3,xmm3,ecx
    vdivss xmm4,xmm3,xmm11
    vmulss xmm4,xmm4,xmm4
    sf movss,xmm5,1.0
    vaddss xmm4,xmm4,xmm5
    vrcpss xmm4,xmm4,xmm4
    vbroadcastss xmm4,xmm4
    vmulps xmm2,xmm4,xmm10
    vaddss xmm0,xmm8,xmm3
    vmovaps xmm1,xmm9
    call speck
    inc ecx
    cmp ecx,225
    jne 1b
    mov r8d,11
    vmovaps xmm0,xmm8
    vmovaps xmm1,xmm9
    vmovaps xmm2,xmm10
    call mote
    mov r8d,37
    vmovaps xmm0,xmm8
    vmovaps xmm1,xmm9
    vmovaps xmm2,xmm10
    sf movss,xmm3,0.12
    vbroadcastss xmm3,xmm3
    vmulps xmm2,xmm2,xmm3
    jmp mote

.macro randf reg
    imul ebx,ebx,1664525
    add ebx,1013904223
    mov eax,ebx
    shr eax,8
    vcvtsi2ss \reg,\reg,eax
    sf mulss,\reg,5.960464477539063e-8
.endm
