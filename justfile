# Project commands for the gwifo Factorio mod. Run `just` to list them.

set shell := ["bash", "-euo", "pipefail", "-c"]
# On Windows, recipes run in Git Bash. Install Git for Windows if it is missing.
set windows-shell := ["C:/Program Files/Git/bin/bash.exe", "-euo", "pipefail", "-c"]

windows := if os() == "windows" { "1" } else { "" }
# Factorio is found in the Steam library, then where the download from factorio.com goes:
# /Applications and ~/Applications on a Mac, Program Files on Windows. Set FACTORIO_BIN to the
# game's executable to use another copy.
factorio_bin := env("FACTORIO_BIN", if os() == "windows" { `for exe in "C:/Program Files (x86)/Steam/steamapps/common/Factorio/bin/x64/factorio.exe" "C:/Program Files/Factorio/bin/x64/factorio.exe"; do if [ -x "$exe" ]; then echo "$exe"; exit 0; fi; done` } else { `for app in "$HOME/Library/Application Support/Steam/steamapps/common/Factorio/factorio.app" /Applications/factorio.app "$HOME/Applications/factorio.app"; do if [ -x "$app/Contents/MacOS/factorio" ]; then echo "$app/Contents/MacOS/factorio"; exit 0; fi; done` })
factorio_data := env("FACTORIO_USER_DATA", if os() == "windows" { replace(env("APPDATA", ""), "\\", "/") / "Factorio" } else { home_directory() / "Library/Application Support/factorio" })
# Relative to the executable: Contents/MacOS/factorio on a Mac, bin/x64/factorio.exe on Windows.
read_data := if os() == "windows" { "__PATH__executable__/../../data" } else { "__PATH__executable__/../data" }
mods_dir := factorio_data / "mods"
root := justfile_directory()
build := root / ".build"
version := `sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' info.json`
mod_name := `sed -n 's/.*"name": *"\([^"]*\)".*/\1/p' info.json`
# Blender, for just render-art. Set BLENDER to its executable to use another copy.
blender := env("BLENDER", `for b in /Applications/Blender.app/Contents/MacOS/Blender "$HOME/Applications/Blender.app/Contents/MacOS/Blender" "/c/Program Files/Blender Foundation"/Blender*/blender.exe; do if [ -x "$b" ]; then echo "$b"; exit 0; fi; done; command -v blender || true`)
# The Lua interpreter winget installs on Windows, if lua is not on the PATH.
lua := if os() == "windows" { `command -v lua || echo "$LOCALAPPDATA/Programs/Lua/bin/lua.exe"` } else { "lua" }

# List the commands
default:
    @just --list

# Check that Factorio and the optional tools are installed, and say how to get what is missing
doctor:
    #!/usr/bin/env bash
    set -uo pipefail
    status=0
    if [ -n "{{factorio_bin}}" ] && [ -x "{{factorio_bin}}" ]; then
        echo "ok      Factorio: $("{{factorio_bin}}" --version | head -1) at {{factorio_bin}}"
        if ! "{{factorio_bin}}" --version | head -1 | grep -qE 'Version: (2\.[1-9]|[3-9]\.)'; then
            echo "error   gwifo needs Factorio 2.1 or later"; status=1
        fi
    else
        echo "error   Factorio not found. Install it through Steam or from factorio.com, or set FACTORIO_BIN to its executable."; status=1
    fi
    if [ -d "{{mods_dir}}" ]; then echo "ok      mods folder: {{mods_dir}}"; else echo "note    no mods folder yet; start the game once, or run just link to create it"; fi
    if [ -x "{{lua}}" ] || command -v "{{lua}}" > /dev/null; then echo "ok      lua, for just calibrate"; else echo "note    lua missing, needed only for just calibrate: brew install lua, or winget install DEVCOM.Lua"; fi
    if [ -n "{{blender}}" ]; then echo "ok      Blender, for just render-art"; else echo "note    Blender missing, needed only for just render-art: brew install --cask blender"; fi
    if command -v harper-cli > /dev/null; then echo "ok      harper-cli, for just lint-docs"; else echo "note    harper-cli missing, needed only for just lint-docs: cargo install harper-cli"; fi
    exit $status

# Start the prologue scenario in the game, with this folder linked as the mod
play-prologue: link
    "{{factorio_bin}}" --load-scenario "{{mod_name}}/prologue"

