#!/bin/sh
# The tools look for the projects under /home/user. Run this once after cloning: it links every project folder of this repository there.
cd "$(dirname "$0")" || exit 1
for d in */; do
    d=${d%/}
    [ -e "/home/user/$d" ] || ln -s "$PWD/$d" "/home/user/$d"
done
