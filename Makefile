ASM = nasm
LD = ld
LEAN = lean
PYTHON = python3
ASMFLAGS = -f elf64 -g -F dwarf
TARGET = juvenile_sense
BENCH_TARGET = juvenile_bench
SHARED_LIB = build/libjuvenile_sense.so

CORE_OBJS = src/fractal_504.o src/avx2_batch.o src/logger.o
OBJS = src/main.o $(CORE_OBJS)
BENCH_OBJS = src/bench.o $(CORE_OBJS)
LEAN_SPEC = lean/Juvenile504.lean

all: $(TARGET) $(SHARED_LIB)

$(TARGET): $(OBJS)
$(LD) $(OBJS) -o $(TARGET)

$(BENCH_TARGET): $(BENCH_OBJS)
$(LD) $(BENCH_OBJS) -o $(BENCH_TARGET)

$(SHARED_LIB): $(CORE_OBJS)
mkdir -p build
$(LD) -shared $(CORE_OBJS) -o $(SHARED_LIB)

%.o: %.asm
$(ASM) $(ASMFLAGS) $< -o $@

run: $(TARGET)
./$(TARGET)
@cat juvenile_sense.log

lib: $(SHARED_LIB)

test-py: $(SHARED_LIB)
$(PYTHON) python/juvenile_sense.py

bench: $(BENCH_TARGET)
./$(BENCH_TARGET)

verify:
$(LEAN) $(LEAN_SPEC)

PREFIX ?= /usr/local

install: \$(SHARED_LIB)
install -d (DESTDIR)(PREFIX)/lib (DESTDIR)(PREFIX)/include (DESTDIR)(PREFIX)/lib/pkgconfig
install -m 755 \$(SHARED_LIB) (DESTDIR)(PREFIX)/lib/
install -m 644 include/juvenile_sense.h (DESTDIR)(PREFIX)/include/
sed 's|@PREFIX@|\$(PREFIX)|g' juvenile_sense.pc.in > (DESTDIR)(PREFIX)/lib/pkgconfig/juvenile-sense.pc

clean:
rm -rf build $(OBJS) src/bench.o $(TARGET) $(BENCH_TARGET) juvenile_sense.log

.PHONY: all run lib test-py bench verify install clean
