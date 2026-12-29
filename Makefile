PREFIX ?= $(HOME)/.local/bin
BINARY = .build/release/safeKey

.PHONY: build test install

build:
	swift build -c release
	codesign --force --sign - --options runtime $(BINARY)

test:
	swift test

install: build
	install -m 755 $(BINARY) $(PREFIX)/safeKey
