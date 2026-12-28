"""Records ./run.sh in a pseudo-terminal and draws it as a looping GIF (macOS, needs: pip install pillow fonttools).

python3 previews/make-gif.py            -> previews/bars.gif, the 24 bars
python3 previews/make-gif.py tqdm       -> previews/tqdm.gif, the 12 tqdm bars
"""
import fcntl, os, pty, re, struct, sys, termios, time
from fontTools.ttLib import TTCollection, TTFont
from PIL import Image, ImageDraw, ImageFont

name = sys.argv[1] if len(sys.argv) > 1 else ""
here = os.path.dirname(os.path.abspath(__file__))
LOOP, FPS, ROWS = 12, 12.5, 12  # every bar is back where it started after 12 seconds
COLS = 84 if name == "" else 40

# record
pid, fd = pty.fork()
if pid == 0:
    time.sleep(.3)
    os.environ["TERM"] = "xterm-256color"
    run = os.path.join(here, "..", "run.sh")
    os.execv(run, [run, name, str(LOOP + 1)])
fcntl.ioctl(fd, termios.TIOCSWINSZ, struct.pack("HHHH", 30, 100, 0, 0))
data, shots, up = b"", [], b"\x1b[%dA\r" % ROWS
while True:
    try: chunk = os.read(fd, 65536)
    except OSError: break
    if not chunk: break
    data += chunk
    while up in data:
        frame, data = data.split(up, 1)
        shots.append((time.time(), frame.decode()))
os.waitpid(pid, 0)
if len(shots) < LOOP * 15: sys.exit(f"only {len(shots)} frames recorded")

# draw
SIZE, PAD = 14, 14
BG, TONES = (24, 25, 33), {"1": (232, 233, 240), "2": (104, 108, 128), "31": (240, 84, 84)}
paths = ["/System/Library/Fonts/Menlo.ttc", "/System/Library/Fonts/Apple Symbols.ttf", "/System/Library/Fonts/Supplemental/Arial Unicode.ttf"]
fonts = [(ImageFont.truetype(p, SIZE), set((TTCollection(p).fonts[0] if p.endswith("ttc") else TTFont(p)).getBestCmap())) for p in paths]
CW, CH = round(fonts[0][0].getlength("M")), sum(fonts[0][0].getmetrics()) + 3
font_of = lambda ch: next((f for f, has in fonts if ord(ch) in has), fonts[0][0])

def draw(text):
    img = Image.new("RGB", (COLS * CW + 2 * PAD, ROWS * CH + 2 * PAD), BG)
    d = ImageDraw.Draw(img)
    for y, line in enumerate(text.replace("\x1b[?25l", "").replace("\r", "").split("\n")[:ROWS]):
        x, tone, top = PAD, "1", PAD + y * CH
        for code, ch in re.findall(r"\x1b\[([0-9;]*)[a-zA-Z]|(.)", line):
            if not ch:
                tone = code if code in ("2", "31") else "1"
                continue
            c, n = TONES[tone], ord(ch)
            h = CH - 3
            if 0x2581 <= n <= 0x2588: d.rectangle([x, top + h - round(h * (n - 0x2580) / 8), x + CW - 1, top + h - 1], fill=c)
            elif 0x2589 <= n <= 0x258F: d.rectangle([x, top, x + max(1, round(CW * (0x2590 - n) / 8)) - 1, top + h - 1], fill=c)
            elif ch != " ":
                f = font_of(ch)
                d.text((x + (CW - f.getlength(ch)) / 2, top + fonts[0][0].getmetrics()[0]), ch, font=f, fill=c, anchor="ls")
            x += CW
    return img

t0, images, k = shots[0][0], [], 0
for i in range(int(LOOP * FPS)):
    while k + 1 < len(shots) and shots[k + 1][0] - t0 <= i / FPS: k += 1
    images.append(draw(shots[k][1]))
palette = images[0].quantize(32)
images = [im.quantize(palette=palette, dither=0) for im in images]
out = os.path.join(here, (name or "bars") + ".gif")
images[0].save(out, save_all=True, append_images=images[1:], duration=round(1000 / FPS), loop=0, optimize=False, disposal=1)
print(out, images[0].size, len(images), "frames", os.path.getsize(out) // 1024, "KB")
