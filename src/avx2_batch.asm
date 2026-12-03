; ============================================================================
; juvenile-sense: AVX2 SIMD Batch Engine (8 параллельных систем 504 в YMM)
; Раскладка памяти: Structure of Arrays (SoA), выравнивание 32 байта
; ============================================================================

section .data
    global batch_504

    align 32
    batch_504:
        .global_idx     times 8 dd 0    ; +0   (0..503)
        .subsys_id      times 8 dd 0    ; +32  (0..2 — рабочие, 3 — Plan B)
        .local_168      times 8 dd 0    ; +64  (0..167)
        .mod_24         times 8 dd 0    ; +96  (0..23)
        .mod_21         times 8 dd 0    ; +128 (0..20)
        .entropy_arrow  times 8 dd 0    ; +160 (0 = forward, 1 = backward)
        .entropy_delta  times 8 dd 0    ; +192 счетчик энтропии
        .plan_b_mask    times 8 dd 0    ; +224 (0 = норма 504, -1 = Plan B 168)
        .error_mask     times 8 dd 0    ; +256 битовый аккумулятор ошибок

    ; Векторные константы AVX2
    align 32
    c_ones          times 8 dd 1
    c_neg_ones      times 8 dd -1
    c_twos          times 8 dd 2
    c_threes        times 8 dd 3
    c_sixes         times 8 dd 6
    c_sevens        times 8 dd 7
    c_21            times 8 dd 21
    c_24            times 8 dd 24
    c_168           times 8 dd 168
    c_504           times 8 dd 504
    c_magic_3       times 8 dd 0xAAAB       ; деление на 3: (x * 0xAAAB) >> 17
    c_magic_7       times 8 dd 0x924A       ; деление на 7: (x * 0x924A) >> 18
    c_magic_24      times 8 dd 0xAAAB       ; деление на 24: (x * 0xAAAB) >> 20
    c_magic_168     times 8 dd 0xF3CF3CF    ; деление на 168: (x * 0xF3CF3CF) >> 31
    c_err_crt       times 8 dd 0x04         ; ERR_INVARIANT_24_21
    c_status_planb  times 8 dd 0x01         ; STATUS_PLAN_B
    c_not_planb     times 8 dd ~0x01

section .text
    global step_batch_avx2

