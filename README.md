# juvenile-sense

[![Build & Verify Fractal 504 FSM](https://github.com)](https://github.com)

> **chicken !i egg** — замкнутая фрактальная конечная машина состояний (**индекс 504**) на чистом ассемблере x86-64 (NASM), AVX2 SIMD и с формальной верификацией на Lean 4.

Структура репозитория включает ассемблерные ядра (`src/`), формальные теоремы в `lean/Juvenile504.lean`, а также интеграцию с экосистемой проектов `Euler-Kernel`, `OctoVec` и `FractalKlein`.

```bash
make run
lean lean/Juvenile504.lean
```
