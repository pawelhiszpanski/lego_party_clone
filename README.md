# Cosmic Party

A local multiplayer party game for **2–4 players**. Put the game on a TV or monitor, scan the lobby QR code, and use your phone as a controller. Everyone plays on the same screen. No mobile app is required.

[Quick start](#quick-start) · [Play over Wi-Fi](#play-over-wi-fi) · [Minigames](#minigames) · [Architecture](#architecture) · [Protocol](#protocol) · [Testing](#testing-and-performance)

![Four players voting for a minigame in the Godot display](screenshots/match/vote.png)

Cosmic Party was built for a **Concurrent and Distributed Processing** course. The Godot 4 display and the original Pygame display share the same C game server, Python bridge, and [browser controllers](screenshots/controller/).

### Language and sound

In the Godot lobby, click the [Polish](screenshots/match/lobby-pl.png) or [English](screenshots/match/lobby-en.png) flag, or press **L** to switch languages. The QR code passes the lobby language to new controllers. Players can also choose a language on the [join screen](screenshots/controller/join-pl.png) or in the phone lobby. A saved browser choice takes priority over the QR code. Changing it only affects that device.

Click the speaker in the Godot lobby or press **M** at any time to mute or unmute. Godot remembers both preferences. The shared display plays the lobby music, countdown, minigame effects and podium fanfare. Phones stay silent. The original Pygame display is unchanged.

## Quick start

Run commands from the repository root on Linux or Ubuntu under WSL. For the offline demo, you only need Make and Godot. The project was tested with **Godot 4.5.1 Standard** using the Compatibility renderer.

```bash
make demo-3d
```

Press **Space → A → Space** to practice the first game on the ballot. Press **R** to start the scored round. Use the arrow keys to control the selected astronaut and **Space** to dash in Cosmic Sumo. To preview the victory ceremony immediately, press **P** in the lobby.

| Where | Keys | Action |
| --- | --- | --- |
| Lobby | **1–4** | Add or remove an astronaut and select that platform. The demo starts with four astronauts. |
| Lobby | **Tab** | Move the gold selection frame. |
| Lobby | **R**, **C**, **F** | Toggle readiness, cycle suit colors, or change facial expression, respectively. |
| Lobby | **Space** | Launch the crew and open voting. |
| Voting | **1–4**, then **A–D** | Choose a player and cast their vote. Press **Space** to finish voting early. |
| Arena | **Arrow keys** | Move the last selected player. For Pong, use **↑ ↓** on side paddles or **← →** on top and bottom paddles. |
| Podium | **Space** | After four seconds, start a new vote with the same crew and reset scores. |
| Any demo scene | **Esc** | Return to the lobby. |

The demo runs one round before showing the podium. Keep at least two astronauts in the lobby for Hot Potato. In either Godot mode, **F11** toggles fullscreen. Close the window to quit.

Make looks for Godot at `~/.local/bin/godot`, then on `PATH`. To use another executable, run `make demo-3d GODOT=/path/to/godot`. For Windows rendering with a WSL backend, see [Windows and WSL](#windows-and-wsl).

## Play over Wi-Fi

### Install the backend

You need Make, GCC with POSIX threads (`pthread`) and the math library (`-lm`), and Python 3.10 or later. Try Python 3.12 if a Pygame wheel is unavailable for your Python version.

```bash
python3 -m venv .venv
source .venv/bin/activate
python3 -m pip install -r requirements.txt
```

### Start one display

| Command | What it starts |
| --- | --- |
| `make run-3d` | C server, Python bridge, and the Godot 3D display |
| `make run` | The same backend with the Pygame display |
| `make` | Builds the C server only |

Both launchers build the server if needed. Run only one launcher at a time. Close the display window or press **Ctrl+C** in the terminal to stop the session.

Make checks the active virtual environment, `./.venv`, `./venv`, and `~/.venvs/lego-party` in that order, then falls back to `python3`. Override the interpreter with `make run-3d PYTHON=/path/to/venv/bin/python`.

To run the components separately, build with `make`, then run `python3 bridge.py` and `python3 game_display.py` in separate terminals with the virtual environment active. The bridge starts the C server. For Godot, open [godot/project.godot](godot/project.godot) and press **F5** with the bridge running, or pass `--demo` as a user argument for offline play. The scenes are built at runtime.

### Join a room

1. Connect the phones to the same local network as the host computer.
2. Scan the lobby QR code to fill in the room PIN automatically. Alternatively, open the controller URL shown in the lobby or terminal and enter the PIN.
3. Pick a unique name and tap **Join Game**. Use **Edit astronaut** to choose a suit color and facial expression, then tap **Save**.
4. The first player is the host and chooses **3, 5, or 8 rounds**. The default is 5. The match starts when at least two players are connected and everyone is ready.

Keep the phone upright to join and customize your astronaut. Turn it sideways when voting starts. If auto-rotation is locked, tap **Rotation locked? Rotate controls** and hold the phone with its top edge on the left. The controller stays in landscape through practice, play and the podium. It returns to the lobby layout automatically.

[Movement controls](screenshots/controller/realjoy.png) are on the left and actions are on the right. In Coins, Hot Potato, Falling Floor and Color Rush, either stick moves your astronaut. Buttons use your astronaut’s color, and supported phones give short vibration feedback.

On the join screen, **Watch** opens a spectator view with the room PIN. The host can enable **Quick mode** below the round selector to skip practice for the entire match, including rematches. Voting and the three-second countdown stay in place. By default, after each vote everyone can [practice the selected game](screenshots/match/practice.png) together using the regular controls. Practice has no time limit or match points. Tap **Ready** on your phone when comfortable. You can keep playing or tap again to cancel. Once everyone is ready, the arena expands and the scored round starts from scratch after a three-second countdown.

### If the phone cannot connect

The bridge normally picks the IPv4 address associated with the default route. If it picks a VPN or WSL address, or there is no default route, supply the computer's LAN address. Replace the example address with one reachable from the phones.

```bash
CONTROLLER_IP=192.168.0.113 make run-3d
# For Pygame, use this instead
CONTROLLER_IP=192.168.0.113 make run
```

### Windows and WSL

- With WSL 2 in NAT mode, use the Windows host's LAN address for `CONTROLLER_IP`. Forward TCP port **8080** from Windows to WSL and allow inbound connections on that port from the local network. Setting the advertised address alone does not forward traffic.
- If WSL uses software rendering (`llvmpipe`), run the Windows Godot executable with the backend in WSL. Keep the project on a Windows drive and run Make from your default WSL distribution.
- Set `GODOT` on the command line or add the following line to the local, Git-ignored `.cosmic.mk`. Adjust the path to your installation.

```make
GODOT ?= /mnt/c/Tools/Godot_v4.5.1-stable_win64_console.exe
```

The launcher passes the selected Python interpreter to Godot for QR code generation. When running the Windows executable from WSL, Godot invokes that interpreter through `wsl.exe`.

## Minigames

Before every round, tap a planet on your phone. Voting lasts up to **10 seconds**. Once everyone votes, at most two seconds remain to change your choice. Completed games are excluded from both the ballot and Random until the next match. The server randomly breaks ties between the options with the most votes. The camera flies toward the winning planet. A white flash reveals the practice arena. After everyone confirms readiness, the arena expands to full screen for the **3–2–1** countdown.

Each round offers **three distinct games** in slots A–C. Everyone sees the same choices. Slot D always draws from all twenty games, including the seventeen missing from the ballot.

![Cosmic Sumo](screenshots/match/sumo.png)

| Vote | Game | How to play |
| --- | --- | --- |
| A–C | [Coins](screenshots/match/coins.png) | Steer with the joystick and collect as many spinning coins as possible in **30 seconds**. The highest score wins. |
| A–C | [Pong](screenshots/match/pong.png) | Defend your own side. Play a classic duel with two players or stay alive on a triangle or square with three or four. |
| A–C | [Hot Potato](screenshots/match/Hot%20Potato.png) | The bomb explodes after a random **15–30 seconds**, with no visible timer or audible countdown. After holding it for **1.5 seconds**, you automatically pass it to the nearest opponent inside the ring. Passing never resets the fuse. Whoever holds the bomb when it explodes is out. |
| A–C | [Falling Floor](screenshots/match/Falling%20Floor.png) | Use the joystick to stay on an **8 × 6** platform grid. You have **1.5 seconds** to leave orange, cracking tiles. More tiles fall each wave. Stepping into an existing hole also eliminates you. The last player standing wins. |
| A–C | [Cosmic Sumo](screenshots/match/sumo.png) | Knock rivals off a shrinking ring. Use the left stick to aim and tap **DASH** with your right thumb. With the stick centered, dash toward the nearest unshielded rival. |
| A–C | [Color Rush](screenshots/match/color-rush.png) | Paint the floor with your suit color. Cross a rival's trail to take their tiles. The most tiles after **45 seconds** wins. |
| A–C | [Cosmic Racers](screenshots/match/moon-circuit.png) | Race three laps of Moon Circuit. Cut inside on bends, slide through turns and hit blue boost pads. |
| A–C | [Blaster Battle](screenshots/match/blaster-battle.png) | Hold FIRE and use cover. Score the most eliminations in 60 seconds. |
| A–C | [Light Trails](screenshots/match/light-trails.png) | Ride a neon bike, cut off rivals and be the last rider standing. |
| A–C | [Tower Trouble](screenshots/match/tower-trouble.png) | Build the tallest tower and steal blocks from rivals. |
| A–C | [Cosmic Run](screenshots/match/cosmic-run.png) | Dodge swinging hammers and jump over rotating arms and hurdles. |
| A–C | [Pixel Pulse](screenshots/match/pixel-pulse.png) | Recreate three patterns before anyone else. |
| A–C | [Frost Drift](screenshots/match/frost-drift.png) | Lock your aim and slide into high-value ice zones. |
| A–C | [Crown Chase](screenshots/match/crown-chase.png) | Hold the crown for the longest total time. |
| A–C | [Lava Climb](screenshots/match/lava-climb.png) | Outrun the rising lava on a shared course. |
| A–C | [Sky Stack](screenshots/match/sky-stack.png) | Time each drop to build the tallest skyscraper. |
| A–C | [Rocket Rush](screenshots/match/rocket-rush.png) | Fly through moving asteroid belts and dock first. |
| A–C | [Shopping Chaos](screenshots/match/shopping-chaos.png) | Race for the requested space goods. |
| A–C | [Lunar Rescue](screenshots/match/lunar-rescue.png) | Land upright to rescue stranded astronauts. |
| A–C | [Alien Abduction](screenshots/match/alien-abduction.png) | Beam up farm animals and ram rival saucers. |
| **D** | Random | Pick from all games not yet played in this match, including games outside the ballot. |

### Astronaut customization

Open **Edit astronaut** on the phone to preview a color, expression and headwear, then tap **Save**. Hats can be shared. In the 3D demo, press **H** to cycle through the styles for the selected astronaut.

### Crown Chase

Grab the crown at the center and keep it for as much of the 60-second round as possible. Steal it by dashing into its holder after the 1.5-second shield expires. Use the side portals and jump pads to escape. Steer with the left stick and tap Dash with your right thumb. In the demo, use the arrow keys and Space.

![Crown Chase](screenshots/match/crown-chase.png)

### Alien Abduction

Move your saucer over an animal and hold **Beam** until the lift completes. Releasing the button, drifting away or colliding with another saucer drops the animal. Chickens earn 1 point, sheep 2 and cows 3. The golden cow appears after 12 seconds and earns 7 points. It returns 14 seconds after capture. The highest score after 45 seconds wins. The demo uses arrow keys and Space.

![Alien Abduction](screenshots/match/alien-abduction.png)

### Lunar Rescue

Steer left or right and hold **Thrust** to climb. The stick controls rotation. Releasing it keeps your angle, so countersteer to level the ship and release thrust to descend. Land on both feet on the flashing white pad and stay upright for one continuous second. Other ships can knock you off. The first successful rescue scores one point and lights the pad in the winner's color before a different pad activates. Most rescues in 60 seconds wins. The demo uses the arrow keys and Space.

![Lunar Rescue](screenshots/match/lunar-rescue.png)

### Shopping Chaos

Your corner shows the product you need. Each quadrant starts with one of each product. Every six seconds only empty stands refill with their original products. Tap **Grab** next to a product, then return to your corner for automatic delivery. Tap **Drop** to leave it on the ground for anyone to pick up for six seconds, without a penalty. A match earns 3 points and advances your order. A mistake costs 2 points, even below zero, and leaves the order unchanged. The highest total after 48 seconds wins. Use the arrow keys and Space in the demo.

![Shopping Chaos](screenshots/match/shopping-chaos.png)

### Rocket Rush

Steer left or right and hold NITRO to climb. Release to descend. Each asteroid belt has three openings. Watch for moving rocks and collisions with other rockets. Reach the shuttle bay at 3,000 before your rivals. A colored triangle tracks your rocket below the camera. Hold NITRO for extra thrust until you return to view. If nobody docks within 60 seconds, the highest pilot wins. Use the arrow keys and Space in the demo.

![Rocket Rush](screenshots/match/rocket-rush.png)

### Sky Stack

Tap **Drop** (Space in the demo) when the incoming floor lines up with your roof. Blocks approach from four sides in rotation and speed up every six floors. An off-center landing narrows the next floor. A perfect drop preserves the current dimensions. Only the overlapping part of an off-center floor remains. A miss costs a short delay, then you can try again. The tallest building after 45 seconds wins.

![Sky Stack](screenshots/match/sky-stack.png)

### Lava Climb

Everyone gets the same 36-level route and an independent camera. Reach the top first or be the last survivor as the lava accelerates. Green platforms power up your next jump and blue ones boost movement for four seconds. Steer left or right and tap Jump, or hold it to jump on landing. The demo uses Left, Right and Space.

![Lava Climb](screenshots/match/lava-climb.png)

### Frost Drift

Aim with the joystick. Power cycles between 10% and 100%. Tap **Lock** to freeze your direction and power. Everyone launches together when the last player locks in. Bounce off the boards and other astronauts. The zone under your center when everyone stops determines your points. The next turn redraws the zones while keeping everyone at their landing positions.

The rink changes before each of three slides. The highest total wins, with ties shared. In the desktop demo, aim with the arrow keys and press Space to lock.

![Frost Drift](screenshots/match/frost-drift.png)

### Pixel Pulse

Everyone receives the same three random 5×5 patterns in the same order. Copy the pattern above your board. Use the four arrows to move the white cursor and tap **Paint** or **Erase** to toggle a cell. Hold an arrow to repeat. In the desktop demo, use the arrow keys and Space.

An exact match lights a progress indicator and clears your board for the next pattern. The first player to complete all three wins.

![Pixel Pulse](screenshots/match/pixel-pulse.png)

### Cosmic Run

Race across three straights. Your runner moves forward and turns automatically. Slide the joystick up or down to steer, even when running to the left. Tap **Jump** to clear obstacles. Cross the green arrows on foot for a speed boost. Rotating platforms pull you sideways, and hits briefly stun you. The first runner across the finish wins. If nobody finishes within 45 seconds, the furthest runner wins.

In the desktop demo, use Up and Down to steer and Space to jump.

![Cosmic Run](screenshots/match/cosmic-run.png)

### Tower Trouble

Build the tallest tower in 60 seconds. Move with the joystick and tap **Grab** near a block. Return to your base to stack it automatically. Gold blocks add three levels. Other blocks add one.

A rocket appears in the center after 10 seconds and every 15 seconds after that. Grab it, aim at a rival's nonempty tower with the joystick and tap **Fire**. The rocket knocks off up to five blocks after half a second.

Tap **Steal** at an opponent's tower to take the top block. The tower then gets two seconds of protection. **Dash** into a rival to stun them and destroy their carried block, including gold. A knocked-out rocket can still be picked up. In the desktop demo, use the arrow keys, E to grab or steal, and Space to dash.

![Tower Trouble](screenshots/match/tower-trouble.png)

### Light Trails

![Light Trails arena](screenshots/match/light-trails.png)

Bikes accelerate automatically on a 40 × 30 grid. Tap **Left** or **Right** to turn 90° at the next grid point, relative to the bike. The middle arrow shows your current heading. Only the first tap per grid step counts. The demo uses **←** and **→**.

Avoid the outer rails and every trail, including your own. Trails stay on the board after a crash. Riders entering the same cell simultaneously or swapping cells both crash. If the last riders crash together, they share the win.

![Light Trails controls](screenshots/match/trail-controller.png)

### Blaster Battle

Use the left stick to move and hold **FIRE** to shoot the nearest visible opponent. Two pylons shelter each starting corner. The central pylon blocks diagonal shots. Move out of cover to find a clear shot. Tap **DODGE** to dash in your last movement direction and avoid damage for 0.2 seconds. Dodge recharges in two seconds.

Four hits knock out an astronaut. Respawn takes about 1.5 seconds and grants 1.5 seconds of protection, which ends when you shoot. Each knockout earns one KO. Tied leaders each earn a match point.

![Blaster controls](screenshots/match/blaster-controller.png)

In the demo, move with the arrow keys, fire with **Space** and dodge with **Shift**.

### Cosmic Racers

![Moon Circuit](screenshots/match/moon-circuit.png)

Turn your phone sideways. The kart accelerates automatically and follows the road with steering assistance. Your held item appears above the kart. Tap or slide on the left pad to steer relative to the kart. Full steering takes 48% of the distance from the center to the edge. Release to center the steering.

Hold **DRIFT** with your right thumb while steering into a bend. Release when the ring fills for a short turbo boost. Blue arrows also boost your speed. Contact can push you off line, and scraping the barriers costs speed. The first kart across the line after three laps wins.

Drive through the purple boxes to roll an item, up to three times per lap. Each kart has its own roll and can hold one item. Tap the icon beside **DRIFT** to use it while steering.

| Item | Effect |
| --- | --- |
| Rocket | Locks onto the next kart ahead. The target gets a warning before launch. The leader cannot roll a rocket. |
| Mine | Drops behind you and spins the first opponent who hits it. |
| Oil | Leaves a slick that temporarily reduces steering grip. |
| Shield | Blocks one attack within four seconds. |
| Nitro | Boosts speed for two seconds. |

![Landscape controller](screenshots/match/race-controller.png)

In demo mode select the letter next to Cosmic Racers, press **Space**, then steer with **← →** and hold **Space** to drift. Press **E** to use your item. The other karts drive themselves.

### Color Rush

In Color Rush, the **16 × 12** board tracks current ownership. Each captured tile adds one to your score and removes one from its previous owner. A tile contested on the same tick keeps its color. Tied leaders each earn a match point.

Yellow arrows give extra speed. A pink plus also paints the four adjacent tiles. Walk over a pickup to activate it for **four seconds**. The first appears after three seconds, then a new one appears every seven seconds.

### Cosmic Sumo

In Cosmic Sumo, each player starts with **three lives**. Dash recharges in **2.5 seconds**. After a fall, you return near the center with one second of protection. Dashing ends protection early. The last player standing wins. If the last players fall together, they share the point. At **75 seconds**, players with the most lives share the win.

### Pong arenas and controls

| Players | Arena | Win condition |
| --- | --- | --- |
| 2 | [Classic court](screenshots/match/pong.png) | Score three goals. The top and bottom walls reflect the ball. |
| 3 | [Triangle](screenshots/match/pong-3.png) | Defend the left slope, right slope, or base. |
| 4 | [Square](screenshots/match/pong-4.png) | Each player defends one of the four edges. |

With three or four players, everyone starts with **three lives**. A miss costs one life. After the third miss your paddle disappears, your side becomes a reflecting wall and the remaining players keep playing on the same court. The last player with a life wins the round.

Your phone shows your side and paddle color. Tap anywhere on the control panel or slide a thumb to aim. Use [vertical movements](screenshots/controller/pong-vertical.png) on the left and right, including the sloped sides of the triangle. Moving up always takes you toward the apex. Use [horizontal movements](screenshots/controller/pong-horizontal.png) on the top and bottom. The white line marks your target and the colored paddle tracks the server position. Lift your finger and the paddle stays at its destination.

In the demo, leave all four astronauts for a square or press **4** in the initial lobby to remove one for a triangle. Press **Space**, select the letter shown for Pong and press **Space** again. If Pong is missing, press **Esc** and reopen voting. You can select your player with **1–4** during voting.

### Scoring and reconnecting

Each round winner earns **one match point**. This includes all tied leaders in Coins, the Pong winner, and every Hot Potato survivor. If the last players in Falling Floor fall on the same simulation tick, they share the win. The [round results](screenshots/match/results.png) show the points gained and the updated standings before the next vote or podium.

Once a match starts, the roster is locked. Reopen or refresh the same browser tab to reclaim a disconnected player's spot. If the host leaves, another connected player takes over. If any participant disconnects, voting, practice and gameplay pause until everyone returns. The server waits up to **30 seconds** for players to return, then ends the match using the results so far.

### Podium and rematches

![Victory ceremony with three astronauts and the final standings](screenshots/match/podium.png)

The podium rises from third place to first. Players with equal scores share a rank, and [every tied champion gets a crown](screenshots/match/podium-tie.png). **Download Session Card** saves the final standings as a PNG.

After **4 seconds**, the host can choose [Play Again](screenshots/controller/rematch.png) if at least two players are connected. This keeps the match length, resets scores, and marks the host ready in the lobby. The next vote starts once everyone else confirms. **Back to Lobby** clears everyone's ready status. The lobby also reopens automatically **15 seconds** after the ceremony starts.

## Architecture

```text
Phone browsers   <── HTTP / WebSocket :8080 ──> bridge.py <── TCP :15001 ──> server.c
                                                   │
                                             TCP :6000
                                                   │
                                     Godot 4 or Pygame display
```

| Component | Responsibility |
| --- | --- |
| [server.c](server.c) | Multithreaded C server. Owns the match state machine, timers, movement, collisions, teams, and scoring. |
| [bridge.py](bridge.py) | Python, Flask, and Flask-Sock. Launches the server, serves the controller, relays WebSocket messages to TCP, and adds `controller_url` to display snapshots. |
| [godot/](godot/) | Godot 4 scenes, procedural models, shaders, match HUD, offline demo, and display client. |
| [game_display.py](game_display.py) and [display/](display/) | Pygame entry point, network client, and 2D renderers. |
| [static/](static/) | [Controller](static/controller.html), [styles](static/controller.css), and [spectator mode](static/activities.js). |
| [Makefile](Makefile), [run_game.py](run_game.py), [requirements.txt](requirements.txt) | Build targets, process management, and Python dependencies. |
| [.gitignore](.gitignore) | Keeps local environments, build artifacts, machine-specific settings, and test captures out of Git. |

### Concurrency and networking

- **Shared state.** The server uses a POSIX mutex to coordinate the simulation loop and client threads when reading or changing shared game data.
- **Input and authority.** Phones send movement commands and paddle targets. The server computes positions and awards points. Clients receive state snapshots that include player and coin coordinates.
- **Rendering.** The server targets 60 simulation ticks per second. The displays render independently. Pygame smooths classic Pong ball and paddle positions between updates. Godot retains the most recent complete frame when several arrive together.
- **Connection loss.** The controller sends a heartbeat every 3 seconds. The server marks a player inactive after more than 8 seconds without a `PING` or `ACTION`. A private token lets the player reclaim their seat during a match.
- **Network scope.** Phones use port 8080. The display relay listens on `127.0.0.1:6000`. The bridge connects to the game server locally on port 15001, but the C server binds to all IPv4 interfaces. Keep that port off public networks. Direct TCP clients can join without a PIN.

## Protocol

TCP messages use UTF-8 text with a trailing newline (`\n`). The browser sends each command as a WebSocket message to `/ws`, and the bridge adds the TCP newline. The port numbers above apply when starting the game through the bridge.

### Client to server

| Message | Meaning |
| --- | --- |
| `JOIN:<pin>:<name>` | Join an open lobby with a unique name. The C server also accepts `JOIN:<name>`. |
| `RESUME:<pin>:<token>` | Recover a player session using its private return token. |
| `QUICK:1`, `QUICK:0` | Skip or restore practice rounds in the lobby. Host only. |
| `ROUNDS:3`, `ROUNDS:5`, `ROUNDS:8` | Set the match length in the lobby. Host only. |
| `READY:1`, `READY:0` | Set or cancel lobby readiness. |
| `PRACTICE:1`, `PRACTICE:0` | Confirm or cancel readiness during the current practice session. |
| `AVATAR:<color>:<face>[:<hat>]` | Save the astronaut in the lobby. Omit the hat to keep it or use `none` to remove it. Individual `COLOR:<color>` and `FACE:<face>` commands are also supported. |
| `VOTE:<letter>` | Cast or change a vote. A–C select the corresponding entries in `choices`. D selects Random. |
| `ACTION:x=0.600,y=-0.800` | Send analog joystick input for Coins, Hot Potato, Falling Floor, Cosmic Sumo, or Color Rush. |
| `ACTION:U`, `ACTION:D`, `ACTION:L`, `ACTION:R`, `ACTION:paint` | Move one cell or toggle it in Pixel Pulse. |
| `ACTION:dash` | Dash in Crown Chase. |
| `ACTION:jet=1`, `ACTION:jet=0` | Refresh thrust while held or release in Rocket Rush and Lunar Rescue. |
| `ACTION:buy`, `ACTION:drop` | Grab the nearest product or drop the carried item. |
| `ACTION:beam=1`, `ACTION:beam=0` | Refresh or release the tractor beam. |
| `ACTION:place` | Drop the current floor in Sky Stack. |
| `ACTION:jump` | Queue a jump in Lava Climb. |
| `ACTION:lock=<turn>,<ticks>` | Lock aim and power at the displayed Frost Drift sample. |
| `ACTION:jump` | Jump in Cosmic Run. The vertical joystick axis controls steering. |
| `ACTION:grab`, `ACTION:fire`, `ACTION:dash` | Grab a block or rocket, steal a block, fire at the indicated tower, or dash in Tower Trouble. |
| `ACTION:left`, `ACTION:right` | Queue a relative turn in Light Trails. |
| `ACTION:fire`, `ACTION:stop`, `ACTION:dodge` | Refresh held fire every 65 ms, release fire, or dodge in Blaster Battle. Movement uses analog joystick input. |
| `ACTION:item` | Use the held race item once. |
| `ACTION:steer=-0.65,drift=1` | Hold left steering and drift. Steering ranges from -1 to 1. Input expires after 12 simulation ticks. |
| `ACTION:x=1,y=0,dash=1` | Dash right in Cosmic Sumo. Use both axes at zero for automatic targeting. |
| `ACTION:<directions>` | Send directional input using L, R, U, or D, for example `ACTION:U` or `ACTION:RD`. |
| `ACTION:pad=300` | Target the center of the Pong paddle. The 44–556 range maps to the full travel along the assigned side. The maximum step is 18 units in duels and 22 on polygons. |
| `REMATCH` | Return to the lobby with the host ready. Requires the host, at least two connected players, and four seconds on the podium. |
| `LOBBY` | Return everyone to the lobby without marking anyone ready. Host only, after the same four-second delay. |
| `PING` | Send a heartbeat. |
| `DISPLAY` | Register a display with the C server. The bridge handles this for connections to port 6000. |

### Server to client

| Message | Meaning |
| --- | --- |
| `TOKEN:<token>` | Private return token sent before the join or reconnect confirmation. |
| `WELCOME:<id>` | Assigned player ID, from 0 to 3. |
| `RECONNECT:<id>` | Confirmation that the player has reclaimed their seat. |
| `AVATAR_SAVED`, `AVATAR_ERROR:<message>` | Result of an avatar update. |
| `DISPLAY_OK` | Display registration confirmed. |
| `PONG` | Heartbeat reply. |
| `ERROR:<message>` | Request failed, for example because the room is full. |
| `STATE:<json>` | Game snapshot broadcast each simulation tick, roughly every 16.7 ms. |

The bridge also sends `ROOM:<pin>` to the phone before forwarding `WELCOME` or `RECONNECT`.

### Reading a state snapshot

`phase` identifies the current screen or game. The vote codes inside `votes` and the game IDs in `last_game` use a separate numbering scheme.

| Phase ID | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 | 12 | 13 | 14 | 15 | 16 | 17 | 18 | 19 | 20 | 21 | 22 | 23 | 24 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Phase | Lobby | Voting | Coins | Pong | Results | Hot Potato | Podium | Waiting for players | Falling Floor | Cosmic Sumo | Color Rush | Cosmic Racers | Blaster Battle | Light Trails | Tower Trouble | Cosmic Run | Pixel Pulse | Frost Drift | Crown Chase | Lava Climb | Sky Stack | Rocket Rush | Shopping Chaos | Lunar Rescue | Alien Abduction |

- `votes` has one entry per player slot. A–D map to 0–3, and `-1` means no vote. `va` through `vd` are vote totals. `choices` maps slots to game IDs (0 Coins, 1 Pong, 2 Hot Potato, 3 Random, 4 Falling Floor, 5 Cosmic Sumo, 6 Color Rush, 7 Cosmic Racers, 8 Blaster Battle, 9 Light Trails, 10 Tower Trouble, 11 Cosmic Run, 12 Pixel Pulse, 13 Frost Drift, 14 Crown Chase, 15 Lava Climb, 16 Sky Stack, 17 Rocket Rush, 18 Shopping Chaos, 19 Lunar Rescue, 20 Alien Abduction). Random resolves to a playable game before `last_game` is set.
- `match` holds the host ID, current round, round limit, completed rounds, and standings. Use `match.standings[].points` for match points and `players[].score` for the individual round score.
- `result.winners` lists the round winners by name. `result.eliminated` names the player holding the bomb when it exploded, or is `null`. `pong.win` identifies the winning side, or `-1` while the outcome is undecided.

Example of a **partial** JSON payload during voting, with the `STATE:` prefix and unrelated fields omitted.

```json
{
  "phase": 1,
  "time_left": 30,
  "vote_left": 8,
  "last_game": 0,
  "match": {"host": 0, "round": 1, "total": 5, "completed": 0},
  "result": {"winners": [], "eliminated": null},
  "va": 1, "vb": 0, "vc": 1, "vd": 0,
  "choices": [5, 0, 4, 3],
  "votes": [0, 2, -1, -1],
  "players": [
    {"id": 0, "name": "Pawel", "x": 80, "y": 100, "score": 0, "color": "red", "face": "smile"},
    {"id": 1, "name": "Nova", "x": 720, "y": 100, "score": 0, "color": "blue", "face": "wink"}
  ],
  "coins": []
}
```

During Sky Stack, `stack` holds the height, side, offset, cooldown, hit feedback and up to twelve visible floors per player. Each floor contains `[x, z, width, depth]`.

During Crown Chase, `crown.owner` is the holder ID or -1. Shield, cooldown and possession scores use 60 ticks per second. During Lava Climb, `lava.height` tracks the lava surface, `ledges` holds platform centers and `climbers` tracks height, bonuses and elimination per slot.

During Frost Drift, `ice.mode` is 0 for aiming, 1 for sliding and 2 for landing. `ice.zones` lists the centers and values of the scoring zones. `ice.skaters` stores direction, power, lock state and landing points.

During Pixel Pulse, `pixel` is indexed by player ID. `target` and `board` are 25-bit masks ordered left to right from the top row. `cursor` is the cell index and `stage` counts completed patterns.

During Cosmic Run, `run.ticks` drives obstacle motion. `run.runners` contains jump, stun, protection and boost timers. Scores track distance from 0 to 2300.

During Tower Trouble, `tower.bricks` lists block positions and kinds. `tower.builders` stores each base, stack, carried block and action timers. Kind 0 means empty and 5 means gold.

During Light Trails, `trails.period` counts simulation ticks per cell. Each entry of `trails.riders` gives the start cell, heading, survival state, crash tick and path. Each path digit encodes a completed step (0 right, 1 down, 2 left, 3 up).

During Cosmic Racers, `race.track` contains the closed Catmull-Rom control polygon. `race.cars` is indexed by player ID and carries heading in radians, speed, rank, lap, drift, charge, boost, item ID (0 empty, 1 rocket, 2 mine, 3 oil, 4 shield, 5 nitro), shield ticks and collision feedback. `race.objects` contains active projectiles and traps. The server simulates motion at 60 Hz.

During Color Rush, `rush.cells` is a row-major string of 192 player IDs or dots for neutral tiles. `pickup` is a tile index or -1. `kind` is 1 for speed or -1 for a wide brush. The absolute value of each player's `boost` gives the remaining ticks, with the same sign convention.

During Cosmic Sumo, `sumo.radius` gives the ring radius and `sumo.fighters` contains lives, cooldown, dash, shield and respawn ticks indexed by player ID.

During Coins, each active coin has an `x` and `y` position. During Pong, the `pong` object contains ball coordinates (`bx`, `by`), speed (`spd`), and the winner (`win`). Duels use `py0`, `py1`, `s0`, and `s1`. For polygons, `players[].team` indexes `pong.sides`, which contains the player ID, remaining lives, edge endpoints, paddle control position (`pad`), and paddle center (`px`, `py`). The order is left, right, bottom, then top if present.

## Testing and performance

| Command | Purpose |
| --- | --- |
| `make check-practice` | Exercise practice resets and readiness for all games with two to four players. |
| `make check-rocket` | Fly three lanes across 500 seeded courses through the server simulation. |
| `make check-shop` | Check order changes, contested purchases and negative scores. |
| `make check-alien` | Check interrupted lifts, collisions and golden cow scoring. |
| `make check-rescue` | Check upright landing, interrupted holds, scoring and target rotation. |
| `make check-stack` | Check floor placement, direction changes, scoring and the timer. |
| `make check-climb` | Check crown transfers, movement mechanics, climbing and scoring. |
| `make check-ice` | Check aim locking, collisions, three slides and scoring. |
| `make check-pixel` | Check movement, painting, erasing, independent progression and victory. |
| `make check-run` | Check steering, jumps, collisions, boosts and race completion. |
| `make check-tower` | Check pickup, scoring, theft and dash interactions. |
| `make check-trails` | Check relative turns, self-collisions, opposing trails, ties and speed changes. |
| `make check-blaster` | Check cover, dodge, simultaneous KOs, respawn protection and ties. |
| `make check-race` | Simulate three laps with two to four drivers, test input expiry, track limits, items, turbo, rank and match scoring. |
| `make check-rush` | Test captures, contested tiles, bonus duration, bounds, timing and tied winners. |
| `make check-sumo` | Test random ballots, the full random pool, dash collisions, respawns, ties and the round limit. |
| `make check-pong` | Test paddle collisions, eliminations, reflecting walls, and 400 simulated polygon rounds on the C server. |
| `make check-match` | Check language switching, audio cues, voting, all twenty minigames, results, shared podiums, rematches, and the return to the lobby. |
| `make benchmark-3d` | Run the lobby demo without the normal 60 FPS cap and print frame rate samples to the terminal. |

Both commands write screenshots to `captures/` and overwrite earlier files with the same names. The first benchmark sample includes startup. Later samples include the time taken to save the preceding screenshot.

## Assets

Godot builds the 3D models procedurally. The Exo 2 typeface is distributed under the [SIL Open Font License](godot/OFL.txt). The nebula texture was generated with ImageGen.

The original [music and sound effects](godot/audio/) were generated with Sound, edited for timing and looping, and mixed in Godot. Playback uses local WAV files and works offline.