; ----------------------------------------------------------------------------
; step_batch_avx2: rdi = указатель на выровненную структуру batch_504
; Выполняет 1 синхронный шаг для 8 независимых фрактальных систем 504
; ----------------------------------------------------------------------------
step_batch_avx2:
    vmovdqa ymm0, [rdi + 0]     ; ymm0 = global_idx
    vmovdqa ymm1, [rdi + 64]    ; ymm1 = local_168
    vmovdqa ymm2, [rdi + 96]    ; ymm2 = mod_24
    vmovdqa ymm3, [rdi + 128]   ; ymm3 = mod_21
    vmovdqa ymm4, [rdi + 160]   ; ymm4 = entropy_arrow (0 или 1)
    vmovdqa ymm5, [rdi + 256]   ; ymm5 = error_mask

    ; 1. Векторная проверка инварианта 24 / 21 (КТО) для всех 8 линий сразу
    ; u = (mod_21 - mod_24) + 24
    vpsubd  ymm6, ymm3, ymm2
    vpaddd  ymm6, ymm6, [rel c_24]

    ; q3 = (u * 0xAAAB) >> 17; r3 = u - q3 * 3
    vpmulld ymm7, ymm6, [rel c_magic_3]
    vpsrld  ymm7, ymm7, 17              ; ymm7 = q3
    vpmulld ymm8, ymm7, [rel c_threes]
    vpsubd  ymm8, ymm6, ymm8            ; ymm8 = r3 (должен быть 0)

    ; v = q3 + 6; q7 = (v * 0x924A) >> 18; k = v - q7 * 7
    vpaddd  ymm9, ymm7, [rel c_sixes]
    vpmulld ymm10, ymm9, [rel c_magic_7]
    vpsrld  ymm10, ymm10, 18            ; ymm10 = q7
    vpmulld ymm11, ymm10, [rel c_sevens]
    vpsubd  ymm11, ymm9, ymm11          ; ymm11 = k (0..6)

    ; x_rec = 24 * k + mod_24
    vpmulld ymm11, ymm11, [rel c_24]
    vpaddd  ymm11, ymm11, ymm2          ; ymm11 = x_rec

    ; Сравнение x_rec с local_168 и проверка r3 == 0
    vpxor   ymm11, ymm11, ymm1          ; 0, если x_rec == local_168
    vpor    ymm11, ymm11, ymm8          ; 0 только если весь инвариант 24/21 чист

    ; Превращаем ненулевые каналы в маску ошибки 0x04
    vpxor   ymm12, ymm12, ymm12
    vpcmpeqd ymm11, ymm11, ymm12        ; 0xFFFFFFFF там, где инвариант ЧИСТ
    vpandn  ymm11, ymm11, [rel c_err_crt] ; 0x04 там, где инвариант НАРУШЕН
    vpor    ymm5, ymm5, ymm11           ; накапливаем ошибки в error_mask

    ; 2. Определяем каналы, уходящие в Plan B (любой бит ошибки != STATUS_PLAN_B)
    vpand   ymm6, ymm5, [rel c_not_planb]
    vpcmpeqd ymm6, ymm6, ymm12          ; 0xFFFFFFFF там, где ошибок НЕТ
    vpcmpeqd ymm7, ymm7, ymm7           ; все единицы (0xFFFFFFFF)
    vpxor   ymm6, ymm6, ymm7            ; ymm6 = plan_b_mask (0xFFFFFFFF = сбойный канал)
    vmovdqa [rdi + 224], ymm6

    ; Выбираем верхний барьер N: 168 для сбойных каналов, 504 для здоровых
    vmovdqa ymm8, [rel c_504]
    vpblendvb ymm8, ymm8, [rel c_168], ymm6 ; ymm8 = N (504 или 168)

    ; Проецируем global_idx в local_168 для каналов в режиме Plan B
    vpblendvb ymm0, ymm0, ymm1, ymm6

    ; 3. Векторный шаг по стреле энтропии (+1 или -1)
    vpcmpeqd ymm9, ymm4, [rel c_ones]   ; 0xFFFFFFFF там, где entropy_arrow == 1
    vmovdqa ymm10, [rel c_ones]
    vpblendvb ymm10, ymm10, [rel c_neg_ones], ymm9 ; ymm10 = +1 или -1

    ; Увеличиваем счетчик энтропии
    vmovdqa ymm11, [rdi + 192]
    vpaddd  ymm11, ymm11, [rel c_ones]
    vmovdqa [rdi + 192], ymm11

    ; raw_next = global_idx + delta
    vpaddd  ymm0, ymm0, ymm10

    ; 4. Отражающие границы [0 .. N-1] и инверсия entropy_arrow без ветвлений
    ; Нижний барьер: raw_next < 0 (то есть -1) -> отражаем в +1
    vpcmpgtd ymm11, ymm12, ymm0         ; 0xFFFFFFFF там, где 0 > raw_next
    vpblendvb ymm0, ymm0, [rel c_ones], ymm11

    ; Верхний барьер: raw_next >= N -> отражаем в N - 2
    vpsubd  ymm13, ymm8, [rel c_ones]   ; N - 1
    vpcmpgtd ymm14, ymm0, ymm13         ; 0xFFFFFFFF там, где raw_next > N - 1
    vpsubd  ymm15, ymm8, [rel c_twos]   ; N - 2
    vpblendvb ymm0, ymm0, ymm15, ymm14

    ; Инверсия entropy_arrow: arrow ^= ((hit_low | hit_high) & 1)
    vpor    ymm11, ymm11, ymm14
    vpand   ymm11, ymm11, [rel c_ones]
    vpxor   ymm4, ymm4, ymm11
    vmovdqa [rdi + 160], ymm4           ; сохраняем обновленную entropy_arrow
    vmovdqa [rdi + 0], ymm0             ; сохраняем отраженный global_idx

    ; 5. Векторная декомпозиция: subsys_id = idx / 168, local_168 = idx % 168
    ; Для 32-битных чисел 0..503: q = (idx * 0xF3CF3CF) >> 31
    vpmulld ymm7, ymm0, [rel c_magic_168]
    vpsrld  ymm7, ymm7, 31              ; ymm7 = subsys_id (0..2)
    vpmulld ymm9, ymm7, [rel c_168]
    vpsubd  ymm1, ymm0, ymm9            ; ymm1 = local_168 (0..167)
    vmovdqa [rdi + 64], ymm1

    ; Подменяем subsys_id на 3 для каналов в режиме Plan B
    vpblendvb ymm7, ymm7, [rel c_threes], ymm6
    vmovdqa [rdi + 32], ymm7

    ; 6. Векторная проекция на циклы 24 и 21: mod_24 и mod_21
    ; mod_24 = local_168 - ((local_168 * 0xAAAB) >> 20) * 24
    vpmulld ymm9, ymm1, [rel c_magic_24]
    vpsrld  ymm9, ymm9, 20
    vpmulld ymm9, ymm9, [rel c_24]
    vpsubd  ymm2, ymm1, ymm9
    vmovdqa [rdi + 96], ymm2            ; обновляем mod_24

    ; mod_21: q21 = (local_168 * 0xC30D) >> 20 (магическая константа 49933 для 0..167)
    vmovdqa ymm10, [rel c_magic_7]      ; используем эквивалент через q7: local / 21 = (local / 7) / 3
    vpmulld ymm9, ymm1, ymm10
    vpsrld  ymm9, ymm9, 18              ; ymm9 = local_168 / 7
    vpmulld ymm9, ymm9, [rel c_magic_3]
    vpsrld  ymm9, ymm9, 17              ; ymm9 = (local_168 / 7) / 3 = local_168 / 21
    vpmulld ymm9, ymm9, [rel c_21]
    vpsubd  ymm3, ymm1, ymm9
    vmovdqa [rdi + 128], ymm3           ; обновляем mod_21

    ; 7. Фиксируем флаг STATUS_PLAN_B (0x01) в error_mask для сбойных каналов
    vpand   ymm11, ymm6, [rel c_status_planb]
    vpor    ymm5, ymm5, ymm11
    vmovdqa [rdi + 256], ymm5

    vzeroupper
    ret
