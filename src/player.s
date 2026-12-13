# SDL is used for desktop/audio I/O and worker primitives.
# The same scene function handles real time, stills and offline movies.
.section .rodata
name:          .asciz "RIPTIDE  /  64K"
usage:         .ascii "RIPTIDE   /   x86-64 Linux   /   64K\n"
               .ascii "  ./riptide [-w] [-m] [-s milliseconds] [-n frames]\n"
               .ascii "  -w  windowed     -m  silent     -s  seek     -n  frame limit\n"
               .ascii "  -v fps   write raw RGBA 960x540 to stdout (1-120 fps)\n"
               .ascii "  -a       write stereo 48000 Hz f32le to stdout\n"
               .ascii "  Redirect binary output to a file or pipe. Both modes accept -s.\n"
               .ascii "  Space pause   Left/Right skip   R restart   F fullscreen   Esc quit\n"
usage_end:
no_cpu:        .ascii "Riptide needs AVX2 and FMA.\n"
no_cpu_end:
no_audio:      .ascii "Riptide: no audio device. Continuing silently.\n"
no_audio_end:
newln:         .byte 10
.p2align 3
spec:          .long RATE
               .short 0x8120              # AUDIO_F32LSB
               .byte 2,0
               .short 512,0
               .long 0
               .quad mix_audio,0
.section .data
screen_flags:  .long 0x1001               # SDL_WINDOW_FULLSCREEN_DESKTOP
frame_limit:   .long -1
.section .bss
.p2align 6
pixels:        .skip PIXELS*4
position:      .skip 4
audio_pos:     .skip 4
device:        .skip 4
mute:          .skip 4
paused:        .skip 4
fps:           .skip 4
counter:       .skip 8
frequency:     .skip 8
subsample:     .skip 8
win:           .skip 8
renderer:      .skip 8
texture:       .skip 8
event:         .skip 64

.text
.global _start
_start:
    cld
    mov r12d,[rsp]
    lea r13,[rsp+16]
    mov eax,1
    cpuid
    and ecx,0x18001000                      # OSXSAVE, AVX and FMA
    cmp ecx,0x18001000
    jne .noavx
    xor ecx,ecx
    xgetbv
    and eax,6
    cmp eax,6
    jne .noavx
    mov eax,7
    xor ecx,ecx
    cpuid
    test ebx,32
    jz .noavx
    ldmxcsr [fast_mxcsr]
    xor r14d,r14d
.parse:
    dec r12d
    jz .parsed
    mov rdi,[r13]
    add r13,8
    cmp byte ptr [rdi],'-'
    jne .bad
    movzx ebx,byte ptr [rdi+1]
    test bl,bl
    jz .bad
    cmp byte ptr [rdi+2],0
    jne .bad
    cmp bl,'h'
    je .help
    cmp bl,'w'
    je .windowed
    cmp bl,'m'
    je .mute
    cmp bl,'a'
    je .sound
    dec r12d
    jz .bad
    mov rdi,[r13]
    add r13,8
    xor eax,eax
.digit:
    movzx ecx,byte ptr [rdi]
    sub ecx,'0'
    cmp ecx,9
    ja .bad
    cmp eax,10000000
    ja .bad
    imul eax,eax,10
    add eax,ecx
    inc rdi
    cmp byte ptr [rdi],0
    jne .digit
    cmp bl,'s'
    je .seek
    test eax,eax
    jz .bad
    cmp bl,'n'
    je .num
    cmp bl,'v'
    jne .bad
    cmp eax,120
    ja .bad
    mov [fps],eax
    jmp .parse
.windowed:
    mov dword ptr [screen_flags],0
    jmp .parse
.mute:
    inc dword ptr [mute]
    jmp .parse
.sound:
    inc r14d
    jmp .parse
.seek:
    cmp eax,LENGTH/48
    jae .bad
    imul eax,eax,48
    mov [position],eax
    jmp .parse
.num:
    mov [frame_limit],eax
    jmp .parse
.parsed:
    mov eax,[fps]
    test r14d,r14d
    jz 1f
    test eax,eax
    jnz .bad
    cmp dword ptr [frame_limit],-1
    jne .bad
    inc eax
1:  test eax,eax
    jz 2f
    # Keep raw samples and pixels out of the user's terminal.
    mov eax,16
    mov edi,1
    mov esi,0x5401                           # TCGETS
    mov edx,offset event
    syscall
    test eax,eax
    jz .bad
2:
    call make_tables
    test r14d,r14d
    jz .visual
    call compose
    mov eax,[position]
    shl eax,3
    lea rsi,[soundtrack+rax]
    mov edx,LENGTH*8
    sub edx,eax
    call write_all
    jmp .done
