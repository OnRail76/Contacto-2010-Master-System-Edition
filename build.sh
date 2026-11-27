#!/bin/sh
# CONTACTO 2010 (Sega Master System) - full build
set -e
cd "$(dirname "$0")"
python3 gfx/build_gfx.py
python3 src/levels.py
python3 src/music.py
python3 tools/zasm.py src/main.asm -o build/contacto2010.sms --size 0x20000 --sms --sym build/contacto2010.sym --lst build/contacto2010.lst
