# The wordmark is a set of original outlines in a 232 x 40 design grid.
# Rasterize with odd-even crossings, then build a signed chamfer field.
.section .rodata
outlines:
    .byte 11, 0,0, 31,0, 38,7, 38,19, 31,26, 39,40, 25,40, 18,27, 12,27, 12,40, 0,40
    .byte  6, 12,10, 24,10, 26,12, 26,15, 24,17, 12,17
    .byte  4, 41,0, 53,0, 53,40, 41,40
    .byte  8, 56,0, 87,0, 94,7, 94,21, 87,28, 68,28, 68,40, 56,40
    .byte  6, 68,10, 80,10, 82,12, 82,16, 80,18, 68,18
    .byte  8, 97,0, 137,0, 137,11, 123,11, 123,40, 111,40, 111,11, 97,11
    .byte  4, 140,0, 152,0, 152,40, 140,40
    .byte  6, 155,0, 185,0, 193,8, 193,32, 185,40, 155,40
    .byte  6, 167,10, 178,10, 181,13, 181,27, 178,30, 167,30
    .byte 12, 196,0, 232,0, 232,10, 208,10, 208,15, 229,15, 229,25, 208,25, 208,30, 232,30, 232,40, 196,40
    .byte 0

# Reflected sky and horizon. RGB values in linear light.
.balign 16
steel:
    .float 4.7,7,8,0
    .float 0.245,0.59,1.0,0
    .float 0.032,0.122,0.42,0
    .float 0.003,0.026,0.138,0
    .float 0.013,0.079,0.344,0
    .float 0.016,0.239,0.64,0
    .float 0.145,0.455,1.06,0
    .float 0.291,0.681,1.15,0
    .float 0.75,1.48,2.4,0
    .float 2.26,3.98,5.25,0
    .float 0.001,0.001,0.003,0
    .float 0.005,0.008,0.023,0
    .float 0.022,0.009,0.049,0
    .float 0.139,0.011,0.085,0
    .float 0.43,0.02,0.065,0
    .float 0.77,0.042,0.016,0
    .float 1.37,0.132,0.014,0
    .float 2.1,0.32,0.052,0
    .float 3.7,1.21,0.21,0
    .float 5.65,2.38,0.96,0
    .float 8,6,3,0
edge_white: .float 1.68,2.8,3.5,0
edge_blue:  .float 0.006,0.041,0.154,0
edge_black: .float 0.0015,0.003,0.008,0
edge_gold:  .float 4.6,2.6,0.957,0
edge_glint: .float 5.2,6.14,8,0
# Rotated four-point subpixel pattern. The slant is applied after sampling.
subxy: .float -0.375,-0.125, 0.125,-0.375, -0.125,0.375, 0.375,0.125
.section .bss
.balign 64
logo_bits: .skip 2048*512
logo_d:    .skip 2048*512
metal:     .skip 320*16
scale_inv: .skip 4
logo_mix:  .skip 4
shine:     .skip 4
wave_off:  .skip 4
.text
make_logo:
    push rbp
    push rbx
    mov esi,offset outlines
.poly:
    movzx ebx,byte ptr [rsi]
    inc esi
    test ebx,ebx
    jz .fill
    lea ebp,[rsi+rbx*2-2]
    movzx edi,word ptr [rbp]
.edge:
    movzx edx,word ptr [rsi]
    mov eax,edi
    mov edi,edx
    add esi,2
    cmp eax,edx
    jbe 1f
    xchg eax,edx
1:  movzx ecx,ah
    movzx r8d,dl
    shr edx,8
    sub edx,ecx
    jz .end_edge
    lea ecx,[rcx*8+96]
    shl ecx,11
    movzx eax,al
    sub r8d,eax
    lea r9d,[rax*8+96]
    shl r9d,12
    shl r8d,12
    mov r10d,edx
    mov eax,r8d
    cdq
    idiv r10d
    mov r8d,eax
    sar eax,1
    add r9d,eax
    add r9d,2048
    shl r10d,3
