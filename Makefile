# Top-level Makefile for strada-ui

.PHONY: all libui gtk4 webview mobile stradagui raylib test test-libui test-gtk4 test-webview test-mobile test-stradagui test-raylib clean

all: libui gtk4 webview mobile stradagui raylib

libui:
	$(MAKE) -C libui all

gtk4:
	$(MAKE) -C gtk4 all

webview:
	$(MAKE) -C webview all

mobile:
	$(MAKE) -C mobile all

stradagui: libui gtk4
	$(MAKE) -C stradagui all

raylib:
	$(MAKE) -C raylib all

test: test-libui test-gtk4 test-webview test-mobile test-stradagui test-raylib

test-libui:
	$(MAKE) -C libui test

test-gtk4:
	$(MAKE) -C gtk4 test

test-webview:
	$(MAKE) -C webview test

test-mobile:
	$(MAKE) -C mobile test

test-stradagui:
	$(MAKE) -C stradagui test

test-raylib:
	$(MAKE) -C raylib test

clean:
	$(MAKE) -C libui clean
	$(MAKE) -C gtk4 clean
	$(MAKE) -C webview clean
	$(MAKE) -C mobile clean
	$(MAKE) -C stradagui clean
	$(MAKE) -C raylib clean
