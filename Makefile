all: os.img

# assemble le bootloader
boot.bin: bootloader/boot.asm
	nasm -f bin bootloader/boot.asm -o boot.bin

# compile le kernel Rust
kernel.bin: kernel/src/main.rs kernel/linker.ld
	cd kernel && cargo build --release
	objcopy -O binary \
		kernel/target/x86_64-unknown-none/release/mon_os \
		kernel.bin

# combine bootloader + kernel en une image disque
os.img: boot.bin kernel.bin
	cat boot.bin kernel.bin > os.img
	truncate -s 1M os.img

# lance dans QEMU
run: os.img
	qemu-system-x86_64 -drive format=raw,file=os.img

clean:
	rm -f boot.bin kernel.bin os.img

.PHONY: all run clean