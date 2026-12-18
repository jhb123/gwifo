# Project commands for the gwifo Factorio mod. Run `just` to list them.

set shell := ["bash", "-euo", "pipefail", "-c"]

factorio_bin := env_var_or_default("FACTORIO_BIN", home_directory() / "Library/Application Support/Steam/steamapps/common/Factorio/factorio.app/Contents/MacOS/factorio")
factorio_data := env_var_or_default("FACTORIO_USER_DATA", home_directory() / "Library/Application Support/factorio")
mods_dir := factorio_data / "mods"
root := justfile_directory()
build := root / ".build"
version := `jq -r .version info.json`
mod_name := `jq -r .name info.json`

# List the commands
default:
    @just --list

# Symlink this folder into Factorio's mods folder, so the game loads the working copy
link:
    #!/usr/bin/env bash
    set -euo pipefail
    target="{{mods_dir}}/{{mod_name}}"
    if [ -L "$target" ]; then echo "Already linked: $target -> $(readlink "$target")"; exit 0; fi
    if [ -e "$target" ]; then echo "Refusing: $target exists and is not a symlink"; exit 1; fi
    ln -s "{{root}}" "$target"
    echo "Linked $target -> {{root}}"

# Remove the symlink from Factorio's mods folder
unlink:
    #!/usr/bin/env bash
    set -euo pipefail
    target="{{mods_dir}}/{{mod_name}}"
    if [ -L "$target" ]; then rm "$target"; echo "Removed $target"; else echo "No symlink at $target"; fi

# Start Factorio through Steam
play:
    open "steam://rungameid/427520"

# Load the mod headless in an isolated profile: checks every prototype and on_init
check: _sandbox
    @rm -f "{{build}}/test.zip"
    @"{{factorio_bin}}" -c "{{build}}/config.ini" --mod-directory "{{build}}/mods" --create "{{build}}/test.zip" > "{{build}}/create.log" 2>&1 \
        || { grep -A4 -i "error" "{{build}}/create.log"; exit 1; }
    @echo "Data stage and on_init OK"

# Run the headless game test: build the demo, lock, detect, research upgrades
test: check
    @"{{factorio_bin}}" -c "{{build}}/config.ini" --mod-directory "{{build}}/mods" --benchmark "{{build}}/test.zip" --benchmark-ticks 8000 > "{{build}}/bench.log" 2>&1 \
        || { grep -A4 -i "error" "{{build}}/bench.log"; exit 1; }
    @grep -o "GWTEST.*" "{{build}}/bench.log"
    @grep -q "GWTEST PASS" "{{build}}/bench.log"

# Run the headless test with 2000-tube (40 km) arms, expecting every milestone including Cosmic Explorer
test-max: (_sandbox "max")
    @rm -f "{{build}}/max/test.zip"
    @"{{factorio_bin}}" -c "{{build}}/max/config.ini" --mod-directory "{{build}}/max/mods" --create "{{build}}/max/test.zip" > "{{build}}/max/create.log" 2>&1 \
        || { grep -A4 -i "error" "{{build}}/max/create.log"; exit 1; }
    @"{{factorio_bin}}" -c "{{build}}/max/config.ini" --mod-directory "{{build}}/max/mods" --benchmark "{{build}}/max/test.zip" --benchmark-ticks 8000 > "{{build}}/max/bench.log" 2>&1 \
        || { grep -A4 -i "error" "{{build}}/max/bench.log"; exit 1; }
    @grep -o "GWTEST.*" "{{build}}/max/bench.log"
    @grep -q "GWTEST PASS" "{{build}}/max/bench.log"

# Run the test with graphics and save screenshots of the noise plot and demo to .build/write/script-output/gwifo
screenshots: check
    @rm -rf "{{build}}/write/script-output/gwifo"
    @"{{factorio_bin}}" -c "{{build}}/config.ini" --mod-directory "{{build}}/mods" --benchmark-graphics "{{build}}/test.zip" --benchmark-ticks 12000 > "{{build}}/graphics.log" 2>&1 \
        || { grep -A4 -i "error" "{{build}}/graphics.log"; exit 1; }
    @ls "{{build}}/write/script-output/gwifo"

# Print the inspiral range and limiting noise of each epoch's reference detector (needs lua)
calibrate:
    lua "{{root}}/tests/noise_calibration.lua" "{{root}}"

# Build dist/<name>_<version>.zip, ready for the mod portal or the mods folder
package:
    #!/usr/bin/env bash
    set -euo pipefail
    stage="{{build}}/package/{{mod_name}}_{{version}}"
    rm -rf "{{build}}/package" && mkdir -p "$stage" "{{root}}/dist"
    rsync -a --exclude .build --exclude dist --exclude tests --exclude docs --exclude justfile \
        --exclude PLAN.md --exclude harper-dictionary.txt --exclude '.*' "{{root}}/" "$stage/"
    rm -f "{{root}}/dist/{{mod_name}}_{{version}}.zip"
    (cd "{{build}}/package" && zip -qr "{{root}}/dist/{{mod_name}}_{{version}}.zip" "{{mod_name}}_{{version}}")
    echo "Built dist/{{mod_name}}_{{version}}.zip"
    unzip -Z1 "{{root}}/dist/{{mod_name}}_{{version}}.zip" | sed 's/^/  /'

# Show gwifo lines and errors from the game's last log
log:
    @grep -n -i -E "gwifo|gw-|error" "{{factorio_data}}/factorio-current.log" || echo "Nothing about gwifo in the log"

# Lint the Markdown docs with harper-cli
lint-docs:
    harper-cli lint README.md --dialect uk -u harper-dictionary.txt --ignore UseTitleCase
    harper-cli lint PLAN.md --dialect uk -u harper-dictionary.txt --ignore UseTitleCase

# Delete build output
clean:
    rm -rf "{{build}}" "{{root}}/dist"

# Isolated Factorio profile for headless runs, so tests never touch your saves or logs.
# The "max" variant lives in .build/max and adds the gwifo-test-max marker mod.
_sandbox variant="":
    #!/usr/bin/env bash
    set -euo pipefail
    dir="{{build}}"
    extra=""
    if [ "{{variant}}" = "max" ]; then
        dir="{{build}}/max"
        extra=',{"name":"gwifo-test-max","enabled":true}'
    fi
    mkdir -p "$dir/mods" "$dir/write"
    printf '[path]\nread-data=__PATH__executable__/../data\nwrite-data=%s\n' "$dir/write" > "$dir/config.ini"
    ln -sfn "{{root}}" "$dir/mods/{{mod_name}}"
    ln -sfn "{{root}}/tests/gwifo-test" "$dir/mods/gwifo-test"
    if [ -n "$extra" ]; then ln -sfn "{{root}}/tests/gwifo-test-max" "$dir/mods/gwifo-test-max"; fi
    printf '{"mods":[{"name":"base","enabled":true},{"name":"%s","enabled":true},{"name":"gwifo-test","enabled":true}%s]}\n' "{{mod_name}}" "$extra" > "$dir/mods/mod-list.json"
