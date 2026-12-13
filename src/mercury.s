# VIII. Mercury. The isosurface sum((r / distance)^4) = 1 has a continuous
# analytic normal. Ray march it a second time from a mirrored eye to get
# the reflection in the floor. All twelve sources are independently animated.
.equ BLOBS,12
.section .bss
.balign 64
blob_xyzr: .skip 16*BLOBS
bulge:     .skip 4
elongate:  .skip 4
coil:      .skip 4
spin:      .skip 4
twist:     .skip 4
.text
# Filter the two square waves separately. Inverse footprint shrinks
# quadratically towards grazing angles, so the checks blur to their mean.
# u and v are measured in pairs of tiles. The result replaces u.
.macro checks u,v,d,t,incidence,rate
    vmulps \d,\incidence,\incidence
    vf vmulps,\d,\d,\rate
    .irp c,\u,\v
        vf vsubps,\c,\c,0.25
        vroundps \t,\c,8
        vsubps \c,\c,\t
        absv \c,\c
        vf vsubps,\c,\c,0.25
        vmulps \c,\c,\d
        vf vmaxps,\c,\c,-1
        vminps \c,\c,[ones]
    .endr
    vfnmadd213ps \u,\v,[ones]
    vf vmulps,\u,\u,0.5
.endm
mercury:
    sub rsp,8
    value halo,0.158
    movss xmm0,[phase]
    sf mulss,xmm0,112
    cvtss2si eax,xmm0
    mov [spin],eax
    sf mulss,xmm0,1.35
    lookup xmm1,xmm0
    lookup xmm2,xmm0,1024
    sf mulss,xmm1,0.42
    sf addss,xmm1,1.55
    movss [elongate],xmm1
    sf mulss,xmm2,0.23
    sf addss,xmm2,0.6
    movss [bulge],xmm2
    sf mulss,xmm0,-2.16
    cvtss2si eax,xmm0
    mov [twist],eax
    sf mulss,xmm0,0.47
    lookup xmm1,xmm0
    sf mulss,xmm1,0.31
    movss [coil],xmm1
    mov edi,offset blob_xyzr
    xor ecx,ecx
.move:
    imul edx,ecx,341
    add edx,[spin]
    mov eax,edx
    and eax,4095
    movss xmm0,[sine+rax*4]
    movaps xmm2,xmm0
    add eax,1024
    and eax,4095
    movss xmm1,[sine+rax*4]
    mulss xmm0,[elongate]
    sf mulss,xmm1,1.10
    sf addss,xmm1,4.62
    mulss xmm2,[coil]
    lea eax,[rdx*2]
    add eax,[twist]
    and eax,4095
    movss xmm3,[sine+rax*4]
    mulss xmm3,[bulge]
    addss xmm2,xmm3
    sf addss,xmm2,0.30
    lea eax,[rdx+rdx*4]
    sub eax,[twist]
    and eax,4095
    movss xmm3,[sine+rax*4]
    sf mulss,xmm3,0.094
    sf addss,xmm3,0.472
    movss xmm4,[kick]
    sf mulss,xmm4,0.051
    addss xmm3,xmm4
    mulss xmm3,xmm3
    movss [rdi],xmm0
    movss [rdi+4],xmm2
    movss [rdi+8],xmm1
    movss [rdi+12],xmm3
    add edi,16
    inc ecx
    cmp ecx,BLOBS
    jne .move
    mov edi,offset mercury_row
    call screen
    add rsp,8
    ret

# (ymm9,10,11) is a unit vector. ymm12 is distance, ymm13 eye height and
# ymm14 the far clip. Output color in (ymm0,1,2), hit mask in ymm3.
bubble_trace:
    mov edx,85
.seek_surface:
    vmulps ymm0,ymm9,ymm12
    vmovaps ymm1,ymm13
    vfmadd231ps ymm1,ymm10,ymm12
    vmulps ymm2,ymm11,ymm12
    mov edi,offset blob_xyzr
    vxorps ymm8,ymm8,ymm8
