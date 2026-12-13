# A fixed crew takes strips from a shared counter. Jobs are strictly separated
# by the completion semaphore. The main thread always works alongside them.
.section .bss
.p2align 6
row_next:    .skip 64
row_end:     .skip 4
row_size:    .skip 4
job:         .skip 8
wake:        .skip 8
ready:       .skip 8
nworkers:    .skip 8
threads:     .skip 8*(THREADS-1)
.text
start_workers:
    push rbx
    xor edi,edi
    call SDL_CreateSemaphore
    mov [wake],rax
    test rax,rax
    jz 2f
    xor edi,edi
    call SDL_CreateSemaphore
    mov [ready],rax
    test rax,rax
    jz 2f
    xor ebx,ebx
1:  mov edi,offset worker
    mov esi,offset name
    xor edx,edx
    call SDL_CreateThread
    test rax,rax
    jz 2f
    mov [threads+rbx*8],rax
    inc ebx
    mov [nworkers],ebx
    cmp ebx,THREADS-1
    jb 1b
2:  pop rbx
    ret

worker:
    sub rsp,8
1:  mov rdi,[wake]
    call SDL_SemWait
    cmp qword ptr [job],0
    jz 2f
    call consume
    mov rdi,[ready]
    call SDL_SemPost
    jmp 1b
2:  xor eax,eax
    add rsp,8
    ret

stop_workers:
    push rbx
    mov qword ptr [job],0
    mov ebx,[nworkers]
    test ebx,ebx
    jz 3f
1:  mov rdi,[wake]
    call SDL_SemPost
    dec ebx
    jne 1b
2:  mov rdi,[threads+rbx*8]
    xor esi,esi
    call SDL_WaitThread
    inc ebx
    cmp ebx,[nworkers]
    jb 2b
3:  mov rdi,[ready]
    call SDL_DestroySemaphore
    mov rdi,[wake]
    call SDL_DestroySemaphore
    pop rbx
    ret

# rdi = row routine, esi = number of rows, edx = rows per work unit
screen:
    mov esi,H
    mov edx,4
parallel:
    push rbx
    vzeroupper
    mov [job],rdi
    mov [row_end],esi
    mov [row_size],edx
    mov dword ptr [row_next],0
    mov ebx,[nworkers]
    test ebx,ebx
    jz 2f
1:  mov rdi,[wake]
    call SDL_SemPost
    dec ebx
    jne 1b
2:  call consume
    mov ebx,[nworkers]
    test ebx,ebx
    jz 4f
3:  mov rdi,[ready]
    call SDL_SemWait
    dec ebx
    jne 3b
4:  pop rbx
    ret

# Private convention for a row: edi = y. Preserve only r12d and r13d.
consume:
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15
    sub rsp,8
    ldmxcsr [fast_mxcsr]
1:  mov r12d,[row_size]
    lock xadd [row_next],r12d
    cmp r12d,[row_end]
    jae 3f
    mov r13d,[row_size]
    add r13d,r12d
    cmp r13d,[row_end]
    cmova r13d,[row_end]
2:  mov edi,r12d
    call [job]
    inc r12d
    cmp r12d,r13d
    jb 2b
    jmp 1b
3:  vzeroupper
    add rsp,8
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
