ASM     := nasm
UNAME_S := $(shell uname -s)

ifeq ($(UNAME_S),Darwin)
    ASMFLAGS   := -f macho64
    SHARED_LIB := build/libjuvenile_sense.dylib
    LINK_SHLIB := clang -arch x86_64 -dynamiclib -install_name @rpath/libjuvenile_sense.dylib
else
    ASMFLAGS   := -f elf64 -g -F dwarf
    SHARED_LIB := build/libjuvenile_sense.so
    LINK_SHLIB := ld -shared
endif

LD           := ld
LEAN         := lean
PYTHON       := python3
TARGET       := juvenile_sense
BENCH_TARGET := juvenile_bench

CORE_OBJS  := src/fractal_504.o src/avx2_batch.o src/logger.o
OBJS       := src/main.o $(CORE_OBJS)
BENCH_OBJS := src/bench.o $(CORE_OBJS)
LEAN_SPEC  := lean/Juvenile504.lean

all: $(TARGET) $(SHARED_LIB)

$(TARGET): $(OBJS)
	$(LD) $(OBJS) -o $(TARGET)

$(BENCH_TARGET): $(BENCH_OBJS)
	$(LD) $(BENCH_OBJS) -o $(BENCH_TARGET)

$(SHARED_LIB): $(CORE_OBJS)
	mkdir -p build
	$(LINK_SHLIB) $(CORE_OBJS) -o $(SHARED_LIB)

%.o: %.asm
	$(ASM) $(ASMFLAGS) $< -o $@

run: $(TARGET)
	./$(TARGET)
	@cat juvenile_sense.log

lib: $(SHARED_LIB)

clean:
	rm -rf build $(OBJS) src/bench.o $(TARGET) $(BENCH_TARGET) juvenile_sense.log

.PHONY: all run lib clean
