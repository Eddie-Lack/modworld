# Builds and runs the pack's test with the game's test engine. tools/game.sh fetches the game first. Run from the
# game's folder: make -f Makefile -f ../../packs/party-games/tests/party.mk party (needs the ROM in GLOVER_ROM).
PARTY := ../../packs/party-games
PARTY_SRC := $(PARTY)/tests/party.c $(filter-out tests/rom/hide.c,$(HIDE_ROM_SRC))

party-build: savestates
	@mkdir -p build/tests
	$(CC) -m64 -std=gnu99 -O2 -g -Wall -Wextra -Werror -no-pie -I. -o build/tests/party $(PARTY_SRC) $(ENGINE_LINUX) \
	    -lm -lrt -lpthread
	$(MINGW64) -std=gnu99 -O2 -Wall -Wextra -Werror -static -Wl,--disable-dynamicbase -Wl,--disable-reloc-section \
	    -I. -o build/tests/party.exe $(PARTY_SRC) $(ENGINE_WINDOWS) -lm

party: party-build
	build/tests/party "$$GLOVER_ROM" $(PARTY) > build/tests/party.out || { cat build/tests/party.out; exit 1; }
	tail -1 build/tests/party.out
	WINEDEBUG=-all WINEPREFIX=$(WINEPREFIX64) $(WINE64) build/tests/party.exe "$$GLOVER_ROM" $(PARTY) | tr -d '\r' \
	    > build/tests/party-windows.out
	cmp build/tests/party.out build/tests/party-windows.out
