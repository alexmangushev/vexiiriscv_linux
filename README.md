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
export SDCARD=/dev/sda
export SDCARD_P1=${SDCARD}1
export SDCARD_P2=${SDCARD}2

# Write the partition table
(
echo o
echo n
echo p
echo 1
echo
echo +100M
echo y
echo n
echo p
echo 2
echo
echo +1G
echo y
echo t
echo 1
echo b
echo p
echo w
) | sudo fdisk $SDCARD

sudo mkfs.vfat $SDCARD_P1
sudo mkfs.ext4 $SDCARD_P2

# copy boot.json Image opensbi.bin rootfs.cpio to $SDCARD_P1
```

# Prepare RootFS on SD
```shell
# If you whant mount rootfs not from ram
# Modify bootargs = root/dev/mmcblk0p2 rw
# Open terminal in $SDCARD_P2
sudo tar -xzf <path to rootfs.tar.gz> -C .

# on boot.json remove 
# "rootfs.cpio" : ...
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