.field:
    vbroadcastss ymm3,[rdi]
    vbroadcastss ymm4,[rdi+4]
    vbroadcastss ymm5,[rdi+8]
    vbroadcastss ymm6,[rdi+12]
    vsubps ymm3,ymm0,ymm3
    vsubps ymm4,ymm1,ymm4
    vsubps ymm5,ymm2,ymm5
    vmulps ymm3,ymm3,ymm3
    vfmadd231ps ymm3,ymm4,ymm4
    vfmadd231ps ymm3,ymm5,ymm5
    vrcpps ymm3,ymm3
    vmulps ymm3,ymm3,ymm6
    vfmadd231ps ymm8,ymm3,ymm3
    add edi,16
    cmp edi,offset blob_xyzr+16*BLOBS
    jne .field
    # r_min (F^-1/4 - 1) is a conservative distance to the surface.
    vrsqrtps ymm3,ymm8
    vsqrtps ymm3,ymm3
    vsubps ymm3,ymm3,[ones]
    splat ymm4,0.009
    vcmplt_oqps ymm4,ymm4,ymm3
    vcmplt_oqps ymm5,ymm12,ymm14
    vandps ymm4,ymm4,ymm5
    vmovmskps eax,ymm4
    test eax,eax
    je .test_hit
    vandps ymm3,ymm3,ymm4
    vf vfmadd231ps,ymm12,ymm3,0.374
    dec edx
    jne .seek_surface
.test_hit:
    splat ymm3,0.91
    vcmplt_oqps ymm3,ymm3,ymm8
    vcmplt_oqps ymm4,ymm12,ymm14
    vandps ymm3,ymm3,ymm4
    vmovmskps eax,ymm3
    test eax,eax
    jnz .normal
    vxorps ymm0,ymm0,ymm0
    vxorps ymm1,ymm1,ymm1
    vxorps ymm2,ymm2,ymm2
    ret
.normal:
    sub rsp,128
    vmovups [rsp],ymm3
    vxorps ymm12,ymm12,ymm12
    vxorps ymm13,ymm13,ymm13
    vxorps ymm14,ymm14,ymm14
    mov edi,offset blob_xyzr
1:  vbroadcastss ymm3,[rdi]
    vbroadcastss ymm4,[rdi+4]
    vbroadcastss ymm5,[rdi+8]
    vbroadcastss ymm6,[rdi+12]
    vsubps ymm3,ymm0,ymm3
    vsubps ymm4,ymm1,ymm4
    vsubps ymm5,ymm2,ymm5
    vmulps ymm7,ymm3,ymm3
    vfmadd231ps ymm7,ymm4,ymm4
    vfmadd231ps ymm7,ymm5,ymm5
    vrcpps ymm7,ymm7
    vmulps ymm6,ymm6,ymm7
    vmulps ymm6,ymm6,ymm6
    vmulps ymm6,ymm6,ymm7
    vfmadd231ps ymm12,ymm3,ymm6
    vfmadd231ps ymm13,ymm4,ymm6
    vfmadd231ps ymm14,ymm5,ymm6
    add edi,16
    cmp edi,offset blob_xyzr+16*BLOBS
    jne 1b
    # Keep the isosurface intercept while the normal is normalized.
    vmovups [rsp+32],ymm0
    vmovups [rsp+64],ymm1
    vmovups [rsp+96],ymm2
    vmulps ymm0,ymm12,ymm12
    vfmadd231ps ymm0,ymm13,ymm13
    vfmadd231ps ymm0,ymm14,ymm14
    vrsqrtps ymm0,ymm0
    vmulps ymm12,ymm12,ymm0
    vmulps ymm13,ymm13,ymm0
    vmulps ymm14,ymm14,ymm0
    vmulps ymm0,ymm12,ymm9
    vfmadd231ps ymm0,ymm13,ymm10
    vfmadd231ps ymm0,ymm14,ymm11
    vaddps ymm8,ymm0,[ones]
    sat ymm8,ymm8
    vmulps ymm8,ymm8,ymm8
    vaddps ymm0,ymm0,ymm0
    vfnmadd213ps ymm12,ymm0,ymm9
    vfnmadd213ps ymm13,ymm0,ymm10
    vfnmadd213ps ymm14,ymm0,ymm11

    # Soft occlusion by other lobes. Compare the squared distance to the
    # reflected ray with each radius. This darkens concave joins.
    vmovups ymm0,[rsp+32]
    vmovups ymm1,[rsp+64]
    vmovups ymm2,[rsp+96]
    vmovaps ymm15,[ones]
    mov edi,offset blob_xyzr
