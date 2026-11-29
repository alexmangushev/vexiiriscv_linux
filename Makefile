# Config
BOARD ?= qmtech_kintex7_devboard
CPU_VARIANT ?= RV64
CPU_COUNT ?= 2
VGA ?= True
USB ?= True
ETHERNET ?= True

LITEX_VGA :=
LITEX_USB :=
LITEX_ETHERNET :=
LITEX_UART_NAME := serial
SUPPORTED_BOARDS = "qmtech_kintex7_devboard aliexpress_rk_xcku5p"
export CROSS_COMPILE=../tools/riscv/bin/riscv64-unknown-linux-gnu-

ifeq ($(findstring $(BOARD),$(SUPPORTED_BOARDS)),)
    $(error Unsupported board $(BOARD))
endif

OUTPUT_DIR = workarea_$(BOARD)_$(CPU_VARIANT)

ifeq ($(BOARD),qmtech_kintex7_devboard)
    LITEX_UART_NAME := gpio_serial
endif
    
ifeq ($(VGA),True)
    OUTPUT_DIR := $(OUTPUT_DIR)_VGA
    LITEX_VGA := --with-video-framebuffer
endif

ifeq ($(USB),True)
    LITEX_USB := --with-usb
endif

ifeq ($(ETHERNET),True)
    LITEX_ETHERNET := --with-ethernet
endif

ifeq ($(CPU_VARIANT),RV32)
    LITEX_CPU_VARIANT := linux
    LITEX_CACHE :=
    BUILDROOT_DEFCONFIG_DIR := buildroot_configs_32
    OPENSBI_DIR := opensbi_32
    OPENSBI_PARAMS := PLATFORM=generic \
    PLATFORM_RISCV_XLEN=32 \
    PLATFORM_RISCV_ISA=rv32ima_zicsr_zifencei \
    PLATFORM_RISCV_ABI=ilp32 \
    FW_FDT_PATH=../$(OUTPUT_DIR)/linux.dtb \
    FW_JUMP_ADDR=0x40000000  \
    FW_JUMP_FDT_ADDR=0x40ef0000
else
    LITEX_CPU_VARIANT := debian
    LITEX_CACHE := --l2-byte=262144
    ifeq ($(VGA),True)
        BUILDROOT_DEFCONFIG_DIR := buildroot_configs_64_gui
    else
        BUILDROOT_DEFCONFIG_DIR := buildroot_configs_64
    endif
    OPENSBI_DIR := opensbi_64
    OPENSBI_PARAMS := PLATFORM=generic \
    PLATFORM_RISCV_XLEN=64 \
    PLATFORM_RISCV_ISA=rv64gc_zicsr_zifencei \
    PLATFORM_RISCV_ABI=lp64d \
    FW_FDT_PATH=../$(OUTPUT_DIR)/linux.dtb \
    FW_JUMP_ADDR=0x40000000  \
    FW_JUMP_FDT_ADDR=0x40ef0000
endif


help:
	@echo -e "  					                                                   \n\
	+-------------------+-------------------------------------------------------------+\n\
	|Targets            |Description                                                  |\n\
	+-------------------+-------------------------------------------------------------+\n\
	|prepare            |Prepare dir                                                  |\n\
	|litex_build        |Build SoC and create DT                                      |\n\
	|dt                 |Compile DT                                                   |\n\
	|opensbi            |Build OpenSBI with DTB                                       |\n\
	|buildroot_build    |Build Kernel and RootFS                                      |\n\
	|clean_litex        |Clean SoC                                                    |\n\
	|clean_software     |clean DT and OpenSBI                                         |\n\
	|clean_buildroot    |clean buildroot dir                                          |\n\
	"

all: prepare litex_build dt opensbi buildroot_build

litex_build: ./$(OUTPUT_DIR)/build/$(BOARD)
dt: ./$(OUTPUT_DIR)/linux.dtb prepare
opensbi: ./$(OUTPUT_DIR)/opensbi.bin
buildroot_build: ./$(OUTPUT_DIR)/rootfs.cpio

