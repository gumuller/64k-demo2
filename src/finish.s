# Floating point light diffusion, highlight compression and scanout.
# The two small images are surrounded by a black gutter. This lets all the
# blur taps straddle the screen edges, including at the four corners.
.equ GW,W/4
.equ GH,H/4
.equ GSTRIDE,(GW+16)*16
.equ GSIZE,GSTRIDE*(GH+16)
.section .rodata
.balign 32
packorder: .long 0,4,1,5,2,6,3,7
opaq:      .fill 8,4,0xff000000
lramp:     .float 0.375,0.375,0.375,0.375,0.125,0.125,0.125,0.125
rramp:     .float 0.125,0.125,0.125,0.125,0.375,0.375,0.375,0.375
.section .bss
.balign 64
gstore:    .skip GSIZE*3
.equ glow0,gstore+GSTRIDE*8+128
.equ glow1,glow0+GSIZE
.equ glow2,glow1+GSIZE
fade:      .skip 4
flare:     .skip 4
halo:      .skip 4

.text
finish:
    sub rsp,8
    mov edi,offset downsample
    mov esi,GH
    mov edx,4
    call parallel
    # Kawase passes at increasing distances, retaining the tighter halo.
    mov edi,offset diffuse
    mov esi,GH
    mov edx,4
    call parallel
    mov edi,offset diffuse2
    mov esi,GH
    mov edx,4
    call parallel
    mov edi,offset packrow
    add rsp,8
    jmp screen

downsample:
    imul eax,edi,W*64
    lea rsi,[hdr+rax]
    imul eax,edi,GSTRIDE
    lea rdi,[glow0+rax]
    mov ecx,W/8
    splat ymm6,0.0625
1:  .irp i,0,1,2,3
        vmovaps ymm\i,[rsi+32*\i]
        vaddps ymm\i,ymm\i,[rsi+32*\i+W*16]
        vaddps ymm\i,ymm\i,[rsi+32*\i+W*32]
        vaddps ymm\i,ymm\i,[rsi+32*\i+W*48]
    .endr
    vaddps ymm0,ymm0,ymm1
    vaddps ymm2,ymm2,ymm3
    vperm2f128 ymm1,ymm0,ymm2,0x20
    vperm2f128 ymm2,ymm0,ymm2,0x31
    vaddps ymm1,ymm1,ymm2
    vmulps ymm1,ymm1,ymm6
    vmovaps [rdi],ymm1
    add rsi,128
    add rdi,32
    dec ecx
    jne 1b
    ret

.macro blurrow src,dst,x,y
    imul eax,edi,GSTRIDE
    lea rsi,[\src+rax]
    mov ecx,GW/2
1:  vmovups ymm0,[rsi-GSTRIDE*\y-16*\x]
    vaddps ymm0,ymm0,[rsi-GSTRIDE*\y+16*\x]
    vaddps ymm0,ymm0,[rsi+GSTRIDE*\y-16*\x]
    vaddps ymm0,ymm0,[rsi+GSTRIDE*\y+16*\x]
    vf vmulps,ymm0,ymm0,0.125
    vmovaps ymm1,ymm0
    vmovups ymm2,[rsi-16*\x]
    vaddps ymm2,ymm2,[rsi+16*\x]
    vaddps ymm2,ymm2,[rsi-GSTRIDE*\y]
    vaddps ymm2,ymm2,[rsi+GSTRIDE*\y]
    vf vfmadd231ps,ymm1,ymm2,0.125
    vf vmulps,ymm1,ymm1,0.75
    vmovaps ymm3,ymm1
    splat ymm2,0.25
    vfmadd231ps ymm3,ymm2,[rsi]
    vmovaps [rsi+\dst-\src],ymm3
    add rsi,32
    dec ecx
    jne 1b
    ret
.endm
diffuse:
    blurrow glow0,glow1,1,1
diffuse2:
    blurrow glow1,glow2,3,2

# Four pixels per loop. Bilinear 4x upsampling, vignette and filmic curve.
packrow:
    imul eax,edi,W*4
    lea rsi,[hdr+rax*4]
    lea rdx,[pixels+rax]
    lea eax,[rdi+2]
    mov ecx,eax
    shr eax,2
    and ecx,3
    imul eax,eax,GSTRIDE
    lea rax,[glow1+rax-GSTRIDE]
    vcvtsi2ss xmm8,xmm8,ecx
    vbroadcastss ymm8,xmm8
    vf vmulps,ymm8,ymm8,0.25
    vf vaddps,ymm8,ymm8,0.125
    sub edi,H/2
    imul edi,edi
    vcvtsi2ss xmm9,xmm9,edi
    vbroadcastss ymm9,xmm9
    vf vmulps,ymm9,ymm9,-0.0000046
    vf vaddps,ymm9,ymm9,1.12
    splat ymm10,-0.00000177
    splat ymm11,-478
    vx ymm12,fade
    vf vmulps,ymm12,ymm12,269
    vx ymm13,flare
    vx ymm14,halo
    vf vmulps,ymm15,ymm14,0.817
    vxorps ymm7,ymm7,ymm7
    mov ecx,W/4
1:  vmovups ymm0,[rax]
    vmovups ymm1,[rax+GSTRIDE]
    vmulps ymm0,ymm0,ymm14
    vmulps ymm1,ymm1,ymm14
    vfmadd231ps ymm0,ymm15,[rax+GSIZE]
    vfmadd231ps ymm1,ymm15,[rax+GSIZE+GSTRIDE]
    vsubps ymm1,ymm1,ymm0
    vfmadd231ps ymm0,ymm1,ymm8
    vperm2f128 ymm1,ymm0,ymm0,0x00
    vperm2f128 ymm2,ymm0,ymm0,0x11
    vsubps ymm7,ymm7,ymm1
    vsubps ymm2,ymm2,ymm1
    vmovaps ymm0,ymm1
    vfmadd231ps ymm0,ymm7,[lramp]
    vmovaps ymm7,ymm1
    vfmadd231ps ymm1,ymm2,[rramp]
    vmulps ymm4,ymm11,ymm11
    vfmadd213ps ymm4,ymm10,ymm9
    vf vaddps,ymm11,ymm11,4
    .irp i,0,1
        vaddps ymm\i,ymm\i,[rsi+32*\i]
        vfmadd213ps ymm\i,ymm4,ymm13
        vf vmaxps,ymm\i,ymm\i,0.000001
        vf vaddps,ymm2,ymm\i,0.75
        vrcpps ymm2,ymm2
        vmulps ymm\i,ymm\i,ymm2
        vrsqrtps ymm2,ymm\i
        vmulps ymm\i,ymm\i,ymm2
        vf vsubps,ymm\i,ymm\i,0.052
        vmulps ymm\i,ymm\i,ymm12
        vcvtps2dq ymm\i,ymm\i
    .endr
    vpackssdw ymm0,ymm0,ymm1
    vextracti128 xmm1,ymm0,1
    vpunpcklqdq xmm2,xmm0,xmm1
    vpunpckhqdq xmm3,xmm0,xmm1
    vpackuswb xmm0,xmm2,xmm3
    vpor xmm0,xmm0,[opaq]
    vmovaps [rdx],xmm0
    add rsi,64
    add rdx,16
    add rax,16
    dec ecx
    jne 1b
    ret
