# Top-level Makefile for strada-ui

.PHONY: all libui gtk4 webview test test-libui test-gtk4 test-webview clean

all: libui gtk4 webview

libui:
	$(MAKE) -C libui all

gtk4:
	$(MAKE) -C gtk4 all

webview:
	$(MAKE) -C webview all

test: test-libui test-gtk4 test-webview

test-libui:
	$(MAKE) -C libui test

test-gtk4:
	$(MAKE) -C gtk4 test

test-webview:
	$(MAKE) -C webview test

clean:
	$(MAKE) -C libui clean
	$(MAKE) -C gtk4 clean
	$(MAKE) -C webview clean
