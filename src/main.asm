section .data
    extern meta_system

section .text
    global _start
    extern step_fractal_node
    extern log_system_mask

_start:
    ; Фаза 1: 168 шагов в основном пространстве 504 (полный цикл 24x21)
    mov  ecx, 168
.normal_loop:
    push rcx
    lea  rdi, [rel meta_system]
    call step_fractal_node
    pop  rcx
    loop .normal_loop

    ; Фиксируем штатную работу (маска 0x00000000)
    call log_system_mask

    ; Фаза 2: Физическое искажение фазы mod_21 (+16 байт) при неизменном local_168
    lea  rdi, [rel meta_system]
    inc  dword [rdi+16]         ; нарушаем инвариант НОК(24, 21) = 168

    ; Аппаратный детектор сам поймает нестыковку по КТО и уведет систему в Plan B (0x00000005)
    call step_fractal_node
    call log_system_mask

    mov  rax, 60
    xor  rdi, rdi
    syscall
