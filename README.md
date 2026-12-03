# juvenile-sense

[![Build & Verify Fractal 504 FSM](https://github.com/ma555ter/juvenile-sense/actions/workflows/ci.yml/badge.svg)](https://github.com/ma555ter/juvenile-sense/actions/workflows/ci.yml)

> **chicken !i egg** — замкнутая фрактальная конечная машина состояний (**индекс 504**) на чистом ассемблере x86-64 (NASM), AVX2 SIMD и с формальной верификацией на Lean 4.

Полное описание архитектурных инвариантов, структуры репозитория, списка теорем Lean 4 и связанных проектов экосистемы доступно в исходном файле [README.md](https://github.com/ma555ter/juvenile-sense).

## Основные команды сборки и верификации

```bash
# Сборка и запуск скалярного + AVX2 контуров (Linux x86-64)
make run

# Проверка формальных доказательств (требуется Lean 4)
lean lean/Juvenile504.lean
```
