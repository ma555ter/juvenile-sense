# juvenile-sense

[![Build & Verify Fractal 504 FSM](https://github.com/ma555ter/juvenile-sense/actions/workflows/ci.yml/badge.svg)](https://github.com/ma555ter/juvenile-sense/actions/workflows/ci.yml)

> **chicken !i egg** — замкнутая фрактальная конечная машина состояний (**индекс 504**) на чистом ассемблере x86-64 (NASM), AVX2 SIMD и с формальной верификацией на Lean 4.

## Структура репозитория

| Путь | Назначение |
| :--- | :--- |
| `src/fractal_504.asm` | Скалярное ядро FSM и КТО-детектор `24/21` |
| `src/avx2_batch.asm` | 8-канальный векторный движок |
| `src/logger.asm` | Автономный вывод 32-битной битовой маски в лог |
| `src/main.asm` | Верификационный прогон скалярного и векторного контуров |
| `lean/Juvenile504.lean` | Формальная спецификация и доказательства на Lean 4 |
| `.github/workflows/ci.yml` | Двойной CI-контур сборки и проверки |

## Доказанные теоремы (`lean/Juvenile504.lean`)

Содержит формальные доказательства декомпозиции `504`, точности магических констант и инвариантов отражения в Lean 4.

## Экосистема (`Euler-Kernel` & `Staccato !¡ Legato`)

* **[Euler-Kernel](https://github.com/ma555ter/Euler-Kernel)** — корневое ядро
* **[Euler-Kernel-Lean4](https://github.com/ma555ter/Euler-Kernel-Lean4)** — формальная верификация `Cell168.lean`
* **[OctoVec](https://github.com/ma555ter/OctoVec)** — векторный движок 8D-октонионов
* **[FractalKlein](https://github.com/ma555ter/FractalKlein)** — топология бутылки Клейна на ассемблере

## Сборка и верификация

```bash
make run     # Сборка и запуск скалярного + AVX2 контуров (Linux x86-64)
make bench   # Аппаратный замер тактов через RDTSC (1,008,000 шагов узлов)
make verify  # Формальная проверка теорем в lean/Juvenile504.lean (Lean 4)
```

## Лицензия

Проект распространяется под лицензией MIT. Подробнее см. в файле [LICENSE](LICENSE).
