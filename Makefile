CC     = gcc
CFLAGS = -Wall -Wextra -pthread -O2
TARGET = game_server
PYTHON ?= $(or $(if $(VIRTUAL_ENV),$(VIRTUAL_ENV)/bin/python),$(wildcard .venv/bin/python),$(wildcard venv/bin/python),$(wildcard $(HOME)/.venvs/lego-party/bin/python),python3)

all: $(TARGET)

$(TARGET): server.c sumo.h color_rush.h racers.h blaster.h trails.h tower.h run.h pixel.h ice.h crown.h lava.h stack.h alien.h rescue.h shop.h rocket.h
	$(CC) $(CFLAGS) -o $(TARGET) server.c -lm
	@echo "OK: ./$(TARGET)"

run: $(TARGET)
	"$(PYTHON)" run_game.py

clean:
	rm -f $(TARGET)

-include .cosmic.mk
GODOT ?= $(or $(wildcard $(HOME)/.local/bin/godot),godot)

demo-3d:
	"$(GODOT)" --path godot -- --demo

benchmark-3d:
	"$(GODOT)" --path godot -- --demo --shots

check-round-reset:
	"$(GODOT)" --headless --path godot --script res://check_round_reset.gd

check-sound-transition:
	"$(GODOT)" --headless --path godot --script res://check_sound_transition.gd

check-match:
	"$(GODOT)" --path godot --script res://check_match.gd

check-flow:
	mkdir -p captures
	$(CC) $(CFLAGS) -o captures/test-flow tests/flow.c -lm
	./captures/test-flow

check-practice:
	mkdir -p captures
	$(CC) $(CFLAGS) -o captures/test-practice tests/practice.c -lm
	./captures/test-practice

check-rocket:
	mkdir -p captures
	$(CC) $(CFLAGS) -o captures/test-rocket tests/rocket.c -lm
	./captures/test-rocket

check-shop:
	mkdir -p captures
	$(CC) $(CFLAGS) -o captures/test-shop tests/shop.c -lm
	./captures/test-shop

check-rescue:
	mkdir -p captures
	$(CC) $(CFLAGS) -o captures/test-rescue tests/rescue.c -lm
	./captures/test-rescue

check-alien:
	mkdir -p captures
	$(CC) $(CFLAGS) -o captures/test-alien tests/alien.c -lm
	./captures/test-alien

check-stack:
	mkdir -p captures
	$(CC) $(CFLAGS) -o captures/test-stack tests/stack.c -lm
	./captures/test-stack

check-climb:
	mkdir -p captures
	$(CC) $(CFLAGS) -o captures/test-climb tests/climb.c -lm
	./captures/test-climb

check-ice:
	mkdir -p captures
	$(CC) $(CFLAGS) -o captures/test-ice tests/ice.c -lm
	./captures/test-ice

check-pixel:
	mkdir -p captures
	$(CC) $(CFLAGS) -o captures/test-pixel tests/pixel.c -lm
	./captures/test-pixel

check-run:
	mkdir -p captures
	$(CC) $(CFLAGS) -o captures/test-run tests/run.c -lm
	./captures/test-run

check-tower:
	mkdir -p captures
	$(CC) $(CFLAGS) -o captures/test-tower tests/tower.c -lm
	./captures/test-tower

check-trails:
	mkdir -p captures
	$(CC) $(CFLAGS) -o captures/test-trails tests/trails.c -lm
	./captures/test-trails

check-blaster:
	mkdir -p captures
	$(CC) $(CFLAGS) -o captures/test-blaster tests/blaster.c -lm
	./captures/test-blaster

check-race:
	mkdir -p captures
	$(CC) $(CFLAGS) -o captures/test-race tests/race.c -lm
	./captures/test-race

check-rush:
	mkdir -p captures
	$(CC) $(CFLAGS) -o captures/test-rush tests/rush.c -lm
	./captures/test-rush

check-sumo:
	mkdir -p captures
	$(CC) $(CFLAGS) -o captures/test-sumo tests/sumo.c -lm
	./captures/test-sumo

check-pong:
	mkdir -p captures
	$(CC) $(CFLAGS) -o captures/test-pong tests/pong.c -lm
	./captures/test-pong

run-3d: $(TARGET)
	GODOT="$(GODOT)" "$(PYTHON)" run_game.py --3d

.PHONY: all run clean demo-3d run-3d benchmark-3d check-match check-round-reset check-sound-transition check-pong check-sumo check-rush check-race check-blaster check-trails check-tower check-run check-flow check-practice check-pixel check-ice check-climb check-rocket check-shop check-rescue check-alien check-stack