2:  mov eax,r9d
    sar eax,12
    xor byte ptr [logo_bits+rcx+rax],1
    add r9d,r8d
    add ecx,2048
    dec r10d
    jne 2b
.end_edge:
    dec ebx
    jne .edge
    jmp .poly
.fill:
    xor eax,eax
    xor ecx,ecx
1:  xor al,[logo_bits+rcx]
    mov [logo_bits+rcx],al
    mov byte ptr [logo_d+rcx],120
    inc ecx
    cmp ecx,2048*512
    jne 1b
    # Propagate 3-4 chamfer distances in the two opposite directions.
    mov edi,2048
    mov esi,1
    call chamfer
    mov edi,2048*511-1
    mov rsi,-1
    call chamfer
    mov ecx,2048*512
2:  cmp byte ptr [logo_bits+rcx-1],0
    jne 3f
    neg byte ptr [logo_d+rcx-1]
3:  dec ecx
    jnz 2b
    # Expand the gradient with 16 samples between stops.
    xor ecx,ecx
4:  mov eax,ecx
    and eax,-16
    movaps xmm0,[steel+rax]
    movaps xmm1,[steel+rax+16]
    subps xmm1,xmm0
    mov edx,ecx
    and edx,15
    cvtsi2ss xmm2,edx
    sf mulss,xmm2,0.0625
    shufps xmm2,xmm2,0
    mulps xmm1,xmm2
    addps xmm1,xmm0
    mov eax,ecx
    shl eax,4
    movaps [metal+rax],xmm1
    inc ecx
    cmp ecx,320
    jne 4b
    pop rbx
    pop rbp
    ret

chamfer:
    mov ecx,2048*510
    mov rbp,rsi
    neg rbp
    mov rbx,rbp
    shl rbx,11
1:  mov al,[logo_bits+rdi]
    cmp al,[logo_bits+rdi+rbp]
    jne 2f
    cmp al,[logo_bits+rdi+rbx]
    jne 2f
    lea r8,[rdi+rbx]
    movzx eax,byte ptr [logo_d+rdi+rbp]
    movzx edx,byte ptr [logo_d+r8]
    cmp eax,edx
    cmova eax,edx
    add eax,3
    movzx r9d,byte ptr [logo_d+r8+rbp]
    movzx edx,byte ptr [logo_d+r8+rsi]
    cmp r9d,edx
    cmova r9d,edx
    add r9d,4
    cmp eax,r9d
    cmova eax,r9d
    cmp al,[logo_d+rdi]
    jae 4f
    jmp 3f
2:  mov al,1
3:  mov [logo_d+rdi],al
4:  add rdi,rsi
    dec ecx
    jne 1b
    ret

# Draw the title in perspective, with a moving environment and bevel.
wordmark:
    sub rsp,8
    movss xmm0,[phase]
    cmp dword ptr [part_num],0
    je 1f
    sf movss,xmm0,32
    subss xmm0,[phase]
1:  movaps xmm7,xmm0
    sf movss,xmm1,25
    subss xmm1,xmm0
    sf mulss,xmm1,0.25
    maxss xmm1,[zeros]
    minss xmm1,[ones]
    movss [logo_mix],xmm1
    movaps xmm1,xmm0
    sf mulss,xmm1,0.005
    sf addss,xmm1,0.934
    movss xmm2,[kick]
    sf mulss,xmm2,0.016
    addss xmm1,xmm2
    sf movss,xmm2,4
    subss xmm2,xmm0
    maxss xmm2,[zeros]
    mulss xmm2,xmm2
    sf mulss,xmm2,0.038
    subss xmm1,xmm2
    sf movss,xmm2,2.6666667
    divss xmm2,xmm1
    movss [scale_inv],xmm2
    movss xmm1,[phase]
    sf mulss,xmm1,237
    cvttss2si eax,xmm1
    mov [wave_off],eax
    movss xmm1,[phase]
    sf mulss,xmm1,0.094
    roundss xmm2,xmm1,9
    subss xmm1,xmm2
    sf mulss,xmm1,1380
    sf subss,xmm1,210
    movss [shine],xmm1
    mov edi,offset logo_row
    mov esi,216
    mov edx,3
    call parallel
    movss xmm0,[logo_mix]
    ucomiss xmm0,[zeros]
    jbe 1f
    movss xmm8,[shine]
    sf movss,xmm9,160
    divss xmm9,[scale_inv]
    sf subss,xmm9,246
    andps xmm9,[absmask]
    sf movss,xmm11,11
    movaps xmm10,[edge_glint]
    vbroadcastss xmm2,xmm0
    mulps xmm10,xmm2
    call glint
    call subline
