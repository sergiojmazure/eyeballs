#!/bin/zsh
# Sheets of the eyes looking at pointers in different places, on a light and a dark bar.
# Writes /tmp/Eyeballs-shots/ojos-claro.png and ojos-oscuro.png.
set -u
shots=/tmp/Eyeballs-shots
rm -rf $shots
APP_SNAPSHOT=$shots ~/Applications/Eyeballs.app/Contents/MacOS/Eyeballs
ls $shots
