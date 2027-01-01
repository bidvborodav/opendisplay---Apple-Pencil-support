"""Names the exported pictures and element files, and writes index.html and README.md. Run by ui-catalogue.sh."""
import html, json, pathlib, re, shutil, sys

source, out = map(pathlib.Path, sys.argv[1:3])
for test in json.load(open(source / "manifest.json")):
    for file in test["attachments"]:
        name = re.match(r"(.+)@(light|dark)@(png|json)_", file["suggestedHumanReadableName"])
        if name:
            (out / name[2]).mkdir(exist_ok=True)
            shutil.copy(source / file["exportedFileName"], out / name[2] / f"{name[1]}.{name[3]}")

GROUPS = [("mode", "page 0 and the mode plate"), ("connect", "transmitter 1, connect"), ("others", "transmitter 1, not on mac?"),
          ("picture", "transmitter 2, picture"), ("permissions", "transmitter 3, permissions"), ("app", "transmitter 4, app"),
          ("receive-", "receiver 1, receive"), ("share", "receiver 2, control"), ("receiver-app", "receiver 3, app"),
          ("real", "the real app, with this Mac's own devices"), ("", "controls and drawings")]
views = {title: [] for _, title in GROUPS}
names = {picture.stem for picture in out.glob("*/*.png")}
# part-10 after part-9
for name in sorted(names, key=lambda n: [int(p) if p.isdigit() else p for p in re.split(r"(\d+)", n)]):
    views[next(title for start, title in GROUPS if name.startswith(start))].append(name)

(out / "README.md").write_text("""# OpenDisplay One, every view

`light/<view>.png` and `dark/<view>.png` are the pictures. `<view>.json` beside each one lists its elements.
`<view>-part-2` is the same page scrolled down. `index.html` shows all of it, with the elements outlined.

In the JSON, `x`, `y`, `w` and `h` are in points from the window's top left corner.
**Pictures have 2 pixels per point**: multiply by 2 to find an element in the full-size picture.

- `parent` is the `id` of the element around it. `visible` is `yes`, `partly` or `no`: a page scrolls behind the tabs.
- The places come from accessibility, so they are the frames that VoiceOver uses. They differ from the drawing in a few cases:
  - A text's frame is its line box, a little taller than the letters.
  - A key whose `label` says more than the text on it, such as "show logs in Finder", has 4 pt extra on every side.
  - A switch's frame holds its word "on" or "off" too, and the same 4 pt.
  - The sentence of a notice has the frame of the whole notice.
  - A text 1 pt wide is a title that is only spoken. `type 59`, `60` and `63` are parts of the scroll bar.
- Not in the JSON: lines, fills and the parts inside a drawing, fonts and colours. Those are in the design tokens, `docs/ui/design/tokens.json`.

""" + "\n".join(f"## {group}\n\n" + "\n".join(f"- {name}" for name in names) + "\n" for group, names in views.items() if names))

def figure(name, look):
    places = out / look / f"{name}.json"
    if not places.exists():
        return ""
    data = json.loads(places.read_text())
    width, height = data["window"]["w"], data["window"]["h"]
    boxes = "".join(
        f'<i style="left:{e["x"] / width:.2%};top:{e["y"] / height:.2%};width:{e["w"] / width:.2%};height:{e["h"] / height:.2%}" '
        f'title="{html.escape(e["role"] + " “" + (e.get("label") or e.get("value") or e.get("title") or "") + "”", quote=True)}&#10;'
        f'{e["x"]:g}, {e["y"]:g} · {e["w"]:g} × {e["h"]:g} pt"></i>'
        for e in data["elements"] if e["visible"] != "no" and e["role"] in ("button", "text", "image", "checkbox", "text field", "switch"))
    return f'<div class="shot"><img loading="lazy" src="{look}/{name}.png" alt="{name}, {look}">{boxes}</div>'

(out / "index.html").write_text("""<!doctype html><meta charset="utf-8"><title>OpenDisplay One, every view</title><style>
body{font:15px system-ui;margin:24px;background:#dcdde0;color:#111}nav a{margin-right:16px;color:inherit}label{position:sticky;top:8px;z-index:2;background:#fff;padding:6px 10px;border-radius:6px}
section{display:flex;flex-wrap:wrap;gap:32px}figure{margin:0}figcaption{margin-bottom:6px;font-weight:600}.pair{display:flex;gap:8px}
.shot{position:relative;width:330px}.shot img{width:100%;display:block}.shot i{position:absolute;box-sizing:border-box}
body:has(#outline:checked) .shot i{outline:1px solid #e0218a}.shot i:hover{outline:2px solid #e0218a!important}</style>
<h1>OpenDisplay One, every view</h1><p>Point at an element for its place and size in points.</p><nav>""" +
    "".join(f'<a href="#g{i}">{g}</a>' for i, g in enumerate(views)) +
    '</nav><p><label><input type="checkbox" id="outline"> outline the elements</label></p>' +
    "".join(f'<h2 id="g{i}">{g}</h2><section>' + "".join(
        f'<figure><figcaption>{n}</figcaption><div class="pair">{figure(n, "light")}{figure(n, "dark")}</div></figure>' for n in names) + "</section>"
        for i, (g, names) in enumerate(views.items())))
print(sum(map(len, views.values())), "views in", out)
