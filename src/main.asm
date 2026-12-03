section .data
    extern meta_system
    extern batch_504

section .text
    global _start
    extern step_fractal_node
    extern step_batch_avx2
    extern log_system_mask

_start:
    ; --- ЧАСТЬ 1: Скалярный тест одиночного узла 504 ---
    mov  ecx, 505
.scalar_loop:
    push rcx
    lea  rdi, [rel meta_system]
    call step_fractal_node
    pop  rcx
    loop .scalar_loop

    call log_system_mask        ; Строка 1 лога: 0x00000000

    lea  rdi, [rel meta_system]
    inc  dword [rdi+16]         ; искажаем mod_21
    call step_fractal_node
    call log_system_mask        ; Строка 2 лога: 0x00000005

    ; --- ЧАСТЬ 2: Векторный AVX2 тест (8 узлов 504 параллельно) ---
    mov  ecx, 505
.avx_loop:
    push rcx
    lea  rdi, [rel batch_504]
    call step_batch_avx2
    pop  rcx
    loop .avx_loop

    ; Искажаем mod_21 (+128 байт) строго в 3-м канале (смещение 3 * 4 = 12 байт)
    lea  rdi, [rel batch_504]
    inc  dword [rdi + 128 + 12]

    call step_batch_avx2

    ; Логируем маску 0-го канала (остался чистым: 0x00000000)
    mov  eax, [rdi + 256 + 0]
    call log_system_mask        ; Строка 3 лога: 0x00000000

    ; Логируем маску 3-го канала (ушел в Plan B: 0x00000005)
    mov  eax, [rdi + 256 + 12]
    call log_system_mask        ; Строка 4 лога: 0x00000005

    mov  rax, 60
    xor  rdi, rdi
    syscall
