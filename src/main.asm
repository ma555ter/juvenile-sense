section .data
    extern meta_system

section .text
    global _start
    extern step_fractal_node
    extern log_system_mask

_start:
    ; Фаза 1: 168 шагов в основном пространстве 504 (полный виток одной подсистемы)
    mov  ecx, 168
.normal_loop:
    push rcx
    lea  rdi, [rel meta_system]
    call step_fractal_node
    pop  rcx
    loop .normal_loop

    ; Фиксируем нормальное состояние в лог (ожидается 0x00000000)
    call log_system_mask

    ; Фаза 2: Имитация искажения инварианта 24/21 (поднимаем бит 0x04 в error_mask)
    lea  rdi, [rel meta_system]
    or   dword [rdi+32], 0x04

    ; Делаем шаг — система должна сама уйти в Plan B (subsys_id = 3, маска 0x00000005)
    call step_fractal_node
    call log_system_mask

    ; Выход
    mov  rax, 60
    xor  rdi, rdi
    syscall
