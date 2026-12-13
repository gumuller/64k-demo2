# Exercise the real event loop, including changes while paused. Only
# SDL_PollEvent is wrapped, and only in this test build. Let SDL deliver
# its own window events before feeding it the next synthetic keystroke.
.include "riptide.s"
.section .rodata
.equ RIGHT,0x4000004f
.equ LEFT,0x40000050
.equ F11,0x40000044
.equ DESKTOP,0x1001
# Expected scene, pause state, window flags, then key (zero draws a frame).
script:
    .long 5,0,0,' '
    .long 5,1,0,0
    .long 5,1,0,RIGHT
    .long 6,1,0,0
    .long 6,1,0,LEFT
    .long 5,1,0,0
    .long 5,1,0,'f'
    .long 5,1,DESKTOP,0
    .long 5,1,DESKTOP,F11
    .long 5,1,0,'r'
    .long 0,1,0,0
    .long 0,1,0,LEFT
    .long 0,1,0,' '
    .long 0,0,0,0
    .long 0,0,0,0
    .long 0,0,0,' '
    .long 0,1,0,RIGHT
    .long 1,1,0,0
    .long 1,1,0,'q'
script_end:
.section .data
next_key: .quad script
.text
.global __wrap_SDL_PollEvent
__wrap_SDL_PollEvent:
    push rdi
    call __real_SDL_PollEvent
    pop rdi
    test eax,eax
    jnz .pending
    mov rsi,[next_key]
    cmp rsi,offset script_end
    jae .unexpected
    mov eax,[position]
    xor edx,edx
    mov ecx,PART
    div ecx
    cmp eax,[rsi]
    jne .unexpected
    mov eax,[paused]
    cmp eax,[rsi+4]
    jne .unexpected
    mov eax,[screen_flags]
    cmp eax,[rsi+8]
    jne .unexpected
    add qword ptr [next_key],16
    mov eax,[rsi+12]
    test eax,eax
    jz .pending
    mov dword ptr [rdi],0x300
    mov byte ptr [rdi+13],0
    mov [rdi+20],eax
    mov eax,1
.pending:
    ret
.unexpected:
    sub esi,offset script
    shr esi,4
    lea edi,[rsi+10]
    jmp exit_group