# Build board
./$(OUTPUT_DIR)/build/$(BOARD):
	python3 -m litex_boards.targets.$(BOARD) --build \
	--bus-standard axi \
	--cpu-type vexiiriscv --cpu-variant=$(LITEX_CPU_VARIANT) --cpu-count=$(CPU_COUNT) \
	$(LITEX_VGA) --with-sdcard $(LITEX_USB) \
	$(LITEX_ETHERNET) --with-coherent-dma $(LITEX_CACHE) \
	--uart-baudrate 115200 --uart-name $(LITEX_UART_NAME) --output-dir ./$(OUTPUT_DIR)/build/$(BOARD); \
	python3 -m litex.tools.litex_json2dts_linux ./$(OUTPUT_DIR)/build/$(BOARD)/csr.json > ./$(OUTPUT_DIR)/dt/linux.dts;

# Build kernel + rootfs
./$(OUTPUT_DIR)/rootfs.cpio:
	cd buildroot; \
	make O=../$(OUTPUT_DIR)/build/buildroot  BR2_EXTERNAL=../$(BUILDROOT_DEFCONFIG_DIR) litex_soc_basic_defconfig; \
	(cd ../$(OUTPUT_DIR)/build/buildroot && make -j$(8)); \
	cp ../$(OUTPUT_DIR)/build/buildroot/images/rootfs.cpio ../$(OUTPUT_DIR)/rootfs.cpio; \
	cp ../$(OUTPUT_DIR)/build/buildroot/images/Image ../$(OUTPUT_DIR)/Image;

# Compile DT
./$(OUTPUT_DIR)/linux.dtb:
	dtc -O dtb -I dts -o ./$(OUTPUT_DIR)/linux.dtb ./$(OUTPUT_DIR)/dt/linux.dts

# Build OpenSBI
./$(OUTPUT_DIR)/opensbi.bin: dt
	cd $(OPENSBI_DIR); \
	make clean; \
	make $(OPENSBI_PARAMS) -j$(nproc); \
	cp build/platform/generic/firmware/fw_jump.bin ../$(OUTPUT_DIR)/opensbi.bin

clean_software:
	rm -rf ./$(OUTPUT_DIR)/opensbi.bin ./$(OUTPUT_DIR)/linux.dtb
clean_litex:
	rm -rf ./$(OUTPUT_DIR)/build/$(BOARD)
clean_buildroot:
	rm -rf ./$(OUTPUT_DIR)/build/buildroot


prepare: ./tools/riscv64-glibc-ubuntu-22.04-gcc-nightly-2024.04.12-nightly.tar.gz ./tools/xpack-riscv-none-elf-gcc-12.3.0-2-linux-x64.tar.gz ./opensbi_32 ./opensbi_64 ./buildroot
	mkdir -p $(OUTPUT_DIR)
	mkdir -p $(OUTPUT_DIR)/dt
	cp boot.json $(OUTPUT_DIR)

./tools/riscv64-glibc-ubuntu-22.04-gcc-nightly-2024.04.12-nightly.tar.gz:
	mkdir -p tools; cd tools; \
	wget https://github.com/riscv-collab/riscv-gnu-toolchain/releases/download/2024.04.12/riscv64-glibc-ubuntu-22.04-gcc-nightly-2024.04.12-nightly.tar.gz \
	tar -xvzf riscv64-glibc-ubuntu-22.04-gcc-nightly-2024.04.12-nightly.tar.gz

./tools/xpack-riscv-none-elf-gcc-12.3.0-2-linux-x64.tar.gz:
	mkdir -p tools; cd tools; \
	wget https://github.com/xpack-dev-tools/riscv-none-elf-gcc-xpack/releases/download/v12.3.0-2/xpack-riscv-none-elf-gcc-12.3.0-2-linux-x64.tar.gz \
	tar -xvzf xpack-riscv-none-elf-gcc-12.3.0-2-linux-x64.tar.gz

./opensbi_32:
	git clone https://github.com/Dolu1990/opensbi.git opensbi_32 --branch upstream

./opensbi_64:
	git clone https://github.com/riscv-software-src/opensbi.git opensbi_64

./buildroot:
	git clone git://git.busybox.net/buildroot
	cd buildroot; git checkout 2025.02.10;

.PHONY: help opensbi litex_build dt clean_software clean_soc clean_buildroot