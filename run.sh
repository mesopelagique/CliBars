#!/bin/bash
# ./run.sh                 the 24 bars        ./run.sh hearts 20   one bar, for 20 seconds
# ./run.sh tqdm            the 12 tqdm bars   ./run.sh track       a bar around a loop
# ./run.sh test            compile, then compare every frame with the original
# TOOL4D=/path/to/tool4d ./run.sh   to choose the tool4d
cd "$(dirname "$0")" || exit 1

if [ -z "$TOOL4D" ]; then
	app=$(find "$HOME/Library/Application Support/"{Code,Antigravity}"/User/globalStorage/4d.4d-analyzer/tool4d" \
		-maxdepth 3 -name tool4d.app 2>/dev/null | sort -V | tail -1)
	TOOL4D="$app/Contents/MacOS/tool4d"
fi
[ -x "$TOOL4D" ] || { echo "tool4d not found, set TOOL4D" >&2; exit 1; }

run() { "$TOOL4D" --project="$PWD/Project/CliBars.4DProject" --dataless --startup-method="$1" --user-param="$2"; }

if [ "$1" = test ]; then
	# tool4d has no exit code for a failed test, so read the output
	out=$(mktemp -d); trap 'rm -rf "$out"' EXIT
	run test_compile > "$out/0" 2>&1
	n=0
	for names in \
		smooth,fade,water,bricks,snake,train,domino,zip,mow \
		lights,fuse,almost,pacman,classic,pong,decode,fish,hearts \
		barcode,battery,disco,bowling,popcorn,volume \
		eighths,arrow,pies,shade,tiles,bubbles,braille,lines,stars,rise,dots,sticks; do
		n=$((n + 1)); run test_bars "$names" > "$out/$n" 2>&1 &
	done
	wait
	cat "$out"/*
	[ "$(cat "$out"/* | grep -c '^ok ')" = 36 ] && grep -q '^COMPILE OK' "$out/0" && echo PASSED && exit 0
	echo FAILED; exit 1
fi

tty=false; [ -t 1 ] && tty=true
[[ "$1" =~ ^[a-z]*$ && "${2:-12}" =~ ^[0-9]+$ ]] || { echo "usage: ./run.sh [name] [seconds]" >&2; exit 1; }
"$TOOL4D" --project="$PWD/Project/CliBars.4DProject" --dataless --startup-method=demo --user-param="{\"name\":\"$1\",\"seconds\":${2:-12},\"columns\":$(tput cols),\"rows\":$(tput lines),\"tty\":$tty}" &
pid=$!

# tool4d ignores Ctrl-C, so stop it from here and give the cursor back
stop() {
	kill "$pid" 2>/dev/null
	for _ in 1 2 3 4 5; do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
	kill -9 "$pid" 2>/dev/null
	wait "$pid" 2>/dev/null
	$tty && printf '\n\033[?25h'
	exit 130
}
trap stop INT TERM
wait "$pid"
