[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.25023719.svg)](https://doi.org/10.5281/zenodo.25023719)

# juvenile-sense

> *«Вселенная не играет в кости. Не её масштаб.»*  
> *Посвящается памяти моего деда, — механика с абсолютным слухом, который был моим педантичным романтиком, архивом смысла.*

[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.25023719.svg)](https://doi.org/10.5281/zenodo.25023719)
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

## Интеграция в проекты стека (`Euler-Kernel` / `OctoVec`)

### 1. Подключение из Python (`pip` / `ctypes`)
```bash
pip install -e .   # Автоматически собирает libjuvenile_sense.so через NASM
```
```python
from juvenile_sense import JuvenileEngine, alloc_aligned_batch

engine = JuvenileEngine()
batch, _buf = alloc_aligned_batch()
engine.step_batch(batch)  # Синхронный шаг 8 систем 504 на AVX2
```

### 2. Подключение из C / C++ / Rust (`pkg-config`)
```bash
sudo make install  # Устанавливает libjuvenile_sense.so, juvenile_sense.h и pkg-config
```
```c
#include <juvenile_sense.h>

Batch504 batch = {0};
step_batch_avx2(&batch);
```