.visual:
    call init_stage
    cmp dword ptr [fps],0
    je .live
    # In capture mode, compute time from the integer frame number.
    call start_workers
    mov ebx,[position]
    xor ebp,ebp
.record:
    mov edi,[position]
    call draw
    mov esi,offset pixels
    mov edx,PIXELS*4
    call write_all
    inc ebp
    cmp ebp,[frame_limit]
    jae .end_record
    mov eax,ebp
    imul rax,rax,RATE
    xor edx,edx
    div dword ptr [fps]
    add eax,ebx
    mov [position],eax
    cmp eax,LENGTH
    jb .record
.end_record:
    call stop_workers
    jmp .done
.live:
    mov edi,0x20                            # SDL_INIT_VIDEO
    call SDL_Init
    test eax,eax
    jnz .sdl_fail
    cmp dword ptr [mute],0
    jne .picture
    mov edi,0x10
    call SDL_InitSubSystem
    test eax,eax
    jnz .silent
    xor edi,edi
    xor esi,esi
    mov edx,offset spec
    xor ecx,ecx
    xor r8d,r8d
    call SDL_OpenAudioDevice
    test eax,eax
    jz .silent
    mov [device],eax
    call compose
    jmp .picture
.silent:
    mov esi,offset no_audio
    mov edx,no_audio_end-no_audio
    call notice
.picture:
    mov edi,offset name
    mov esi,0x2fff0000                       # SDL_WINDOWPOS_CENTERED
    mov edx,esi
    mov ecx,W
    mov r8d,H
    mov r9d,[screen_flags]
    or r9d,0x2020                            # high DPI + resizable
    call SDL_CreateWindow
    mov [win],rax
    test rax,rax
    jz .sdl_fail
    mov rdi,rax
    mov esi,-1
    mov edx,6                                # accelerated + vsync
    call SDL_CreateRenderer
    test rax,rax
    jnz .have_renderer
    mov rdi,[win]
    mov esi,-1
    xor edx,edx
    call SDL_CreateRenderer
    test rax,rax
    jz .sdl_fail
.have_renderer:
    mov [renderer],rax
    mov rdi,rax
    mov esi,W
    mov edx,H
    call SDL_RenderSetLogicalSize
    test eax,eax
    jnz .sdl_fail
    mov rdi,[renderer]
    mov esi,0x16762004                       # SDL_PIXELFORMAT_ABGR8888
    mov edx,1                                # streaming
    mov ecx,W
    mov r8d,H
    call SDL_CreateTexture
    mov [texture],rax
    test rax,rax
    jz .sdl_fail
    mov rdi,rax
    mov esi,1
    call SDL_SetTextureScaleMode
    xor edi,edi
    call SDL_ShowCursor
    call start_workers
    call SDL_GetPerformanceFrequency
    mov [frequency],rax
    call sync_clock
    xor ebp,ebp
    xor r12d,r12d
.events:
    mov edi,offset event
    call SDL_PollEvent
    test eax,eax
    jz .tick
    cmp dword ptr [event],0x100
    je .exit
    cmp dword ptr [event],0x200
    je .window_event
    cmp dword ptr [event],0x300
    jne .events
    cmp byte ptr [event+13],0
    jne .events
    mov ecx,[event+20]                       # SDL_Keysym.sym
    cmp ecx,27
    je .exit
    cmp ecx,'q'
    je .exit
    cmp ecx,' '
    je .toggle
    cmp ecx,'f'
    je .full
    cmp ecx,0x40000044
    je .full
    xor eax,eax
    cmp ecx,'r'
    je .skip
    mov eax,[position]
    xor edx,edx
    mov esi,PART
    div esi
    cmp ecx,0x4000004f
    je .forward
    cmp ecx,0x40000050
    jne .events
    sub eax,1
    sbb edx,edx
    not edx
    and eax,edx
    jmp .set_part
.forward:
    inc eax
    cmp eax,PARTS
    jae .exit
.set_part:
    imul eax,eax,PART
.skip:
    mov [position],eax
    jmp .changed
.toggle:
    xor dword ptr [paused],1
.changed:
    call sync_clock
    mov ebp,1
    jmp .events
.full:
    mov rdi,[win]
    xor dword ptr [screen_flags],0x1001
    mov esi,[screen_flags]
    call SDL_SetWindowFullscreen
    mov ebp,1
    jmp .events
.window_event:
    cmp byte ptr [event+12],3                # exposed
    je 1f
    cmp byte ptr [event+12],6                # size changed
    jne .events
1:  mov ebp,1
    jmp .events
