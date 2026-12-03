ASM = nasm
LD = ld
LEAN = lean
ASMFLAGS = -f elf64 -g -F dwarf
TARGET = juvenile_sense
BENCH_TARGET = juvenile_bench

CORE_OBJS = src/fractal_504.o src/avx2_batch.o src/logger.o
OBJS = src/main.o $(CORE_OBJS)
BENCH_OBJS = src/bench.o $(CORE_OBJS)
LEAN_SPEC = lean/Juvenile504.lean

all: $(TARGET)

$(TARGET): $(OBJS)
$(LD) $(OBJS) -o $(TARGET)

$(BENCH_TARGET): $(BENCH_OBJS)
$(LD) $(BENCH_OBJS) -o $(BENCH_TARGET)

%.o: %.asm
$(ASM) $(ASMFLAGS) $< -o $@

run: $(TARGET)
./$(TARGET)
@cat juvenile_sense.log

bench: $(BENCH_TARGET)
./$(BENCH_TARGET)

verify:
$(LEAN) $(LEAN_SPEC)

clean:
rm -f $(OBJS) src/bench.o $(TARGET) $(BENCH_TARGET) juvenile_sense.log

.PHONY: all run bench verify clean