1:  add rsp,8
    ret

logo_row:
    add edi,138
    imul eax,edi,W*16
    lea rsi,[hdr+rax]
    sub edi,246
    cvtsi2ss xmm2,edi
    movss xmm1,[scale_inv]
    vmulss xmm0,xmm2,xmm1
    cvtss2si ebx,xmm0
    cmp ebx,-220
    jl .no_logo
    cmp ebx,220
    jg .no_logo
    sub rsp,32
    xor r10d,r10d
1:  vaddss xmm0,xmm2,[subxy+r10+4]
    mulss xmm0,xmm1
    cvtss2si ebx,xmm0
    mov [rsp+r10],ebx
    sf mulss,xmm0,0.28
    sf addss,xmm0,1024
    movss xmm3,[subxy+r10]
    sf subss,xmm3,480
    vfmadd231ss xmm0,xmm3,xmm1
    sf mulss,xmm0,65536
    cvtss2si eax,xmm0
    mov [rsp+r10+4],eax
    add r10d,8
    cmp r10d,32
    jne 1b
    sf mulss,xmm1,65536
    cvtss2si r8d,xmm1
    xor edi,edi
    xor ecx,ecx
    movss xmm7,[logo_mix]
    sf mulss,xmm7,0.25
    vbroadcastss xmm7,xmm7
    movss xmm8,[shine]
.logopix:
    movaps xmm10,[rsi]
    xorps xmm11,xmm11
    xor r10d,r10d
.logo_sample:
    mov edx,[rsp+r10+4]
    add edx,edi
    sar edx,16
    cmp edx,2047
    ja .logo_next
    mov ebx,[rsp+r10]
    lea ebp,[rbx+256]
    shl ebp,11
    add edx,ebp
    movsx eax,byte ptr [logo_d+rdx]
    cmp eax,-48
    jl .logo_next
    movaps xmm0,[edge_black]
    cmp eax,-27
    jl .extrude
    cmp eax,-20
    jl .blue
    cmp eax,-4
    jl .ink
    movaps xmm0,[edge_white]
    cmp eax,8
    jl .lit
    cmp eax,36
    jge .reflect
    # Bevel illumination from a finite-difference normal.
    movsx eax,byte ptr [logo_d+rdx+4096]
    movsx r9d,byte ptr [logo_d+rdx-4096]
    sub eax,r9d
    movsx r9d,byte ptr [logo_d+rdx+2]
    movsx edx,byte ptr [logo_d+rdx-2]
    sub r9d,edx
    lea eax,[r9+rax*2]
    add eax,36
    imul eax,eax
    cvtsi2ss xmm1,eax
    sf mulss,xmm1,0.000038
    shufps xmm1,xmm1,0
    mulps xmm0,xmm1
    jmp .lit
.reflect:
    imul eax,ecx,9
    add eax,[wave_off]
    and eax,4095
    movss xmm0,[sine+rax*4]
    sf mulss,xmm0,10
    cvtss2si eax,xmm0
    lea eax,[rax+rbx+160]
    xor edx,edx
    test eax,eax
    cmovs eax,edx
    mov edx,319
    cmp eax,edx
    cmova eax,edx
    shl eax,4
    movaps xmm0,[metal+rax]