.occ:
    vbroadcastss ymm3,[rdi]
    vbroadcastss ymm4,[rdi+4]
    vbroadcastss ymm5,[rdi+8]
    vsubps ymm3,ymm3,ymm0
    vsubps ymm4,ymm4,ymm1
    vsubps ymm5,ymm5,ymm2
    vmulps ymm6,ymm3,ymm12
    vfmadd231ps ymm6,ymm4,ymm13
    vfmadd231ps ymm6,ymm5,ymm14
    vmulps ymm7,ymm3,ymm3
    vfmadd231ps ymm7,ymm4,ymm4
    vfmadd231ps ymm7,ymm5,ymm5
    vfnmadd231ps ymm7,ymm6,ymm6
    vbroadcastss ymm4,[rdi+12]
    vsubps ymm7,ymm7,ymm4
    vf vmulps,ymm7,ymm7,6
    vf vaddps,ymm7,ymm7,0.225
    vf vmaxps,ymm7,ymm7,0.039
    splat ymm5,0.115
    vcmplt_oqps ymm5,ymm5,ymm6
    vminps ymm7,ymm7,ymm15
    vblendvps ymm15,ymm15,ymm7,ymm5
    add edi,16
    cmp edi,offset blob_xyzr+16*BLOBS
    jne .occ
    # Trace the reflected ray to the tiled plane.
    splat ymm3,1.61
    vsubps ymm3,ymm3,ymm1
    vf vmaxps,ymm4,ymm13,0.001
    vdivps ymm3,ymm3,ymm4
    vfmadd231ps ymm0,ymm3,ymm12
    vfmadd231ps ymm2,ymm3,ymm14
    vf vmulps,ymm0,ymm0,0.81
    vf vmulps,ymm2,ymm2,0.81
    vx ymm1,phase
    vf vfmadd231ps,ymm2,ymm1,0.13
    checks ymm0,ymm2,ymm3,ymm4,ymm13,58
    vf vmulps,ymm4,ymm13,2.1
    vf vsubps,ymm4,ymm4,0.32
    sat ymm4,ymm4
    vmulps ymm0,ymm0,ymm4
    vmovups [rsp+32],ymm0
    # A compact white light above and to the left.
    vf vmulps,ymm0,ymm12,-0.6
    vf vfnmadd231ps,ymm0,ymm13,0.64
    vf vfnmadd231ps,ymm0,ymm14,0.48
    vmaxps ymm0,ymm0,[zeros]
    .rept 7
    vmulps ymm0,ymm0,ymm0
    .endr
    vf vmulps,ymm0,ymm0,11
    vmovups [rsp+64],ymm0
    # Reflections of a cold overhead softbox, two amber light strips
    # and a dark floor. The rim catches light at grazing angles.
    vf vaddps,ymm3,ymm13,0.52
    vmulps ymm3,ymm3,ymm3
    vf vaddps,ymm3,ymm3,0.009
    vrcpps ymm3,ymm3
    vf vmulps,ymm3,ymm3,0.009
    vmulps ymm4,ymm3,ymm3
    vmulps ymm4,ymm4,ymm4
    vmulps ymm4,ymm4,ymm4
    vf vmulps,ymm5,ymm12,0.62
    vaddps ymm5,ymm5,ymm13
    vf vfmadd231ps,ymm5,ymm14,0.17
    vf vsubps,ymm5,ymm5,0.31
    vmulps ymm5,ymm5,ymm5
    vf vaddps,ymm5,ymm5,0.0021
    vrcpps ymm5,ymm5
    vf vmulps,ymm5,ymm5,0.0021
    vmulps ymm5,ymm5,ymm5
    vf vaddps,ymm6,ymm13,0.025
    vmulps ymm6,ymm6,ymm6
    vf vaddps,ymm6,ymm6,0.00036
    vrcpps ymm6,ymm6
    vf vmulps,ymm6,ymm6,0.00036
    vf vsubps,ymm7,ymm14,0.59
    vmulps ymm7,ymm7,ymm7
    vf vaddps,ymm7,ymm7,0.0012
    vrcpps ymm7,ymm7
    vf vmulps,ymm7,ymm7,0.0012
    vmulps ymm7,ymm7,ymm7
    vaddps ymm4,ymm4,ymm7
    vf vmulps,ymm0,ymm3,0.068
    vf vfmadd231ps,ymm0,ymm4,2.52
    vf vfmadd231ps,ymm0,ymm5,4.28
    vf vfmadd231ps,ymm0,ymm6,0.69
    vf vfmadd231ps,ymm0,ymm8,0.048
    vf vmulps,ymm1,ymm3,0.76
    vf vfmadd231ps,ymm1,ymm4,3.83
    vf vfmadd231ps,ymm1,ymm5,1.12
    vf vfmadd231ps,ymm1,ymm6,0.121
    vf vfmadd231ps,ymm1,ymm8,0.14
    vf vmulps,ymm2,ymm3,1.43
    vf vfmadd231ps,ymm2,ymm4,4.92
    vf vfmadd231ps,ymm2,ymm5,0.095
    vf vfmadd231ps,ymm2,ymm6,0.04
    vf vfmadd231ps,ymm2,ymm8,0.32
    vmovups ymm3,[rsp+32]
    vf vfmadd231ps,ymm0,ymm3,0.128
    vf vfmadd231ps,ymm1,ymm3,0.168
    vf vfmadd231ps,ymm2,ymm3,0.22
    .irp i,0,1,2
        vaddps ymm\i,ymm\i,[rsp+64]
        vmulps ymm\i,ymm\i,ymm15
    .endr
    vmovups ymm3,[rsp]
    add rsp,128
    ret

