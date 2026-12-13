# A second entry point for the illustrated walkthrough. It can read the
# renderer's private buffers without adding a single hook to the demo.
.include "riptide.s"
.text
.global figures

.macro frame ms
    mov edi,(\ms)*(RATE/1000)
    call draw
.endm
.macro emit
    mov esi,offset pixels
    mov edx,PIXELS*4
    call write_all
.endm

figures:
    cld
    mov eax,16
    mov edi,1
    mov esi,0x5401                       # refuse raw binary on a terminal
    mov edx,offset event
    syscall
    test eax,eax
    jz .bad
    ldmxcsr [fast_mxcsr]
    call make_tables
    call init_stage

    # Black sun, left to right. Preserve the noise atlas across the
    # first pass. The regular scene call sets the sun and camera uniforms.
    frame 28610
    mov esi,offset cloud
    mov edi,offset synthbus
    mov ecx,1024*1024/2
    rep movsq
    xor eax,eax
    mov edi,offset cloud
    mov ecx,1024*1024/2
    rep stosq
    mov edi,offset fire_row
    call screen
    call finish
    emit
    mov esi,offset synthbus
    mov edi,offset cloud
    mov ecx,1024*1024/2
    rep movsq
    mov edi,offset fire_row
    call screen
    call finish
    emit
    frame 28610
    emit

    # Rain. Neither diagnostic pass writes the simulation or advances time.
    frame 68500
    mov dword ptr [halo],0
    mov edi,offset heights
    call screen
    call finish
    emit
    mov edi,offset slopes
    call screen
    call finish
    emit
    frame 68500
    emit

    # Swarm. Reuse the two low-resolution blurs already computed by draw.
    frame 14600
    mov ebx,[halo]
    mov dword ptr [halo],0
    mov edi,offset packrow
    call screen
    emit
    mov [halo],ebx
    mov edi,offset hdr
    xor eax,eax
    mov ecx,PIXELS*2
    rep stosq
    mov edi,offset packrow
    call screen
    emit
    frame 14600
    emit
    jmp .done

# Encode height as grey and signed x,y differences in red and green.
# Both still pass through the usual vignette and display curve.
.macro probe name,gradient
\name:
    imul edx,edi,PSTRIDE
    add rdx,[pool_now]
    raster
    splat ymm6,0.22
.Lprobe\@:
    .if \gradient
        vmovups ymm0,[rdx-4]
        vmovups ymm1,[rdx-PSTRIDE]
        vsubps ymm0,ymm0,[rdx+4]
        vsubps ymm1,ymm1,[rdx+PSTRIDE]
        splat ymm2,2.4
        vfmadd132ps ymm0,ymm6,ymm2
        vfmadd132ps ymm1,ymm6,ymm2
        splat ymm2,0.92
    .else
        splat ymm0,0.85
        vfmadd132ps ymm0,ymm6,[rdx]
        vmovaps ymm1,ymm0
        vmovaps ymm2,ymm0
    .endif
    put8 rsi,ymm0,ymm1,ymm2,ymm3,ymm4,ymm5,ymm7
    add rdx,32
    advance .Lprobe\@
.endm
probe heights,0
probe slopes,1
