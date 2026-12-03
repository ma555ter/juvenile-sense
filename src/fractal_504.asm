; ============================================================================
; juvenile-sense: Замкнутая фрактальная FSM (Индекс 504)
; Архитектура: 504 = 3 x 168 + 168 (Plan B) | Базис: НОК(24, 21) = 168
; ============================================================================

section .data
    global meta_system

    ; Коды статусов и битовых ошибок (накапливаются через OR)
    STATUS_PLAN_B       equ 1 << 0  ; 0x01 - Активирован резервный контур Plan B (168)
    ERR_NULL_PTR        equ 1 << 1  ; 0x02 - Нулевой указатель на узел
    ERR_INVARIANT_24_21 equ 1 << 2  ; 0x04 - Нарушение синхронизации циклов 24 и 21
    ERR_ENTROPY_BOUND   equ 1 << 3  ; 0x08 - Выход за границы пространства 504

    ; Выровненная структура фрактального узла (64 байта = 1 кэш-линия)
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

; ----------------------------------------------------------------------------
; step_fractal_node: rdi = указатель на FractalNode (64 байта)
; Возврат: eax = накопленная битовая маска ошибок и статуса Plan B
; ----------------------------------------------------------------------------
step_fractal_node:
    test rdi, rdi
    jz   .fatal_null

    xor  r8d, r8d               ; r8d = аккумулятор ошибок текущего шага

    ; 1. Вычисляем шаг по стреле энтропии без ветвлений:
    ; entropy_arrow == 0 -> delta = +1
    ; entropy_arrow == 1 -> delta = -1
    mov  ecx, [rdi+20]          ; ecx = entropy_arrow (0 или 1)
    mov  eax, 1
    mov  edx, -1
    test ecx, ecx
    cmovnz eax, edx             ; eax = +1 или -1

    ; Увеличиваем счетчик энтропии (необратимый рост энтропии системы)
    inc  dword [rdi+24]

    ; 2. Определяем модуль пространства: 504 (норма) или 168 (если активен Plan B)
    mov  r9d, 504
    mov  r10d, 168
    cmp  dword [rdi+28], 1
    cmove r9d, r10d             ; r9d = текущий предел пространства (504 или 168)

    ; 3. Обновляем global_idx по модулю r9d (защита от отрицательных чисел)
    mov  edx, [rdi+0]
    add  edx, eax               ; edx = global_idx + delta
    
    ; Коррекция границ [0 .. r9d-1] без ветвлений
    mov  ecx, edx
    add  ecx, r9d
    test edx, edx
    cmovs edx, ecx              ; если < 0, прибавляем модуль (504 или 168)

    xor  eax, eax
    cmp  edx, r9d
    cmovge edx, eax             ; если >= r9d, сбрасываем в 0
    mov  [rdi+0], edx           ; сохраняем новый global_idx

    ; 4. Декомпозиция: вычисляем subsys_id (edx / 168) и local_168 (edx % 168)
    mov  eax, edx
    xor  edx, edx
    mov  ecx, 168
    div  ecx                    ; eax = subsys_id (0..2), edx = local_168 (0..167)
    mov  [rdi+8], edx           ; сохраняем local_168

    ; Если активен Plan B, принудительно ставим subsys_id = 3 (4-я подсистема)
    mov  ecx, 3
    cmp  dword [rdi+28], 1
    cmove eax, ecx
    mov  [rdi+4], eax           ; сохраняем subsys_id (0..3)

    ; 5. Фрактальная проекция на ортогональные циклы 24 и 21 (НОК = 168)
    ; Считаем local_168 % 24
    mov  eax, [rdi+8]
    xor  edx, edx
    mov  ecx, 24
    div  ecx                    ; edx = local_168 % 24
    mov  [rdi+12], edx          ; обновляем mod_24

    ; Считаем local_168 % 21
    mov  eax, [rdi+8]
    xor  edx, edx
    mov  ecx, 21
    div  ecx                    ; edx = local_168 % 21
    mov  [rdi+16], edx          ; обновляем mod_21

    ; 6. Проверка целостности фрактала (инвариант 24/21):
    ; Если в error_mask уже есть ошибка (например, внешнее искажение), активируем Plan B
    mov  eax, [rdi+32]
    or   eax, r8d
    test eax, ~STATUS_PLAN_B    ; проверяем любые биты ошибок, кроме самого флага Plan B
    jz   .no_fallback

    ; Переключение на 4-ю подсистему (Plan B, индекс 168)
    mov  dword [rdi+28], 1      ; plan_b_active = 1
    mov  dword [rdi+4], 3       ; subsys_id = 3
    or   r8d, STATUS_PLAN_B     ; фиксируем переход в битовой маске

.no_fallback:
    ; Накапливаем ошибки в структуре
    or   [rdi+32], r8d
    mov  eax, [rdi+32]
    ret

.fatal_null:
    mov  eax, ERR_NULL_PTR
    ret
