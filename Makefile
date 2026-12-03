ASM = nasm
LD = ld
LEAN = lean
ASMFLAGS = -f elf64 -g -F dwarf
TARGET = juvenile_sense

SRCS = src/main.asm src/fractal_504.asm src/avx2_batch.asm src/logger.asm
OBJS = $(SRCS:.asm=.o)
LEAN_SPEC = lean/Juvenile504.lean

all: $(TARGET)

$(TARGET): $(OBJS)
$(LD) $(OBJS) -o $(TARGET)

%.o: %.asm
$(ASM) $(ASMFLAGS) $< -o $@

run: $(TARGET)
./$(TARGET)
@cat juvenile_sense.log

verify:
$(LEAN) $(LEAN_SPEC)

clean:
rm -f $(OBJS) $(TARGET) juvenile_sense.log

.PHONY: all run verify clean
