# CliBars

Animated terminal progress bars for 4D code that runs with tool4d.

![The 24 bars moving in a terminal](previews/bars.gif)

This is a 4D port of the bars from **[cli-kit](https://github.com/benjilx/cli-kit)** by Ben Gordon ([@benjix](https://x.com/benjix)). The designs are his. cli-kit has many more, such as spinners, animals and text effects, for Python, Node, Rust and shell scripts.

## Watch them

You need [tool4d](https://developer.4d.com/docs/Admin/cli#tool4d). `run.sh` finds the one installed by the 4D-Analyzer extension for VS Code, or set `TOOL4D` to the path of another. It was tested on macOS with tool4d 21 R4.

```bash
./run.sh              # the 24 bars
./run.sh hearts 20    # one bar, for 20 seconds
./run.sh tqdm         # the 12 tqdm bars
./run.sh track        # a bar around a loop
```

## Use them

Add CliBars to your project as a component. Its classes are then in the `cs.clibars` namespace. For a local clone, declare it in `Project/Sources/dependencies.json`:

```json
{"dependencies": {"CliBars": {}}}
```

and give its path in `environment4d.json`, next to your project's `Project` folder:

```json
{"dependencies": {"CliBars": "file:///path/to/CliBars"}}
```

Or copy `Bars.4dm`, `ProgressBar.4dm` and `Terminal.4dm` from `Project/Sources/Classes` into your project, along with the `LICENSE` file. In that case, write `cs.` instead of `cs.clibars.` in the examples below.

A bar around a loop:

```4d
cs.clibars.ProgressBar.new("hearts").track($files; Formula(upload($1)))
```

Or move it yourself, from 0 to 1:

```4d
var $bar:=cs.clibars.ProgressBar.new("water"; {width: 40})
$bar.start()
$bar.update(0.5)
$bar.finish()
```

Only the text, to print yourself (name, progress, width, animation tick, time since 100% from 0 to 1):

```4d
$text:=cs.clibars.Bars.new().bar("battery"; 0.5; 26; 0; 0)
```

4D can't tell whether it is writing to a terminal. When the output goes to a file or a CI log, say so and nothing is drawn:

```4d
cs.clibars.ProgressBar.new("hearts"; {terminal: cs.clibars.Terminal.new(False)})
```

A bar only moves when `update` is called. tool4d ignores Ctrl-C, so if you start it without `run.sh`, your own script has to stop it.

## The bars

`smooth` `fade` `water` `bricks` `snake` `train` `domino` `zip` `mow` `lights` `fuse` `almost` `pacman` `classic` `pong` `decode` `fish` `hearts` `barcode` `battery` `disco` `bowling` `popcorn` `volume`

And twelve in the style of tqdm:

![The 12 tqdm bars moving in a terminal](previews/tqdm.gif)

`eighths` `arrow` `pies` `shade` `tiles` `bubbles` `braille` `lines` `stars` `rise` `dots` `sticks`

## Test

```bash
./run.sh test
```

This compiles the project, then draws 61,632 frames and checks that they are the same as the ones from cli-kit's Node version.

- `node Tests/make-expected.js <path to a clone of cli-kit>` updates the expected results.
- `python3 previews/make-gif.py` records the images again.

## License

MIT, see [LICENSE](LICENSE). The original cli-kit is copyright (c) 2026 Ben Gordon.
