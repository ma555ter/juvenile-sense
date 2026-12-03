section .data
    global cell_i
    cell_i:
        dd 1        ; +0  phase
        dd 1        ; +4  mod_4
        dd 0        ; +8  direction
        dd 0        ; +12 entropy_arrow
        dd 2        ; +16 next_unpack
        dd 0        ; +20 next_archive
        dd 3        ; +24 turns_to_close
        dd 0        ; +28 closed
        dd 0        ; +32 error_flags

    ERR_NULL_PTR    equ 1 << 1
    ERR_PHASE_STUCK equ 1 << 2
    ERR_BAD_COUNTER equ 1 << 3

section .text
    global step_cell

step_cell:
    test rdi, rdi
    jz   .fatal_null

    xor  r8d, r8d

    cmp  dword [rdi+24], 0
    setle dl
    movzx edx, dl
    shl  edx, 3
    or   r8d, edx

    cmp  dword [rdi+28], 1
    je   .finish

    mov  ecx, [rdi+0]
    mov  r9d, ecx
    and  ecx, 1

    mov  eax, [rdi + rcx*4 + 16]
    mov  [rdi+0], eax

    cmp  eax, r9d
    sete dl
    movzx edx, dl
    shl  edx, 2
    or   r8d, edx

    mov  edx, [rdi+12]
    neg  edx
    xor  eax, edx
    sub  eax, edx
    and  eax, 3
    mov  [rdi+4], eax

    xor  [rdi+12], ecx
    mov  edx, ecx
    xor  edx, 1
    mov  [rdi+8], edx

    sub  dword [rdi+24], 1
    jg   .finish

    mov  dword [rdi+28], 1

.finish:
    or   [rdi+32], r8d
    mov  eax, [rdi+32]
    or   eax, [rdi+28]
    ret

.fatal_null:
    mov  eax, ERR_NULL_PTR
    ret