# Symlink this folder into Factorio's mods folder, so the game loads the working copy
link:
    #!/usr/bin/env bash
    set -euo pipefail
    target="{{mods_dir}}/{{mod_name}}"
    if [ -L "$target" ] || { [ -n "{{windows}}" ] && [ -d "$target" ] && cmd //c "fsutil reparsepoint query \"$(cygpath -w "$target")\"" > /dev/null 2>&1; }; then echo "Already linked: $target"; exit 0; fi
    if [ -e "$target" ]; then echo "Refusing: $target exists and is not a symlink"; exit 1; fi
    mkdir -p "{{mods_dir}}"
    "{{just_executable()}}" _symlink "{{root}}" "$target"
    echo "Linked $target -> {{root}}"

# Remove the symlink from Factorio's mods folder
unlink:
    #!/usr/bin/env bash
    set -euo pipefail
    target="{{mods_dir}}/{{mod_name}}"
    if [ -L "$target" ]; then rm "$target"; echo "Removed $target"
    elif [ -n "{{windows}}" ] && [ -d "$target" ]; then cmd //c rmdir "$(cygpath -w "$target")"; echo "Removed $target"
    else echo "No symlink at $target"; fi

# Start Factorio, through Steam if that is where it is installed
play: _factorio
    #!/usr/bin/env bash
    set -euo pipefail
    if [ -n "{{windows}}" ]; then
        case "{{factorio_bin}}" in
            */steamapps/*) cmd //c start "" "steam://rungameid/427520" ;;
            *) "{{factorio_bin}}" & ;;
        esac
    else
        case "{{factorio_bin}}" in
            */steamapps/*) open "steam://rungameid/427520" ;;
            *) open "{{factorio_bin}}/../../.." ;;
        esac
    fi

# Load the mod headless in an isolated profile: checks every prototype and on_init
check: _factorio _sandbox
    @rm -f "{{build}}/test.zip"
    @"{{factorio_bin}}" -c "{{build}}/config.ini" --mod-directory "{{build}}/mods" --create "{{build}}/test.zip" > "{{build}}/create.log" 2>&1 \
        || { grep -A4 -i "error" "{{build}}/create.log" "{{build}}/write/factorio-current.log"; exit 1; }
    @echo "Data stage and on_init OK"

# Run the headless game test: build the demo, lock, detect, research upgrades
test: check
    @"{{factorio_bin}}" -c "{{build}}/config.ini" --mod-directory "{{build}}/mods" --benchmark "{{build}}/test.zip" --benchmark-ticks 15000 > "{{build}}/bench.log" 2>&1 \
        || { grep -A4 -i "error" "{{build}}/bench.log" "{{build}}/write/factorio-current.log"; exit 1; }
    @grep -oh "GWTEST.*" "{{build}}/bench.log" "{{build}}/write/factorio-current.log" | awk '!seen[$0]++'
    @grep -q "GWTEST PASS" "{{build}}/bench.log" "{{build}}/write/factorio-current.log"

# Run the headless test with 2000-tube (40 km) arms, expecting every milestone including Cosmic Explorer
test-max: _factorio (_sandbox "max")
    @rm -f "{{build}}/max/test.zip"
    @"{{factorio_bin}}" -c "{{build}}/max/config.ini" --mod-directory "{{build}}/max/mods" --create "{{build}}/max/test.zip" > "{{build}}/max/create.log" 2>&1 \
        || { grep -A4 -i "error" "{{build}}/max/create.log"; exit 1; }
    @"{{factorio_bin}}" -c "{{build}}/max/config.ini" --mod-directory "{{build}}/max/mods" --benchmark "{{build}}/max/test.zip" --benchmark-ticks 15000 > "{{build}}/max/bench.log" 2>&1 \
        || { grep -A4 -i "error" "{{build}}/max/bench.log" "{{build}}/max/write/factorio-current.log"; exit 1; }
    @grep -oh "GWTEST.*" "{{build}}/max/bench.log" "{{build}}/max/write/factorio-current.log" | awk '!seen[$0]++'
    @grep -q "GWTEST PASS" "{{build}}/max/bench.log" "{{build}}/max/write/factorio-current.log"

# Run the headless demo-factory test: every machine runs, and its noise reaches the curve and leaves when stopped
test-factory: _factorio (_sandbox "factory")
    @rm -f "{{build}}/factory/test.zip"
    @"{{factorio_bin}}" -c "{{build}}/factory/config.ini" --mod-directory "{{build}}/factory/mods" --create "{{build}}/factory/test.zip" > "{{build}}/factory/create.log" 2>&1 \
        || { grep -A4 -i "error" "{{build}}/factory/create.log"; exit 1; }
    @"{{factorio_bin}}" -c "{{build}}/factory/config.ini" --mod-directory "{{build}}/factory/mods" --benchmark "{{build}}/factory/test.zip" --benchmark-ticks 22000 > "{{build}}/factory/bench.log" 2>&1 \
        || { grep -A4 -i "error" "{{build}}/factory/bench.log" "{{build}}/factory/write/factorio-current.log"; exit 1; }
    @grep -oh "GWTEST.*" "{{build}}/factory/bench.log" "{{build}}/factory/write/factorio-current.log" | awk '!seen[$0]++'
    @grep -q "GWTEST PASS" "{{build}}/factory/bench.log" "{{build}}/factory/write/factorio-current.log"

# Run the headless Weber bar test: noise stops a bar, a distant partner doubles it, and 0.8 slows it
test-bars: _factorio (_sandbox "bars")
    @rm -f "{{build}}/bars/test.zip"
    @"{{factorio_bin}}" -c "{{build}}/bars/config.ini" --mod-directory "{{build}}/bars/mods" --create "{{build}}/bars/test.zip" > "{{build}}/bars/create.log" 2>&1 \
        || { grep -A4 -i "error" "{{build}}/bars/create.log"; exit 1; }
    @"{{factorio_bin}}" -c "{{build}}/bars/config.ini" --mod-directory "{{build}}/bars/mods" --benchmark "{{build}}/bars/test.zip" --benchmark-ticks 10200 > "{{build}}/bars/bench.log" 2>&1 \
        || { grep -A4 -i "error" "{{build}}/bars/bench.log" "{{build}}/bars/write/factorio-current.log"; exit 1; }
    @grep -oh "GWTEST.*" "{{build}}/bars/bench.log" "{{build}}/bars/write/factorio-current.log" | awk '!seen[$0]++'
    @grep -q "GWTEST PASS" "{{build}}/bars/bench.log" "{{build}}/bars/write/factorio-current.log"

# Load the prologue scenario headless and check that its starter factory runs and researches
test-scenario: _factorio (_sandbox "scenario")
    @"{{factorio_bin}}" -c "{{build}}/scenario/config.ini" --mod-directory "{{build}}/scenario/mods" --test-scenario "{{mod_name}}/prologue" --test-arg check --test-ticks 6000 > "{{build}}/scenario/test.log" 2>&1 \
        || { grep -h -E "PROLOGUE|Error|error" "{{build}}/scenario/test.log" "{{build}}/scenario/write/factorio-current.log" | awk '!seen[$0]++'; exit 1; }
    @grep -oh "PROLOGUE.*" "{{build}}/scenario/test.log" "{{build}}/scenario/write/factorio-current.log" | awk '!seen[$0]++'
    @grep -q "PROLOGUE PASS" "{{build}}/scenario/test.log" "{{build}}/scenario/write/factorio-current.log"

# Run the headless prototype test: L-shape rules, pumping down from air, lock, and no detections
test-prototype: _factorio (_sandbox "prototype")
    @rm -f "{{build}}/prototype/test.zip"
    @"{{factorio_bin}}" -c "{{build}}/prototype/config.ini" --mod-directory "{{build}}/prototype/mods" --create "{{build}}/prototype/test.zip" > "{{build}}/prototype/create.log" 2>&1 \
        || { grep -A4 -i "error" "{{build}}/prototype/create.log"; exit 1; }
    @"{{factorio_bin}}" -c "{{build}}/prototype/config.ini" --mod-directory "{{build}}/prototype/mods" --benchmark "{{build}}/prototype/test.zip" --benchmark-ticks 45000 > "{{build}}/prototype/bench.log" 2>&1 \
        || { grep -A4 -i "error" "{{build}}/prototype/bench.log" "{{build}}/prototype/write/factorio-current.log"; exit 1; }
    @grep -oh "GWTEST.*" "{{build}}/prototype/bench.log" "{{build}}/prototype/write/factorio-current.log" | awk '!seen[$0]++'
    @grep -q "GWTEST PASS" "{{build}}/prototype/bench.log" "{{build}}/prototype/write/factorio-current.log"

# Run the headless tech-tree test: /gw-next through every technology, reveals, completions, /gw-event milestones, the parts gallery
test-sequence: _factorio (_sandbox "sequence")
    @rm -f "{{build}}/sequence/test.zip"
    @"{{factorio_bin}}" -c "{{build}}/sequence/config.ini" --mod-directory "{{build}}/sequence/mods" --create "{{build}}/sequence/test.zip" > "{{build}}/sequence/create.log" 2>&1 \
        || { grep -A4 -i "error" "{{build}}/sequence/create.log"; exit 1; }
    @"{{factorio_bin}}" -c "{{build}}/sequence/config.ini" --mod-directory "{{build}}/sequence/mods" --benchmark "{{build}}/sequence/test.zip" --benchmark-ticks 3000 > "{{build}}/sequence/bench.log" 2>&1 \
        || { grep -A4 -i "error" "{{build}}/sequence/bench.log" "{{build}}/sequence/write/factorio-current.log"; exit 1; }
    @grep -oh "GWTEST.*" "{{build}}/sequence/bench.log" "{{build}}/sequence/write/factorio-current.log" | awk '!seen[$0]++'
    @grep -q "GWTEST PASS" "{{build}}/sequence/bench.log" "{{build}}/sequence/write/factorio-current.log"

# Run the headless KAGRA test: an underground cryogenic detector, its drainage, cooling, heat budget and earthquakes
test-kagra: _factorio (_sandbox "kagra")
    @rm -f "{{build}}/kagra/test.zip"
    @"{{factorio_bin}}" -c "{{build}}/kagra/config.ini" --mod-directory "{{build}}/kagra/mods" --create "{{build}}/kagra/test.zip" > "{{build}}/kagra/create.log" 2>&1 \
        || { grep -A4 -i "error" "{{build}}/kagra/create.log"; exit 1; }
    @"{{factorio_bin}}" -c "{{build}}/kagra/config.ini" --mod-directory "{{build}}/kagra/mods" --benchmark "{{build}}/kagra/test.zip" --benchmark-ticks 6000 > "{{build}}/kagra/bench.log" 2>&1 \
        || { grep -A4 -i "error" "{{build}}/kagra/bench.log" "{{build}}/kagra/write/factorio-current.log"; exit 1; }
    @grep -oh "GWTEST.*" "{{build}}/kagra/bench.log" "{{build}}/kagra/write/factorio-current.log" | awk '!seen[$0]++'
    @grep -q "GWTEST PASS" "{{build}}/kagra/bench.log" "{{build}}/kagra/write/factorio-current.log"

# Run the headless detector-array test: shared detections, and the network bonus
test-network: _factorio (_sandbox "network")
    @rm -f "{{build}}/network/test.zip"
    @"{{factorio_bin}}" -c "{{build}}/network/config.ini" --mod-directory "{{build}}/network/mods" --create "{{build}}/network/test.zip" > "{{build}}/network/create.log" 2>&1 \
        || { grep -A4 -i "error" "{{build}}/network/create.log"; exit 1; }
    @"{{factorio_bin}}" -c "{{build}}/network/config.ini" --mod-directory "{{build}}/network/mods" --benchmark "{{build}}/network/test.zip" --benchmark-ticks 6000 > "{{build}}/network/bench.log" 2>&1 \
        || { grep -A4 -i "error" "{{build}}/network/bench.log" "{{build}}/network/write/factorio-current.log"; exit 1; }
    @grep -oh "GWTEST.*" "{{build}}/network/bench.log" "{{build}}/network/write/factorio-current.log" | awk '!seen[$0]++'
    @grep -q "GWTEST PASS" "{{build}}/network/bench.log" "{{build}}/network/write/factorio-current.log"

# Open every window for a player, headless, and use it: slots, tabs, buttons and names
test-gui: _factorio (_sandbox "gui")
    @rm -f "{{build}}/gui/test.zip"
    @"{{factorio_bin}}" -c "{{build}}/gui/config.ini" --mod-directory "{{build}}/gui/mods" --create "{{build}}/gui/test.zip" > "{{build}}/gui/create.log" 2>&1 \
        || { grep -A4 -i "error" "{{build}}/gui/create.log" "{{build}}/gui/write/factorio-current.log"; exit 1; }
    @"{{factorio_bin}}" -c "{{build}}/gui/config.ini" --mod-directory "{{build}}/gui/mods" --test-save "{{build}}/gui/test.zip" --test-ticks 6000 > "{{build}}/gui/test.log" 2>&1 \
        || { grep -h -A8 -E "GWTEST|[Ee]rror" "{{build}}/gui/test.log" "{{build}}/gui/write/factorio-current.log" | awk '!seen[$0]++'; exit 1; }
    @grep -oh "GWTEST.*" "{{build}}/gui/test.log" "{{build}}/gui/write/factorio-current.log" | awk '!seen[$0]++'
    @grep -q "GWTEST PASS" "{{build}}/gui/test.log" "{{build}}/gui/write/factorio-current.log"

# Run the demo-factory test with graphics and save screenshots to .build/factory/write/script-output/gwifo-factory
screenshots-factory: test-factory
    @"{{just_executable()}}" _graphics "{{build}}/factory" 7500 gwifo-factory "GWTEST factory back on"

# The ticks cover the test: its FIRST, its EVERY for each step, and some over.
# Open every window with graphics and save a screenshot of each to .build/gui/write/script-output/gwifo-gui
screenshots-gui: test-gui
    @SteamAppId=427520 "{{just_executable()}}" _graphics "{{build}}/gui" 3800 gwifo-gui

# Run the Weber bar test with graphics and save screenshots to .build/bars/write/script-output/gwifo-bars
screenshots-bars: test-bars
    @"{{just_executable()}}" _graphics "{{build}}/bars" 10200 gwifo-bars

# Run the prototype test with graphics and save screenshots to .build/prototype/write/script-output/gwifo-prototype
screenshots-prototype: test-prototype
    @"{{just_executable()}}" _graphics "{{build}}/prototype" 3000 gwifo-prototype "GWTEST ready"

# Run the test with graphics and save screenshots of the noise plot and demo to .build/write/script-output/gwifo
screenshots: check
    #!/usr/bin/env bash
    set -euo pipefail
    out="{{build}}/write/script-output/gwifo"
    rm -rf "$out"
    "{{factorio_bin}}" -c "{{build}}/config.ini" --mod-directory "{{build}}/mods" --benchmark-graphics "{{build}}/test.zip" --benchmark-ticks 19000 > "{{build}}/graphics.log" 2>&1 \
        || { grep -A4 -i "error" "{{build}}/graphics.log"; exit 1; }
    # Steam quits the first copy and relaunches the game with the same arguments, so wait for it.
    # Stop once no copy has run for 15 seconds, or after 5 minutes.
    idle=0
    for _ in $(seq 1 100); do
        command -v pgrep > /dev/null || break
        if pgrep -f -- "--benchmark-graphics {{build}}/test.zip" > /dev/null; then idle=0; else idle=$((idle + 1)); fi
        if [ "$idle" -ge 5 ]; then break; fi
        sleep 3
    done
    grep -o "GWTEST PASS.*" "{{build}}/write/factorio-current.log" || {
        echo "The graphics run did not pass; see {{build}}/write/factorio-current.log"
        echo "If the log stops early, keep the Factorio window in view while it runs: macOS stops drawing hidden windows."
        exit 1; }
    ls "$out"

# Print the inspiral range and limiting noise of each step's reference detector (needs lua)
calibrate: _lua
    @"{{lua}}" "{{root}}/tests/noise_calibration.lua" "{{root}}"

# Print the prototype's pump-down and range against arm length, and check it stays below 10 Mpc (needs lua)
calibrate-prototype: _lua
    @"{{lua}}" "{{root}}/tests/prototype_calibration.lua" "{{root}}"

# Check the technology tree: structure, packs, strain data tiers, locale, pacing, and what each era costs (needs lua)
check-tree: _lua
    @"{{lua}}" "{{root}}/tests/techtree_check.lua" "{{root}}"

# Check the detector array's model: the bonus by number and distance, and the shared signals (needs lua)
check-network: _lua
    @"{{lua}}" "{{root}}/tests/network_check.lua" "{{root}}"

# Print the beam-tube vacuum model's pump-down and pressures against the LIGO proposal (needs lua)
calibrate-vacuum: _lua
    @"{{lua}}" "{{root}}/tests/vacuum_calibration.lua" "{{root}}"

# Print how far from the detector each noise source in the factory must be, and blast lock-loss radii (needs lua)
calibrate-env: _lua
    @"{{lua}}" "{{root}}/tests/environment_calibration.lua" "{{root}}"

# List the sprite cycle frequency measured for each noisy machine at the data stage
sprites: check
    @grep -oh "gw-sprite.*" "{{build}}/create.log" "{{build}}/write/factorio-current.log" | sort -u

# Render the beam tube, chamber and icon art in Blender, and rebuild graphics/ and prototypes/sprite_data.lua (several minutes)
render-art samples="48":
    #!/usr/bin/env bash
    set -euo pipefail
    [ -n "{{blender}}" ] || { echo "Blender not found: brew install --cask blender, or set BLENDER to its executable"; exit 1; }
    out="{{build}}/sprites"
    mkdir -p "$out"
    model="{{root}}/art/ham-chamber/ham_chamber.py"
    render() { echo "rendering $1"; "{{blender}}" -b -P "$model" -- --view "$2" --out "$out/$1" --samples {{samples}} "${@:3}" > "$out/$1.log" 2>&1 \
        || { tail -20 "$out/$1.log"; exit 1; }; }
    render chamber-blue sprite-chamber --paint blue
    render chamber-yellow sprite-chamber --paint yellow
    render tubes sprite-tubes
    render lamps sprite-lamps
    render icon-chamber-blue icon-chamber --paint blue
    render icon-chamber-yellow icon-chamber --paint yellow
    render icon-tube icon-tube
    render pumps sprite-pumps
    for p in turbo ion cryo tsp neg; do render "icon-pump-$p" icon-pump --pump "$p"; done
    render bench sprite-bench
    render bench-tubes sprite-bench-tubes
    for p in vertex-chamber end-chamber data-box laser turbo-pump ion-pump beam-tube; do render "icon-bench-$p" icon-bench --part "$p"; done
    python3 -I "{{root}}/art/ham-chamber/make_sprites.py" "$out" "{{root}}"

# Render only the cryogenic vertex chamber and end station, sprites and icons (see render-art)
render-cryo samples="48":
    #!/usr/bin/env bash
    set -euo pipefail
    [ -n "{{blender}}" ] || { echo "Blender not found: set BLENDER to its executable"; exit 1; }
    out="{{build}}/sprites-cryo"
    rm -rf "$out" && mkdir -p "$out"
    model="{{root}}/art/ham-chamber/ham_chamber.py"
    render() { echo "rendering $1"; "{{blender}}" -b -P "$model" -- --view "$2" --out "$out/$1" --samples {{samples}} "${@:3}" > "$out/$1.log" 2>&1 \
        || { tail -20 "$out/$1.log"; exit 1; }; }
    render chamber-blue-cryo sprite-chamber --paint blue --cryo 1
    render chamber-yellow-cryo sprite-chamber --paint yellow --cryo 1
    render icon-chamber-blue-cryo icon-chamber --paint blue --cryo 1
    render icon-chamber-yellow-cryo icon-chamber --paint yellow --cryo 1
    python3 -I "{{root}}/art/ham-chamber/make_sprites.py" "$out" "{{root}}"

# Render only the pump chambers' sprites and icons (see render-art)
render-pumps samples="48":
    #!/usr/bin/env bash
    set -euo pipefail
    [ -n "{{blender}}" ] || { echo "Blender not found: set BLENDER to its executable"; exit 1; }
    out="{{build}}/sprites-pumps"
    mkdir -p "$out"
    model="{{root}}/art/ham-chamber/ham_chamber.py"
    render() { echo "rendering $1"; "{{blender}}" -b -P "$model" -- --view "$2" --out "$out/$1" --samples {{samples}} "${@:3}" > "$out/$1.log" 2>&1 \
        || { tail -20 "$out/$1.log"; exit 1; }; }
    render pumps sprite-pumps
    for p in turbo ion cryo tsp neg; do render "icon-pump-$p" icon-pump --pump "$p"; done
    python3 -I "{{root}}/art/ham-chamber/make_sprites.py" "$out" "{{root}}"

# Render only the prototype's sprites and icons (see render-art)
render-bench samples="48":
    #!/usr/bin/env bash
    set -euo pipefail
    [ -n "{{blender}}" ] || { echo "Blender not found: set BLENDER to its executable"; exit 1; }
    out="{{build}}/sprites-bench"
    mkdir -p "$out"
    model="{{root}}/art/ham-chamber/ham_chamber.py"
    render() { echo "rendering $1"; "{{blender}}" -b -P "$model" -- --view "$2" --out "$out/$1" --samples {{samples}} "${@:3}" > "$out/$1.log" 2>&1 \
        || { tail -20 "$out/$1.log"; exit 1; }; }
    # Three at a time: the renders are independent, and Blender's start-up is most of the time.
    pids=()
    start() { render "$@" & pids+=($!); if [ ${#pids[@]} -ge 3 ]; then wait "${pids[0]}"; pids=("${pids[@]:1}"); fi; }
    start bench sprite-bench
    start bench-tubes sprite-bench-tubes
    for p in vertex-chamber end-chamber data-box laser turbo-pump ion-pump beam-tube; do start "icon-bench-$p" icon-bench --part "$p"; done
    for pid in "${pids[@]}"; do wait "$pid"; done
    python3 -I "{{root}}/art/ham-chamber/make_sprites.py" "$out" "{{root}}"

# Render the kilometre detector's laser and the era 3 laser, with their icons (see art/laser/laser.py)
render-lasers samples="48":
    #!/usr/bin/env bash
    set -euo pipefail
    [ -n "{{blender}}" ] || { echo "Blender not found: set BLENDER to its executable"; exit 1; }
    out="{{build}}/sprites-lasers"
    mkdir -p "$out"
    model="{{root}}/art/laser/laser.py"
    render() { echo "rendering $1"; "{{blender}}" -b -P "$model" -- --view "$2" --out "$out/$1" --samples {{samples}} "${@:3}" > "$out/$1.log" 2>&1 \
        || { tail -20 "$out/$1.log"; exit 1; }; }
    for l in mephisto amplified; do
        render "laser-$l" sprite-laser --laser "$l"
        render "icon-laser-$l" icon-laser --laser "$l"
    done
    python3 -I "{{root}}/art/ham-chamber/make_sprites.py" "$out" "{{root}}"

# Render the technology and strain data icons that art/icons/icons.py models, or only those named: just render-icons gw-weber-bar
render-icons *names:
    #!/usr/bin/env bash
    set -euo pipefail
    [ -n "{{blender}}" ] || { echo "Blender not found: set BLENDER to its executable"; exit 1; }
    out="{{build}}/icons"
    rm -rf "$out" && mkdir -p "$out"
    model="{{root}}/art/icons/icons.py"
    list=$("{{blender}}" -b -P "$model" -- --icon list 2>/dev/null | grep '^ICON ' | cut -d' ' -f2-)
    if [ -n "{{names}}" ]; then
        list=$(for n in {{names}}; do echo "$list" | grep " $n\$" || { echo "no icon $n" >&2; exit 1; }; done)
    fi
    # A render that runs out of GPU memory is tried once more.
    once() { "{{blender}}" -b -P "$model" -- --icon "$2" --out "$out/$1--$2" --samples 48 > "$out/$1--$2.log" 2>&1; }
    render() { echo "rendering $2"; once "$@" || once "$@" || { echo "failed: $2"; tail -20 "$out/$1--$2.log"; exit 1; }; }
    # Two at a time: Blender's start-up is most of the time, and more at once can run an
    # 8 GB GPU out of memory.
    pids=()
    while read -r kind name; do
        render "$kind" "$name" & pids+=($!)
        if [ ${#pids[@]} -ge 2 ]; then wait "${pids[0]}"; pids=("${pids[@]:1}"); fi
    done <<< "$list"
    for pid in "${pids[@]}"; do wait "$pid"; done
    python3 -I "{{root}}/art/icons/finish_icons.py" "$out" "{{root}}"
    python3 -I "{{root}}/art/icons/shortcut_icon.py" "{{root}}"
    "{{just_executable()}}" check-icons

# Check every icon against the tech tree's red, yellow, tan and green slots, and draw them all on each in .build/icon-check.png
check-icons:
    @mkdir -p "{{build}}"
    @python3 -I "{{root}}/art/icons/check_icons.py" "{{root}}" "{{build}}/icon-check.png"

# Render the parts that art/parts/ models, such as the Weber bar, or only those named: just render-parts weber_bar
# (art/parts/_kit.py describes how a model is written)
render-parts *names:
    #!/usr/bin/env bash
    set -euo pipefail
    [ -n "{{blender}}" ] || { echo "Blender not found: set BLENDER to its executable"; exit 1; }
    out="{{build}}/sprites-parts"
    rm -rf "$out" && mkdir -p "$out"
    names="{{names}}"
    # A file whose name starts with _ holds shared code, not a part.
    [ -n "$names" ] || names=$(cd "{{root}}/art/parts" && ls *.py | grep -v '^_' | sed 's/\.py$//')
    for n in $names; do
        model="{{root}}/art/parts/$n.py"
        [ -f "$model" ] || { echo "no model art/parts/$n.py"; exit 1; }
        # A texture, such as the tunnel's floor, is drawn in plain Python, not Blender.
        if grep -q '^TEXTURE = True' "$model"; then python3 -I "$model" "{{root}}"; continue; fi
        # A part that is never placed in the world has only an icon; a beam tube has its tubes.
        views="sprite icon"; grep -q '^ICON_ONLY = True' "$model" && views="icon"
        grep -q '^TUBE_SPRITES = True' "$model" && views="tubes icon"
        for view in $views; do
            stem="part-$n"; [ "$view" = icon ] && stem="icon-part-$n"; [ "$view" = tubes ] && stem="tubes-part-$n"
            echo "rendering $stem"
            "{{blender}}" -b -P "$model" -- --view "$view" --out "$out/$stem" --samples 48 > "$out/$stem.log" 2>&1 \
                || { tail -20 "$out/$stem.log"; exit 1; }
        done
    done
    python3 -I "{{root}}/art/ham-chamber/make_sprites.py" "$out" "{{root}}"

_lua:
    @[ -x "{{lua}}" ] || command -v "{{lua}}" > /dev/null || { echo "This needs Lua: brew install lua, or winget install DEVCOM.Lua"; exit 1; }

# Build dist/<name>_<version>.zip, ready for the mod portal or the mods folder
package:
    #!/usr/bin/env bash
    set -euo pipefail
    stage="{{build}}/package/{{mod_name}}_{{version}}"
    rm -rf "{{build}}/package" && mkdir -p "$stage" "{{root}}/dist"
    rsync -a --exclude .build --exclude dist --exclude tests --exclude docs --exclude art --exclude justfile \
        --exclude plan2.md --exclude harper-dictionary.txt --exclude '.*' "{{root}}/" "$stage/"
    rm -f "{{root}}/dist/{{mod_name}}_{{version}}.zip"
    (cd "{{build}}/package" && zip -qr "{{root}}/dist/{{mod_name}}_{{version}}.zip" "{{mod_name}}_{{version}}")
    echo "Built dist/{{mod_name}}_{{version}}.zip"
    unzip -Z1 "{{root}}/dist/{{mod_name}}_{{version}}.zip" | sed 's/^/  /'

# Show gwifo lines and errors from the game's last log
log:
    @grep -n -i -E "gwifo|gw-|error" "{{factorio_data}}/factorio-current.log" || echo "Nothing about gwifo in the log"

# Lint the Markdown docs with harper-cli
lint-docs:
    @command -v harper-cli > /dev/null || { echo "lint-docs needs harper-cli: cargo install harper-cli"; exit 1; }
    harper-cli lint README.md --dialect uk -u harper-dictionary.txt --ignore UseTitleCase
    harper-cli lint AGENTS.md --dialect uk -u harper-dictionary.txt --ignore UseTitleCase
    harper-cli lint docs/guide.md --dialect uk -u harper-dictionary.txt --ignore UseTitleCase
    harper-cli lint docs/development.md --dialect uk -u harper-dictionary.txt --ignore UseTitleCase

# Delete build output
clean:
    rm -rf "{{build}}" "{{root}}/dist"

# A directory symlink, or a junction on Windows, which needs no administrator rights
_symlink target link:
    #!/usr/bin/env bash
    set -euo pipefail
    if [ -n "{{windows}}" ]; then
        [ -e "{{link}}" ] || powershell.exe -NoProfile -Command "New-Item -ItemType Junction -Path '$(cygpath -w "{{link}}")' -Target '$(cygpath -w "{{target}}")'" > /dev/null
    else
        ln -sfn "{{target}}" "{{link}}"
    fi

# Run a sandbox's test.zip with graphics, wait out Steam's relaunch, and list the screenshots.
# expect: what the log must hold by then.
_graphics dir ticks out expect="GWTEST PASS":
    #!/usr/bin/env bash
    set -euo pipefail
    out="{{dir}}/write/script-output/{{out}}"
    rm -rf "$out"
    "{{factorio_bin}}" -c "{{dir}}/config.ini" --mod-directory "{{dir}}/mods" --benchmark-graphics "{{dir}}/test.zip" --benchmark-ticks {{ticks}} > "{{dir}}/graphics.log" 2>&1 \
        || { grep -A4 -i "error" "{{dir}}/graphics.log"; exit 1; }
    idle=0
    for _ in $(seq 1 100); do
        command -v pgrep > /dev/null || break
        if pgrep -f -- "--benchmark-graphics {{dir}}/test.zip" > /dev/null; then idle=0; else idle=$((idle + 1)); fi
        if [ "$idle" -ge 5 ]; then break; fi
        sleep 3
    done
    grep -o "{{expect}}.*" "{{dir}}/write/factorio-current.log" || {
        echo "The graphics run did not pass; see {{dir}}/write/factorio-current.log"
        echo "If the log stops early, keep the Factorio window in view while it runs: macOS stops drawing hidden windows."
        exit 1; }
    ls "$out"

# Stop with a clear message when Factorio cannot be found
_factorio:
    @[ -n "{{factorio_bin}}" ] && [ -x "{{factorio_bin}}" ] || { echo "Factorio not found. Install it through Steam or from factorio.com, or set FACTORIO_BIN to its executable."; exit 1; }

# Isolated Factorio profile for headless runs, so tests never touch your saves or logs.
# The "max" variant lives in .build/max and adds the gwifo-test-max marker mod. The "factory"
# variant lives in .build/factory and runs the gwifo-test-factory harness instead.
_sandbox variant="":
    #!/usr/bin/env bash
    set -euo pipefail
    dir="{{build}}"
    extra=""
    harness="gwifo-test"
    if [ "{{variant}}" = "max" ]; then
        dir="{{build}}/max"
        extra=',{"name":"gwifo-test-max","enabled":true}'
    elif [ "{{variant}}" = "factory" ]; then
        dir="{{build}}/factory"
        harness="gwifo-test-factory"
    elif [ "{{variant}}" = "prototype" ]; then
        dir="{{build}}/prototype"
        harness="gwifo-test-prototype"
    elif [ "{{variant}}" = "network" ]; then
        dir="{{build}}/network"
        harness="gwifo-test-network"
    elif [ "{{variant}}" = "kagra" ]; then
        dir="{{build}}/kagra"
        harness="gwifo-test-kagra"
    elif [ "{{variant}}" = "bars" ]; then
        dir="{{build}}/bars"
        harness="gwifo-test-bars"
    elif [ "{{variant}}" = "sequence" ]; then
        dir="{{build}}/sequence"
        harness="gwifo-test-sequence"
    elif [ "{{variant}}" = "gui" ]; then
        dir="{{build}}/gui"
        harness="gwifo-test-gui"
    elif [ "{{variant}}" = "scenario" ]; then
        dir="{{build}}/scenario"
        harness=""
    fi
    mkdir -p "$dir/mods" "$dir/write"
    printf '[path]\nread-data={{read_data}}\nwrite-data=%s\n' "$dir/write" > "$dir/config.ini"
    "{{just_executable()}}" _symlink "{{root}}" "$dir/mods/{{mod_name}}"
    if [ -n "$extra" ]; then "{{just_executable()}}" _symlink "{{root}}/tests/gwifo-test-max" "$dir/mods/gwifo-test-max"; fi
    if [ -n "$harness" ]; then
        "{{just_executable()}}" _symlink "{{root}}/tests/$harness" "$dir/mods/$harness"
        extra=',{"name":"'"$harness"'","enabled":true}'"$extra"
    fi
    printf '{"mods":[{"name":"base","enabled":true},{"name":"%s","enabled":true}%s]}\n' "{{mod_name}}" "$extra" > "$dir/mods/mod-list.json"
