section .data
    log_filename db "juvenile_sense.log", 0
    log_line     db "System 504 Mask: 0x00000000", 10
    log_len      equ $ - log_line
    hex_chars    db "0123456789ABCDEF"

    SYS_WRITE    equ 1
    SYS_OPEN     equ 2
    SYS_CLOSE    equ 3
    OPEN_FLAGS   equ 1 | 64 | 1024  ; O_WRONLY | O_CREAT | O_APPEND
    FILE_MODE    equ 0644o

section .text
    global log_system_mask

; ----------------------------------------------------------------------------
; log_system_mask: записывает полную 32-битную маску из eax в juvenile_sense.log
; ----------------------------------------------------------------------------
log_system_mask:
    push rbx
    mov  edx, eax               ; сохраняем маску в edx
    mov  ecx, 8                 ; 8 HEX-символов
    lea  rsi, [rel hex_chars]
    lea  rdi, [rel log_line + 26] ; конец числа в строке

.hex_loop:
    mov  eax, edx
    and  eax, 0x0F
    mov  al, [rsi + rax]
    mov  [rdi], al
    dec  rdi
    shr  edx, 4
    loop .hex_loop

    mov  rax, SYS_OPEN
    lea  rdi, [rel log_filename]
    mov  rsi, OPEN_FLAGS
    mov  rdx, FILE_MODE
    syscall

    test rax, rax
    js   .exit
    mov  rbx, rax

    mov  rax, SYS_WRITE
    mov  rdi, rbx
    lea  rsi, [rel log_line]
    mov  rdx, log_len
    syscall

    mov  rax, SYS_CLOSE
    mov  rdi, rbx
    syscall

.exit:
    pop  rbx
    ret
