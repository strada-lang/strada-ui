# Top-level Makefile for strada-ui

.PHONY: all libui gtk4 webview mobile test test-libui test-gtk4 test-webview test-mobile clean

all: libui gtk4 webview mobile

libui:
	$(MAKE) -C libui all

gtk4:
	$(MAKE) -C gtk4 all

webview:
	$(MAKE) -C webview all

mobile:
	$(MAKE) -C mobile all

test: test-libui test-gtk4 test-webview test-mobile

test-libui:
	$(MAKE) -C libui test

test-gtk4:
	$(MAKE) -C gtk4 test

test-webview:
	$(MAKE) -C webview test

test-mobile:
	$(MAKE) -C mobile test

clean:
	$(MAKE) -C libui clean
	$(MAKE) -C gtk4 clean
	$(MAKE) -C webview clean
	$(MAKE) -C mobile clean
