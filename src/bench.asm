; ============================================================================
; juvenile-sense: RDTSC Hardware Benchmark (Scalar 504 vs 8-Lane AVX2 Batch)
; ============================================================================

section .data
    extern meta_system
    extern batch_504

    hdr_msg     db "=== juvenile-sense RDTSC Benchmark (1,008,000 node steps) ===", 10
    hdr_len     equ $ - hdr_msg

    scalar_msg  db "Scalar 504 total cycles : 0x0000000000000000", 10
    scalar_len  equ $ - scalar_msg

    avx2_msg    db "AVX2 8-lane total cycles: 0x0000000000000000", 10
    avx2_len    equ $ - avx2_msg

    hex_table   db "0123456789ABCDEF"

    WARMUP_ITERS equ 10000
    SCALAR_ITERS equ 1008000    ; 2000 полных витков пространства 504
    AVX2_ITERS   equ 126000     ; 126000 * 8 каналов = 1,008,000 шагов узлов

section .text
    global _start
    extern step_fractal_node
    extern step_batch_avx2

; ----------------------------------------------------------------------------
; format_hex64: записывает 64-битное число из rax в буфер [rdi] (16 символов)
; ----------------------------------------------------------------------------
format_hex64:
    mov  ecx, 16
    lea  rsi, [rel hex_table]
    add  rdi, 15
.loop:
    mov  edx, eax
    and  edx, 0x0F
    mov  dl, [rsi + rdx]
    mov  [rdi], dl
    dec  rdi
    shr  rax, 4
    loop .loop
    ret

_start:
    ; Печать заголовка
    mov  rax, 1
    mov  rdi, 1
    lea  rsi, [rel hdr_msg]
    mov  rdx, hdr_len
    syscall

    ; --- 1. ПРОГРЕВ И ЗАМЕР СКАЛЯРНОГО ЯДРА (step_fractal_node) ---
    mov  ebx, WARMUP_ITERS
.warm_scalar:
    lea  rdi, [rel meta_system]
    call step_fractal_node
    dec  ebx
    jnz  .warm_scalar

    lfence
    rdtsc
    shl  rdx, 32
    or   rax, rdx
    mov  r12, rax               ; r12 = start_tsc (scalar)

    mov  ebx, SCALAR_ITERS
.bench_scalar:
    lea  rdi, [rel meta_system]
    call step_fractal_node
    dec  ebx
    jnz  .bench_scalar

    rdtscp
    lfence
    shl  rdx, 32
    or   rax, rdx
    sub  rax, r12               ; rax = elapsed cycles (scalar)

    lea  rdi, [rel scalar_msg + 28]
    call format_hex64

    mov  rax, 1
    mov  rdi, 1
    lea  rsi, [rel scalar_msg]
    mov  rdx, scalar_len
    syscall

    ; --- 2. ПРОГРЕВ И ЗАМЕР ВЕКТОРНОГО ЯДРА (step_batch_avx2) ---
    mov  ebx, WARMUP_ITERS
.warm_avx2:
    lea  rdi, [rel batch_504]
    call step_batch_avx2
    dec  ebx
    jnz  .warm_avx2

    lfence
    rdtsc
    shl  rdx, 32
    or   rax, rdx
    mov  r12, rax               ; r12 = start_tsc (avx2)

    mov  ebx, AVX2_ITERS
.bench_avx2:
    lea  rdi, [rel batch_504]
    call step_batch_avx2
    dec  ebx
    jnz  .bench_avx2

    rdtscp
    lfence
    shl  rdx, 32
    or   rax, rdx
    sub  rax, r12               ; rax = elapsed cycles (avx2)

    lea  rdi, [rel avx2_msg + 28]
    call format_hex64

    mov  rax, 1
    mov  rdi, 1
    lea  rsi, [rel avx2_msg]
    mov  rdx, avx2_len
    syscall

    ; Штатный выход
    mov  rax, 60
    xor  rdi, rdi
    syscall
