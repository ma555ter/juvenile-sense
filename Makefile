ASM = nasm
LD = ld
ASMFLAGS = -f elf64 -g -F dwarf
TARGET = juvenile_sense

SRCS = src/main.asm src/fractal_504.asm src/avx2_batch.asm src/logger.asm
OBJS = $(SRCS:.asm=.o)

all: $(TARGET)

$(TARGET): $(OBJS)
$(LD) $(OBJS) -o $(TARGET)

%.o: %.asm
$(ASM) $(ASMFLAGS) $< -o $@

run: $(TARGET)
./$(TARGET)
@cat juvenile_sense.log

clean:
rm -f $(OBJS) $(TARGET) juvenile_sense.log

.PHONY: all run clean
