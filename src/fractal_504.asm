; ============================================================================
; juvenile-sense: Замкнутая фрактальная FSM (Индекс 504)
; Архитектура: 504 = 3 x 168 + 168 (Plan B) | Базис: НОК(24, 21) = 168
; ============================================================================

section .data
    global meta_system

    STATUS_PLAN_B       equ 1 << 0  ; 0x01 - Активирован резервный контур Plan B (168)
    ERR_NULL_PTR        equ 1 << 1  ; 0x02 - Нулевой указатель на узел
    ERR_INVARIANT_24_21 equ 1 << 2  ; 0x04 - Нарушение синхронизации циклов 24 и 21
    ERR_ENTROPY_BOUND   equ 1 << 3  ; 0x08 - Выход за границы пространства 504

    align 64
    meta_system:
        dd 0        ; +0  global_idx    (0..503)
        dd 0        ; +4  subsys_id     (0, 1, 2 — основные; 3 — Plan B)
        dd 0        ; +8  local_168     (0..167)
        dd 0        ; +12 mod_24        (0..23)
        dd 0        ; +16 mod_21        (0..20)
        dd 0        ; +20 entropy_arrow (0 = forward, 1 = backward)
        dd 0        ; +24 entropy_delta (накопленная энтропия вместо времени)
        dd 0        ; +28 plan_b_active (0 = норма 504, 1 = резерв 168)
        dd 0        ; +32 error_mask    (битовый аккумулятор ошибок)
        dd 0        ; +36 scale_level   (0 = 504, 1 = 168, 2 = 24/21)
        times 6 dd 0 ; +40..63 выравнивание

section .text
    global step_fractal_node
    global verify_invariant_24_21

; ----------------------------------------------------------------------------
; verify_invariant_24_21: аппаратная (branchless) проверка КТО для 24 и 21
; Вход:  rdi = указатель на FractalNode
; Выход: eax = 0 или ERR_INVARIANT_24_21 (0x04)
; ----------------------------------------------------------------------------
verify_invariant_24_21:
    mov  ecx, [rdi+12]          ; mod_24
    mov  eax, [rdi+16]          ; mod_21

    cmp  ecx, 24
    setae dl
    cmp  eax, 21
    setae sil
    or   dl, sil
    movzx r11d, dl

    sub  eax, ecx
    add  eax, 24                ; u = (mod_21 - mod_24) + 24

    mov  edx, eax
    imul edx, edx, 0xAAAB
    shr  edx, 17                ; q3 = u / 3
    lea  esi, [edx + edx*2]
    sub  eax, esi               ; r3 = u % 3
    or   r11d, eax

    add  edx, 6                 ; v = q3 + 6
    mov  eax, edx
    imul eax, eax, 0x924A
    shr  eax, 18                ; q7 = v / 7
    imul esi, eax, 7
    sub  edx, esi               ; k = v % 7

    lea  eax, [edx + edx*2]
    shl  eax, 3                 ; 24 * k
    add  eax, ecx               ; x_rec = 24 * k + mod_24

    xor  eax, [rdi+8]           ; сравнение с local_168
    or   r11d, eax

    xor  eax, eax
    test r11d, r11d
    setnz al
    shl  eax, 2                 ; ERR_INVARIANT_24_21 (0x04)
    ret

; ----------------------------------------------------------------------------
; step_fractal_node: rdi = указатель на FractalNode (64 байта)
; ----------------------------------------------------------------------------
step_fractal_node:
    test rdi, rdi
    jz   .fatal_null

    ; 0. Аппаратная проверка целостности входного состояния (24 / 21)
    call verify_invariant_24_21
    mov  r8d, eax               ; r8d = аккумулятор ошибок текущего шага

    ; 1. Шаг по стреле энтропии без ветвлений (+1 или -1)
    mov  ecx, [rdi+20]
    mov  eax, 1
    mov  edx, -1
    test ecx, ecx
    cmovnz eax, edx

    inc  dword [rdi+24]         ; необратимый рост энтропии

    ; 2. Модуль пространства: 504 (норма) или 168 (Plan B)
    mov  r9d, 504
    mov  r10d, 168
    mov  edx, [rdi+32]
    or   edx, r8d
    test edx, ~STATUS_PLAN_B
    setnz cl                    ; cl = 1, если есть ошибка (включая сбой 24/21)
    cmp  dword [rdi+28], 1
    sete ch
    or   cl, ch
    cmovnz r9d, r10d            ; сразу переключаем модуль на 168 при сбое!

    ; 3. Обновляем global_idx по модулю r9d
    mov  edx, [rdi+0]
    add  edx, eax

    mov  ecx, edx
    add  ecx, r9d
    test edx, edx
    cmovs edx, ecx

    xor  eax, eax
    cmp  edx, r9d
    cmovge edx, eax
    mov  [rdi+0], edx

    ; 4. Декомпозиция: subsys_id и local_168
    mov  eax, edx
    xor  edx, edx
    mov  ecx, 168
    div  ecx
    mov  [rdi+8], edx           ; local_168

    ; 5. Проекция на ортогональные циклы 24 и 21
    mov  eax, [rdi+8]
    xor  edx, edx
    mov  ecx, 24
    div  ecx
    mov  [rdi+12], edx          ; mod_24

    mov  eax, [rdi+8]
    xor  edx, edx
    mov  ecx, 21
    div  ecx
    mov  [rdi+16], edx          ; mod_21

    ; 6. Перевод в контур Plan B при наличии ошибок в аккумуляторе
    mov  eax, [rdi+32]
    or   eax, r8d
    test eax, ~STATUS_PLAN_B
    jz   .no_fallback

    mov  dword [rdi+28], 1      ; plan_b_active = 1
    mov  dword [rdi+4], 3       ; subsys_id = 3 (Plan B)
    or   r8d, STATUS_PLAN_B
    jmp  .finish

.no_fallback:
    ; Сохраняем штатный subsys_id (0..2), вычисленный на шаге 4
    mov  eax, [rdi+0]
    xor  edx, edx
    mov  ecx, 168
    div  ecx
    mov  [rdi+4], eax

.finish:
    or   [rdi+32], r8d
    mov  eax, [rdi+32]
    ret

.fatal_null:
    mov  eax, ERR_NULL_PTR
    ret
