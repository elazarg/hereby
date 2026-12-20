#!/bin/sh
set -eu
cd "$(dirname "$0")"
law=${LAW:-../../.lake/build/bin/law}
for backend in sat diagram; do
    "$law" --backend "$backend" verify open.parts
    "$law" --backend "$backend" verify example.parts
    "$law" --backend "$backend" verify example.parts example.contract
done