mercury_row:
    sub rsp,256
    raster
    vf vaddps,ymm15,ymm15,65
    vmovups [rsp+32],ymm15
.cast_glass:
    vmovups [rsp],ymm14
    vmulps ymm0,ymm14,ymm14
    vfmadd231ps ymm0,ymm15,ymm15
    vf vaddps,ymm0,ymm0,378225
    vrsqrtps ymm11,ymm0
    vmulps ymm9,ymm11,ymm14
    vmulps ymm10,ymm11,ymm15
    vf vmulps,ymm11,ymm11,615
    vf vmaxps,ymm0,ymm10,0.001
    vrcpps ymm0,ymm0
    vf vmulps,ymm0,ymm0,1.61
    vmovups [rsp+64],ymm0
    vf vminps,ymm14,ymm0,6.9
    vxorps ymm13,ymm13,ymm13
    splat ymm12,2.71
    call bubble_trace
    vmovups [rsp+96],ymm0
    vmovups [rsp+128],ymm1
    vmovups [rsp+160],ymm2
    vmovups [rsp+192],ymm3
    vmovups ymm12,[rsp+64]
    splat ymm14,6.9
    vcmplt_oqps ymm4,ymm12,ymm14
    vandnps ymm4,ymm3,ymm4
    vmovmskps eax,ymm4
    test eax,eax
    jz .no_reflect
    vxorps ymm10,ymm10,[signbit]
    splat ymm13,3.22
    call bubble_trace
    vxorps ymm10,ymm10,[signbit]
    jmp .waterline
.no_reflect:
    vxorps ymm3,ymm3,ymm3
.waterline:
    vf vmulps,ymm4,ymm10,-0.97
    vf vaddps,ymm4,ymm4,0.69
    vmulps ymm4,ymm4,ymm4
    vandps ymm4,ymm4,ymm3
    # Backdrop and polished checkerboard, fading to fog at the horizon.
    vmovups ymm12,[rsp+64]
    vmulps ymm5,ymm9,ymm12
    vmulps ymm6,ymm11,ymm12
    vf vmulps,ymm5,ymm5,0.81
    vf vmulps,ymm6,ymm6,0.81
    vx ymm7,phase
    vf vfmadd231ps,ymm6,ymm7,0.13
    checks ymm5,ymm6,ymm7,ymm8,ymm10,858
    vf vmulps,ymm6,ymm10,4
    sat ymm6,ymm6
    vmulps ymm5,ymm5,ymm6
    vf vmulps,ymm5,ymm5,0.068
    vf vaddps,ymm5,ymm5,0.014
    vmulps ymm7,ymm10,ymm10
    vf vaddps,ymm7,ymm7,0.0085
    vrcpps ymm7,ymm7
    vf vfmadd231ps,ymm5,ymm7,0.00095
    vf vmulps,ymm6,ymm9,-0.77
    vf vaddps,ymm6,ymm6,0.56
    vf vmulps,ymm7,ymm9,0.84
    vf vaddps,ymm7,ymm7,0.48
    vmulps ymm7,ymm7,ymm7
    vmulps ymm7,ymm7,ymm5
    vf vmulps,ymm8,ymm5,0.54
    vmulps ymm6,ymm6,ymm5
    vf vmulps,ymm6,ymm6,1.6
    vfmadd213ps ymm0,ymm4,ymm7
    vfmadd213ps ymm1,ymm4,ymm8
    vfmadd213ps ymm2,ymm4,ymm6
    vmovups ymm3,[rsp+192]
    vblendvps ymm0,ymm0,[rsp+96],ymm3
    vblendvps ymm1,ymm1,[rsp+128],ymm3
    vblendvps ymm2,ymm2,[rsp+160],ymm3
    put8 rsi,ymm0,ymm1,ymm2,ymm3,ymm4,ymm5,ymm6
    vmovups ymm14,[rsp]
    vmovups ymm15,[rsp+32]
    vf vaddps,ymm14,ymm14,8
    add rsi,128
    dec ecx
    jne .cast_glass
    add rsp,256
    ret
