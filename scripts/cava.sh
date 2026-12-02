#!/usr/bin/env bash
# Omacale visualiser helper: runs cava in raw ASCII mode and streams one line
# of ";"-separated bar values (0-1000) per frame. Exits 127 without cava.
# usage: cava.sh [bars]
command -v cava >/dev/null 2>&1 || exit 127
cfg="${XDG_RUNTIME_DIR:-/tmp}/omacale-cava.conf"
cat >"$cfg" <<CONF
[general]
bars = ${1:-60}
framerate = 60
autosens = 1
[input]
method = pipewire
source = auto
[output]
method = raw
raw_target = /dev/stdout
data_format = ascii
ascii_max_range = 1000
bar_delimiter = 59
frame_delimiter = 10
channels = mono
[smoothing]
noise_reduction = 55
CONF
# cava asks PipeWire for 512 frames, which lowers the graph quantum on start and
# raises it on stop -- an audible click on some USB devices (#41). Ask for the
# graph's own quantum instead, so starting the visualiser never retunes it.
pw=$(pw-metadata -n settings 2>/dev/null)
get() { sed -n "s/.*key:'$1' value:'\([0-9]*\)'.*/\1/p" <<<"$pw"; }
q=$(get clock.force-quantum); [ "${q:-0}" -gt 0 ] || q=$(get clock.quantum)
r=$(get clock.force-rate);    [ "${r:-0}" -gt 0 ] || r=$(get clock.rate)
[ -n "$q" ] && [ -n "$r" ] && export PIPEWIRE_LATENCY="$q/$r"
exec cava -p "$cfg"
