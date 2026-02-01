CROSS ?= arm-none-eabi
AS    := $(CROSS)-as
LD    := $(CROSS)-ld
OBJCOPY := $(CROSS)-objcopy

ASFLAGS := -mcpu=cortex-a8
LDFLAGS := -T linker.ld -nostdlib -static

all: blink.elf blink.bin

crt0.o: crt0.s
	$(AS) $(ASFLAGS) -o $@ $<

blink.o: blink.s
	$(AS) $(ASFLAGS) -o $@ $<

blink.elf: crt0.o blink.o linker.ld
	$(LD) $(LDFLAGS) -o $@ crt0.o blink.o

blink.bin: blink.elf
	$(OBJCOPY) -O binary $< $@

clean:
	rm -f *.o *.elf *.bin
