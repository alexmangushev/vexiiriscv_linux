# Prepare 
- Install [Litex](https://github.com/enjoy-digital/litex/wiki/Installation)
- Update boards files from litex-boards dir
- Build all through Makefile

# VARS
- BOARD - `qmtech_kintex7_devboard` or `aliexpress_rk_xcku5p`, default qmtech_kintex7_devboard
- CPU_VARIANT - `RV64` or `RV32`, default `RV64`
- CPU_COUNT - count of vexiiriscv cores, default 2
- VGA - VGA controller, `True` or `False`, default `True`
- USB - USB controller, `True` or `False`, default `True`
- ETHERNET - Ethernet controller `True` or `False`, default `True`

# Targets
- prepare - Prepare dirs and toolchain
- litex_build - Build SoC and create
- dt - Compile DT
- opensbi - Build OpenSBI with DTB
- buildroot_build - Build Kernel and RootFS
- clean_litex - Clean
- clean_software - clean DT and OpenSBI
- clean_buildroot - clean buildroot dir 

# Create SoC
```shell
# set tool, create dirs, build FPGA bitstream and create DT
make prepare litex_build;
```

# Build OpenSBI
```shell
# Update DT if it need and compile to DTB
# Check rootfs size after build and correct initrd in DT.
# To enable display data in monitor, add to bootargs console=tty0
make dt;
# OpenSBI without payload and with DT
make opensbi;
```

# Buildroot (Kernel + rootFS)
```shell
make buildroot_build;
```
<!-- # Linux kernel
```shell
git clone git@github.com:Dolu1990/litex-linux.git
cd litex-linux
git checkout f5ee078b
cp ../linux.config .config
export CROSS_COMPILE=../tools/riscv/bin/riscv64-unknown-linux-gnu-
make -j$(nproc) ARCH=riscv oldconfig
make -j$(nproc) ARCH=riscv all
ls vmlinux               # Kernel elf (has symboles, usefull for debug)
ls arch/riscv/boot/Image # Kernel binary
cp ./arch/riscv/boot/Image ../images/Image
cd ..
unset CROSS_COMPILE
``` -->

# Prepare SD
```shell
TODO
```

# Serial terminal
```shell
sudo chown user:user /dev/ttyUSB0
cu -l /dev/ttyUSBx -s 115200
```
or
```shell
litex_term /dev/ttyUSBx
```