.lit:
    cvtsi2ss xmm1,ecx
    subss xmm1,xmm8
    mulss xmm1,xmm1
    sf addss,xmm1,180
    rcpss xmm1,xmm1
    sf mulss,xmm1,72
    shufps xmm1,xmm1,0
    mulps xmm1,[edge_glint]
    addps xmm0,xmm1
    jmp .ink
.extrude:
    cmp byte ptr [logo_d+rdx-31*2048+7],-14
    jl .logo_next
    jmp .ink
.blue:
    movaps xmm0,[edge_blue]
.ink:
    subps xmm0,xmm10
    addps xmm11,xmm0
.logo_next:
    add r10d,8
    cmp r10d,32
    jne .logo_sample
    vfmadd231ps xmm10,xmm11,xmm7
    movaps [rsi],xmm10
    add edi,r8d
    add rsi,16
    inc ecx
    cmp ecx,W
    jne .logopix
    add rsp,32
.no_logo:
    ret

# A small, widely tracked, hand-set pixel face. Five columns, low bit on top.
.section .rodata
alphabet:
    .byte 0,0,0,0,0                   # space
    .byte 126,9,9,9,126               # A
    .byte 127,73,73,73,54             # B
    .byte 62,65,65,65,34              # C
    .byte 127,65,65,65,62             # D
    .byte 127,73,73,73,65             # E
    .byte 127,9,9,9,1                 # F
    .byte 62,65,65,81,114             # G
    .byte 127,8,8,8,127               # H
    .byte 0,65,127,65,0               # I
    .byte 32,64,65,63,1               # J
    .byte 127,8,20,34,65              # K
    .byte 127,64,64,64,64             # L
    .byte 127,2,12,2,127              # M
    .byte 127,4,8,16,127              # N
    .byte 62,65,65,65,62              # O
    .byte 127,9,9,9,6                 # P
    .byte 62,65,81,33,94              # Q
    .byte 127,9,25,41,70              # R
    .byte 38,73,73,73,50              # S
    .byte 1,1,127,1,1                 # T
    .byte 63,64,64,64,63              # U
    .byte 31,32,64,32,31              # V
    .byte 127,32,24,32,127            # W
    .byte 99,20,8,20,99               # X
    .byte 3,4,120,4,3                 # Y
    .byte 97,81,73,69,67              # Z
    .byte 62,73,73,73,48              # 6
    .byte 24,20,18,127,16             # 4
    .byte 20,8,62,8,20                # *
tagline: .ascii "A [\\K INTRO"
greet:   .ascii "LONG LIVE THE SCENE"
.text
subline:
    movss xmm0,[phase]
    sf subss,xmm0,2
    maxss xmm0,[zeros]
    sf mulss,xmm0,0.5
    minss xmm0,[ones]
    mulss xmm0,[logo_mix]
    vbroadcastss xmm0,xmm0
    movaps xmm6,[edge_white]
    mulps xmm6,xmm0
    mov esi,offset tagline
    mov edx,11
    cmp dword ptr [part_num],0
    je 1f
    mov esi,offset greet
    mov edx,19
1:  imul eax,edx,11
    neg eax
    add eax,W/2+6
    shl eax,4
    lea rdi,[hdr+rax+W*16*344]
    mov r8,rdi
.glyph:
    movzx eax,byte ptr [rsi]
    sub eax,64
    jns 1f
    xor eax,eax
1:  lea eax,[rax+rax*4+alphabet]
    mov ecx,5
.column:
    movzx ebx,byte ptr [rax]
    mov rbp,rdi
    mov r9d,7
1:  shr ebx,1
    jnc 2f
    .irp j,0,16,W*16,W*16+16
        movaps xmm1,[rbp+\j]
        addps xmm1,xmm6
        movaps [rbp+\j],xmm1
    .endr
