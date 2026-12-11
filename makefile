# ---------------------------------------------------------
# TanyTerm Makefile
# ---------------------------------------------------------

# Tools
CA65 = ca65
LD65 = ld65

# Flags
FLAGS = -t vic20
CONFIG = -C tt.cfg

# Default Target
all: tt.prg
#	c1541 /home/rick/Sync/Computers/Commodore/Disks/VIC-20.d64 < inst.txt
#	c1541 tt.d64 < inst.txt

# Assemble Source into Objects
tt.o: tt.s
	$(CA65) $(FLAGS) tt.s -o tt.o

# Link Objects into Executables
tt.prg: tt.o
	$(LD65) $(CONFIG) tt.o -o tt.prg

# Clean Build Artifacts
clean:
	rm -f *.o *.prg