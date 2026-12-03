section .data
    extern meta_system

section .text
    global _start
    extern step_fractal_node
    extern log_system_mask

_start:
    ; Фаза 1: 505 шагов в пространстве 504.
    ; На 503-м шаге система достигнет барьера 503, сама инвертирует entropy_arrow -> 1
    ; и пойдет в обратном направлении (502 -> 501) без ошибок (маска 0x00000000).
    mov  ecx, 505
.normal_loop:
    push rcx
    lea  rdi, [rel meta_system]
    call step_fractal_node
    pop  rcx
    loop .normal_loop

    call log_system_mask

    ; Фаза 2: Искажаем mod_21 (+16 байт) — проверяем КТО-детектор и переход в Plan B (168)
    lea  rdi, [rel meta_system]
    inc  dword [rdi+16]

    call step_fractal_node
    call log_system_mask

    mov  rax, 60
    xor  rdi, rdi
    syscall
