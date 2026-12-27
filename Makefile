PREFIX  ?= $(HOME)/.local
CC      ?= cc
LTO     := $(shell echo 'int main(void){return 0;}' > .lto.c; $(CC) -flto=auto .lto.c -o .lto 2>/dev/null && echo -flto=auto; rm -f .lto .lto.c)
CFLAGS  ?= -O2 $(LTO)
STD      = -std=gnu11
WARN     = -Wall -Wextra
SRC      = $(wildcard src/*.c)
OBJ      = $(SRC:src/%.c=build/%.o)
PCRE    := $(shell pkg-config --cflags --libs libpcre2-8 2>/dev/null || echo -lpcre2-8)

raiscode: $(OBJ)
	$(CC) $(CFLAGS) $(LDFLAGS) -Wl,-O1,--as-needed,-z,relro -s -o $@ $^ $(PCRE) -pthread -ldl

build/%.o: src/%.c src/hc.h Makefile
	@mkdir -p build
	$(CC) $(STD) $(CFLAGS) $(WARN) -pthread -c -o $@ $<

# address and undefined-behaviour sanitizers, used by the tests
debug: $(SRC) src/hc.h
	@mkdir -p build
	$(CC) $(STD) -g -O1 -fsanitize=address,undefined -fno-omit-frame-pointer $(WARN) -o build/raiscode-debug $(SRC) $(PCRE) -pthread -ldl

test: debug
	python3 tests/run.py build/raiscode-debug

install: raiscode
	install -Dm755 raiscode $(DESTDIR)$(PREFIX)/bin/raiscode
	ln -sf raiscode $(DESTDIR)$(PREFIX)/bin/rc
	install -Dm644 raiscode.desktop $(DESTDIR)$(PREFIX)/share/applications/raiscode.desktop

uninstall:
	rm -f $(DESTDIR)$(PREFIX)/bin/raiscode $(DESTDIR)$(PREFIX)/bin/rc $(DESTDIR)$(PREFIX)/share/applications/raiscode.desktop

clean:
	rm -rf build raiscode

.PHONY: debug test install uninstall clean
