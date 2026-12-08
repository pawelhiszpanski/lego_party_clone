CC     = gcc
CFLAGS = -Wall -Wextra -pthread -O2
TARGET = game_server
PYTHON ?= $(or $(if $(VIRTUAL_ENV),$(VIRTUAL_ENV)/bin/python),$(wildcard .venv/bin/python),$(wildcard venv/bin/python),$(wildcard $(HOME)/.venvs/lego-party/bin/python),python3)

all: $(TARGET)

$(TARGET): server.c
	$(CC) $(CFLAGS) -o $(TARGET) server.c -lm
	@echo "OK: ./$(TARGET)"

run: $(TARGET)
	"$(PYTHON)" run_game.py

clean:
	rm -f $(TARGET)

.PHONY: all run clean
