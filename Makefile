PREFIX ?= /usr/local
BINDIR ?= $(PREFIX)/bin

install:
	install -d "$(DESTDIR)$(BINDIR)"
	install -m 755 walldown "$(DESTDIR)$(BINDIR)/walldown"

uninstall:
	rm -f "$(DESTDIR)$(BINDIR)/walldown"

test:
	sh tests/run.sh

.PHONY: install uninstall test