.tick:
    cmp dword ptr [paused],0
    je .time
    test ebp,ebp
    jz .again
    jmp .frame
.time:
    # Integrate the high-resolution timer, carrying fractions of a sample.
    # A gentle correction follows the audio cursor through long passages
    # without quantizing every camera move to a 512-sample callback.
    call SDL_GetPerformanceCounter
    mov rdx,rax
    sub rax,[counter]
    mov [counter],rdx
    imul rax,rax,RATE
    add rax,[subsample]
    xor edx,edx
    div qword ptr [frequency]
    mov [subsample],rdx
    mov ecx,[position]
    add rax,rcx
    cmp dword ptr [device],0
    je .sample
    mov esi,[audio_pos]
    mov rdx,rsi
    sub rdx,rax
    sub rdx,256
    lea rdi,[rdx+2048]
    cmp rdi,4096
    ja .relock
    sar rdx,4
    add rax,rdx
    jmp .monotone
.relock:
    mov rax,rsi
.monotone:
    cmp rax,rcx
    cmovl rax,rcx
.sample:
    cmp rax,LENGTH
    jae .exit
    mov [position],eax
.frame:
    xor ebp,ebp
    mov edi,[position]
    call draw
    mov rdi,[texture]
    xor esi,esi
    mov edx,offset pixels
    mov ecx,W*4
    call SDL_UpdateTexture
    test eax,eax
    jnz .sdl_fail
    mov rdi,[renderer]
    call SDL_RenderClear
    mov rdi,[renderer]
    mov rsi,[texture]
    xor edx,edx
    xor ecx,ecx
    call SDL_RenderCopy
    test eax,eax
    jnz .sdl_fail
    mov rdi,[renderer]
    call SDL_RenderPresent
    inc r12d
    cmp r12d,[frame_limit]
    jae .exit
    cmp dword ptr [paused],0
    jne .again
    # Cap unthrottled renderers at about 120 fps.
    call SDL_GetTicks64
    mov rdx,rax
    sub rax,r15
    mov r15,rdx
    cmp rax,8
    jae .events
    mov edi,8
    sub edi,eax
    add r15,rdi
    call SDL_Delay
    jmp .events
.again:
    mov edi,25
    call SDL_Delay
    jmp .events
.exit:
    call stop_workers
    mov edi,[device]
    test edi,edi
    jz 1f
    call SDL_CloseAudioDevice
1:  mov rdi,[texture]
    call SDL_DestroyTexture
    mov rdi,[renderer]
    call SDL_DestroyRenderer
    mov rdi,[win]
    call SDL_DestroyWindow
    call SDL_Quit
.done:
    xor edi,edi
exit_group:
    mov eax,231
    syscall
.bad:
    mov edi,2
    jmp .print_usage
.help:
    mov edi,1
.print_usage:
    mov esi,offset usage
    mov edx,usage_end-usage
    mov eax,1
    syscall
    dec edi
    jmp exit_group
.noavx:
    mov esi,offset no_cpu
    mov edx,no_cpu_end-no_cpu
    jmp .error
.sdl_fail:
    call SDL_GetError
    mov rsi,rax
    xor edx,edx
1:  cmp byte ptr [rsi+rdx],0
    je 2f
    inc edx
    jmp 1b
2:  call notice
    mov esi,offset newln
    mov edx,1
.error:
    call notice
    mov edi,1
    jmp exit_group
notice:
    mov edi,2
    mov eax,1
    syscall
    ret

write_all:
    mov edi,1
1:  mov eax,1
    syscall
    cmp eax,-4
    je 1b
    test eax,eax
    jle .ioerror
    add rsi,rax
    sub edx,eax
    jne 1b
    ret
.ioerror:
    mov edi,1
    jmp exit_group

sync_clock:
    sub rsp,8
    mov edi,[device]
    test edi,edi
    jz 1f
    mov esi,1
    call SDL_PauseAudioDevice
    mov eax,[position]
    mov [audio_pos],eax
    mov edi,[device]
    mov esi,[paused]
    call SDL_PauseAudioDevice
1:  call SDL_GetTicks64
    mov r15,rax
    call SDL_GetPerformanceCounter
    mov [counter],rax
    mov qword ptr [subsample],0
    add rsp,8
    ret

# Callback copies the premixed track. Leave a silent pad after the last bar.
mix_audio:
    mov rdi,rsi
    mov ecx,edx
    shr ecx,3
    mov eax,[audio_pos]
    cmp eax,LENGTH
    jae 1f
    lea rsi,[soundtrack+rax*8]
    add eax,ecx
    rep movsq
    mov [audio_pos],eax
    ret
1:  xor eax,eax
    rep stosq
    ret