2:  add rbp,W*32
    dec r9d
    jnz 1b
    inc eax
    add rdi,32
    dec ecx
    jnz .column
    add rdi,192
    inc esi
    dec edx
    jne .glyph
    # Tapered amber rules and three notches.
    lea rdi,[rdi+W*16*7+16*12]
    lea r8,[r8+W*16*7-16*25]
    movaps xmm1,[edge_gold]
    mulps xmm1,xmm0
    mov ecx,118
1:  cvtsi2ss xmm2,ecx
    sf mulss,xmm2,0.008474576
    mulss xmm2,xmm2
    shufps xmm2,xmm2,0
    mulps xmm2,xmm1
    mov eax,ecx
    cmp eax,98
    jb 2f
    and eax,7
    cmp eax,3
    jb 3f
    mov edx,-3*W*16
4:  movsxd rsi,edx
    movaps xmm3,[r8+rsi]
    addps xmm3,xmm2
    movaps [r8+rsi],xmm3
    movaps xmm3,[rdi+rsi]
    addps xmm3,xmm2
    movaps [rdi+rsi],xmm3
    add edx,W*16
    cmp edx,3*W*16
    jle 4b
    jmp 3f
2:  movaps xmm3,[r8]
    addps xmm3,xmm2
    addps xmm2,[rdi]
    movaps [rdi],xmm2
    movaps [r8],xmm3
3:  add rdi,16
    sub r8,16
    dec ecx
    jne 1b
    ret

# A copper-coloured sine scroller. The font lookup is the same as for the
# subtitle, but every column rides two different travelling sine waves.
.section .rodata
greetz: .ascii "GREETZ TO THE CODERS ] PIXEL ARTISTS ] TRACKER CREWS ] AND YOU"
greetz_end:
.balign 16
bands:
    .float 2.51,4.14,6.20,0
    .float 0.06,0.64,1.71,0
    .float 0.22,0.93,1.46,0
    .float 1.12,2.24,2.83,0
    .float 0.84,0.13,0.04,0
    .float 1.89,0.57,0.09,0
    .float 4.65,2.77,0.87,0
.text
scroll:
    cmp dword ptr [part_num],10
    jne .scroll_end
    movss xmm0,[phase]
    sf subss,xmm0,8
    sf mulss,xmm0,-119
    sf addss,xmm0,960
    movaps xmm8,xmm0
    movss xmm13,[phase]
    sf mulss,xmm13,247
    movss xmm14,[phase]
    sf mulss,xmm14,-325
    mov r15d,offset greetz
.scroll_char:
    sf ucomiss,xmm8,960
    jae .scroll_end
    sf ucomiss,xmm8,-16
    jb .scroll_space
    movzx eax,byte ptr [r15]
    sub eax,64
    js .scroll_space
    lea r14d,[rax+rax*4+alphabet]
    mov r13d,5
.scroll_col:
    movaps xmm0,xmm8
    sf mulss,xmm0,6.9
    addss xmm0,xmm13
    lookup xmm9,xmm0
    sf mulss,xmm9,15
    movaps xmm0,xmm8
    sf mulss,xmm0,11
    addss xmm0,xmm14
    lookup xmm0,xmm0
    sf mulss,xmm0,6
    addss xmm9,xmm0
    sf addss,xmm9,435
    sf movss,xmm12,958
    subss xmm12,xmm8
    minss xmm12,xmm8
    sf mulss,xmm12,0.009
    maxss xmm12,[zeros]
    minss xmm12,[ones]
    mulss xmm12,xmm12
    vbroadcastss xmm12,xmm12
    movzx ebx,byte ptr [r14]
    xor ebp,ebp
.scroll_cell:
    shr ebx,1
    jnc .scroll_blank
    vmulps xmm10,xmm12,[bands+rbp]
    mov ecx,4
1:  .irp i,0,1,2
        movaps xmm0,xmm8
        .if \i
            sf addss,xmm0,\i
        .endif
        movaps xmm1,xmm9
        movaps xmm2,xmm10
        call speck
    .endr
    sf addss,xmm9,1
    dec ecx
    jne 1b
    jmp .scroll_continue
