CA65    ?= ca65
LD65    ?= ld65
PYTHON  ?= python3

BUILD   := build
BIOS    := bios
KERNEL  := kernel
SHDIR   := shell
DISK    := disk
TOOLS   := tools

# Default disk backend: ROM Disk stub (swap to sddisk.o for ESP32 SD later)
DISK_BACKEND ?= romdisk

BIOS_OBJS := \
	$(BUILD)/header.o \
	$(BUILD)/boot.o \
	$(BUILD)/console.o \
	$(BUILD)/keyboard.o \
	$(BUILD)/chr.o

KERNEL_OBJS := \
	$(BUILD)/kernel.o \
	$(BUILD)/cmds.o \
	$(BUILD)/files.o \
	$(BUILD)/disk.o \
	$(BUILD)/ramdisk.o \
	$(BUILD)/$(DISK_BACKEND).o

SH_OBJS := \
	$(BUILD)/shell.o \
	$(BUILD)/linedit.o

OBJS    := $(BIOS_OBJS) $(KERNEL_OBJS) $(SH_OBJS)
ROM     := $(BUILD)/sc-dos.nes
CHR     := $(BIOS)/font.chr

CA65FLAGS := -I $(BIOS) --feature force_range -g

MESEN   ?= $(TOOLS)/emu/Mesen.app/Contents/MacOS/Mesen
TESTLUA ?= $(TOOLS)/mesen/test_shell.lua

.PHONY: all clean font test run

all: $(ROM)

font: $(CHR)

$(CHR): assets/Groria.fnt $(TOOLS)/fnt2chr.py
	$(PYTHON) $(TOOLS)/fnt2chr.py -i assets/Groria.fnt -o $(CHR)

$(BUILD):
	mkdir -p $(BUILD)

$(BUILD)/header.o $(BUILD)/boot.o $(BUILD)/console.o $(BUILD)/keyboard.o $(BUILD)/chr.o: $(BUILD)/%.o: $(BIOS)/%.s $(CHR) | $(BUILD)
	$(CA65) $(CA65FLAGS) -o $@ $<

$(BUILD)/kernel.o $(BUILD)/cmds.o $(BUILD)/files.o: $(BUILD)/%.o: $(KERNEL)/%.s | $(BUILD)
	$(CA65) $(CA65FLAGS) -o $@ $<

$(BUILD)/shell.o $(BUILD)/linedit.o: $(BUILD)/%.o: $(SHDIR)/%.s | $(BUILD)
	$(CA65) $(CA65FLAGS) -o $@ $<

$(BUILD)/disk.o $(BUILD)/ramdisk.o $(BUILD)/romdisk.o $(BUILD)/sddisk.o: $(BUILD)/%.o: $(DISK)/%.s | $(BUILD)
	$(CA65) $(CA65FLAGS) -o $@ $<

$(ROM): $(OBJS) $(BIOS)/nes.cfg
	$(LD65) -C $(BIOS)/nes.cfg -o $@ $(OBJS) -m $(BUILD)/sc-dos.map

test: $(ROM)
	ROOT=$(CURDIR) $(MESEN) --testRunner $(ROM) $(TESTLUA) --debug.scriptWindow.allowIoOsAccess=true

run: $(ROM)
	open -a $(TOOLS)/emu/Mesen.app $(ROM)

clean:
	rm -rf $(BUILD)