.scroll_blank:
    sf addss,xmm9,4
.scroll_continue:
    add ebp,16
    cmp ebp,7*16
    jb .scroll_cell
    sf addss,xmm8,3
    inc r14d
    dec r13d
    jne .scroll_col
    sf subss,xmm8,15
.scroll_space:
    sf addss,xmm8,21
    inc r15d
    cmp r15d,offset greetz_end
    jb .scroll_char
.scroll_end:
    ret

# Sample the same field on a three-texel lattice, then eject the lit samples
# into the star tunnel. Running the local clock backwards reassembles the logo.
.section .bss
break_t:  .skip 4
break_t2: .skip 4
break_v:  .skip 4
break_a:  .skip 4
.text
shatter:
    movss xmm0,[phase]
    cmp dword ptr [part_num],0
    je 1f
    sf movss,xmm0,32
    subss xmm0,[phase]
1:  sf subss,xmm0,21
    ucomiss xmm0,[zeros]
    jbe .intact
    sf mulss,xmm0,0.1
    movss [break_t],xmm0
    movaps xmm1,xmm0
    mulss xmm1,xmm1
    movss [break_t2],xmm1
    sf mulss,xmm1,1220
    sf mulss,xmm0,54
    addss xmm1,xmm0
    movss [break_v],xmm1
    sf movss,xmm0,1.04
    subss xmm0,[break_t]
    maxss xmm0,[zeros]
    sf movss,xmm1,1
    subss xmm1,[logo_mix]
    mulss xmm0,xmm1
    sf mulss,xmm0,3.8
    movss [break_a],xmm0
    mov ebx,0x76540
    mov ebp,-160
.fragment_row:
    cvtsi2ss xmm12,ebp
    movaps xmm13,xmm12
    sf mulss,xmm13,0.28
    divss xmm12,[scale_inv]
    mov r14d,-928
    lea r15d,[rbp+256]
    shl r15d,11
.fragment:
    movsxd rax,r14d
    cmp byte ptr [logo_d+rax+r15+1024],0
    jl .no_fragment
    randf xmm8
    randf xmm9
    randf xmm10
    randf xmm11
    # Scatter on a turning disk. A continuous spread of angular speeds
    # breaks up the rectangular silhouette as the letters dissolve.
    sf mulss,xmm8,4096
    movaps xmm0,xmm10
    sf mulss,xmm0,1780
    vfmadd231ss xmm8,xmm0,[break_t]
    lookup xmm0,xmm8,1024
    lookup xmm8,xmm8
    sf mulss,xmm9,0.70
    sf addss,xmm9,0.045
    mulss xmm9,[break_v]
    mulss xmm8,xmm9
    mulss xmm9,xmm0
    cvtsi2ss xmm0,r14d
    subss xmm0,xmm13
    divss xmm0,[scale_inv]
    mulss xmm10,[break_t2]
    sf mulss,xmm10,3.6
    sf addss,xmm10,1
    vfmadd231ss xmm8,xmm10,xmm0
    vfmadd231ss xmm9,xmm10,xmm12
    sf addss,xmm8,480
    sf addss,xmm9,246
    mulss xmm11,xmm11
    mulss xmm11,xmm11
    sf addss,xmm11,0.042
    mulss xmm11,[break_a]
    vbroadcastss xmm2,xmm11
    mov eax,r14d
    and eax,3
    shl eax,4
    vmulps xmm2,xmm2,[twinkle+rax]
    movaps xmm0,xmm8
    movaps xmm1,xmm9
    test ebx,0x3f00
    jne 2f
    mov r8d,4
    call mote
    jmp .no_fragment
2:  call speck
.no_fragment:
    add r14d,3
    cmp r14d,928
    jl .fragment
    add ebp,3
    cmp ebp,160
    jl .fragment_row
.intact:
    ret
