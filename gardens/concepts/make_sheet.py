#!/usr/bin/env python3
"""make_sheet.py -- write the GARDENS concept sheet as ONE self-contained local HTML file.

usage:
  python gardens/concepts/make_sheet.py MANIFEST.json OUT.html

Images are embedded as base64 JPEG, SVG diagrams inline, CSS inline: the file can be moved or
sent on its own (project rule: local HTML, no cloud pages).

MANIFEST (all *_html values are HTML fragments; image values are absolute paths):
{
  "title": str, "subtitle_html": str,
  "overview": path | null, "overview_caption": str,   # the four far views side by side
  "asked_html": str,                      # the owner's request and reference
  "reference": path, "reference_caption": str,
  "fixed_html": str,                      # what every concept shares
  "concepts": [{
      "key": str, "letter": "A", "name": str, "tagline": str, "idea_html": str,
      "hero": path, "hero_caption": str, "place": path, "place_caption": str,
      "section": path | null, "plan": path | null,          # drawings as images (PNG), or
      "section_svg": path | null, "plan_svg": path | null,  # ... as inline SVG
      "diagram_caption": str,
      "facts": [[label, value], ...], "places": [str, ...],
      "pros_html": str, "risks_html": str
  }],
  "compare": {"headers": [str, ...], "rows": [[str, ...], ...]},
  "recommendation_html": str, "questions_html": str,
  "extra": [{"title": str, "html": str, "image": path | null, "caption": str}],
  "top": [{"title": str, "html": str, "images": [{"path": path, "caption": str, "max_w": int}],
           "html_after": str}],                              # optional, shown first on the page
  "footer_html": str
}
"""
import base64
import html
import io
import json
import os
import re
import sys

from PIL import Image

CSS = """
  :root { --bg:#10181d; --panel:#16222a; --stone:#223238; --line:#34505c; --ink:#c9d3d4; --dim:#8fa3a8;
          --amber:#d08e4d; --hot:#f6c27a; --red:#7a4440; --green:#868030; }
  * { box-sizing: border-box; }
  body { margin:0; background:var(--bg); color:var(--ink); font:16px/1.55 "Segoe UI", system-ui, sans-serif; }
  main { max-width: 1240px; margin: 0 auto; padding: 40px 28px 90px; }
  h1 { font-size: 34px; letter-spacing: .14em; color: var(--hot); margin: 0 0 4px; font-weight: 600; }
  h2 { font-size: 20px; letter-spacing: .1em; text-transform: uppercase; color: var(--amber); margin: 54px 0 12px;
       border-bottom: 1px solid var(--line); padding-bottom: 6px; font-weight: 600; }
  h3 { font-size: 16px; color: var(--hot); margin: 22px 0 6px; }
  p { margin: 8px 0; max-width: 84ch; }
  .sub { color: var(--dim); margin-bottom: 26px; }
  table { border-collapse: collapse; width: 100%; margin: 12px 0 6px; font-size: 14.5px; }
  th, td { text-align: left; vertical-align: top; padding: 7px 10px; border-bottom: 1px solid #22323a; }
  th { color: var(--dim); font-weight: 600; font-size: 12.5px; letter-spacing: .08em; text-transform: uppercase; }
  td.n { white-space: nowrap; color: var(--hot); }
  .tag { display:inline-block; font-size: 11.5px; letter-spacing:.06em; padding: 1px 7px; border:1px solid var(--line);
         border-radius: 3px; color: var(--dim); margin-right: 4px; white-space: nowrap; }
  .tag.you { color: var(--hot); border-color: var(--amber); }
  .tag.mine { color: #9fb7bd; }
  ul { margin: 6px 0 6px 20px; padding: 0; max-width: 82ch; }
  li { margin: 4px 0; }
  figure { margin: 14px 0 8px; }
  figure img { display:block; width:100%; height:auto; border:1px solid #22323a; }
  figcaption { color: var(--dim); font-size: 13.5px; margin-top: 6px; max-width: 110ch; }
  .two { display:grid; grid-template-columns: 1fr 1fr; gap: 18px; align-items:start; }
  .cols { display:grid; grid-template-columns: 1.1fr .9fr; gap: 26px; align-items:start; }
  .panel { background: var(--panel); border: 1px solid #22323a; padding: 14px 16px; }
  .concept { margin-top: 64px; padding-top: 8px; border-top: 3px solid var(--line); }
  .concept h2 { border: 0; margin: 18px 0 0; font-size: 26px; color: var(--hot); letter-spacing: .16em; }
  .concept .letter { display:inline-block; min-width: 38px; color: var(--bg); background: var(--amber); text-align:center;
                     margin-right: 12px; letter-spacing: 0; }
  .concept .tagline { color: var(--amber); font-size: 17px; margin: 2px 0 12px; }
  .diagram { background:#0c1014; border:1px solid #22323a; padding: 8px; overflow:auto; cursor: zoom-in; }
  .diagram.big { grid-column: 1 / -1; cursor: zoom-out; }
  .diagram svg, .diagram img { display:block; width:100%; height:auto; }
  .note { color: var(--dim); font-size: 14px; }
  .toc a { color: var(--hot); text-decoration: none; margin-right: 18px; white-space: nowrap; }
  .pick { border-left: 3px solid var(--amber); padding: 6px 14px; background: #131d23; }
  code { color: #d9c9a8; font-size: 13.5px; }
  @media (max-width: 900px) { .two, .cols { grid-template-columns: 1fr; } }
"""


def img_tag(path, alt="", max_w=1672, quality=88):
    if not path or not os.path.exists(path):
        return '<p class="note">[image missing: %s]</p>' % html.escape(str(path))
    im = Image.open(path).convert("RGB")
    if im.width > max_w:
        im = im.resize((max_w, round(im.height * max_w / im.width)), Image.LANCZOS)
    buf = io.BytesIO()
    im.save(buf, "JPEG", quality=quality, optimize=True)
    b64 = base64.b64encode(buf.getvalue()).decode("ascii")
    return '<img alt="%s" src="data:image/jpeg;base64,%s">' % (html.escape(alt), b64)


def svg_inline(path):
    if not path or not os.path.exists(path):
        return ""
    s = open(path, encoding="utf-8").read()
    s = re.sub(r"<\?xml[^>]*\?>", "", s)
    s = re.sub(r"<!DOCTYPE[^>]*>", "", s)
    return s.strip()


def figure(path, caption, alt=""):
    return "<figure>%s<figcaption>%s</figcaption></figure>" % (img_tag(path, alt or caption[:80]), caption)


def build(m):
    out = []
    w = out.append
    w("<!DOCTYPE html>\n<html lang=\"en\">\n<head>\n<meta charset=\"utf-8\">")
    w("<title>%s</title>\n<style>%s</style>\n</head>\n<body>\n<main>" % (html.escape(m["title"]), CSS))
    w("<h1>%s</h1>" % html.escape(m["title"]))
    w('<p class="sub">%s</p>' % m.get("subtitle_html", ""))
    toc = ['<a href="#asked">What you asked</a>', '<a href="#fixed">What all share</a>']
    for c in m["concepts"]:
        toc.append('<a href="#c_%s">%s %s</a>' % (c["key"], html.escape(c["letter"]), html.escape(c["name"])))
    toc += ['<a href="#compare">Side by side</a>', '<a href="#pick">%s</a>' % html.escape(m.get("pick_title", "My pick and open questions"))]
    if m.get("top"):
        toc.insert(0, '<a href="#now">Where it stands now</a>')
    w('<p class="toc">%s</p>' % " ".join(toc))

    # the manager's own sections at the head of the page (the newest state first)
    for i, e in enumerate(m.get("top", [])):
        w('<h2%s>%s</h2>' % (' id="now"' if i == 0 else "", html.escape(e["title"])))
        w(e.get("html", ""))
        for im in e.get("images", []):
            cap = im.get("caption", "")
            w("<figure>%s<figcaption>%s</figcaption></figure>"
              % (img_tag(im["path"], cap[:80], max_w=im.get("max_w", 1672)), cap))
        w(e.get("html_after", ""))

    w('<h2 id="asked">What you asked for</h2>')
    w(m.get("asked_html", ""))
    if m.get("reference"):
        w(figure(m["reference"], m.get("reference_caption", "Your reference picture.")))

    if m.get("overview"):
        w('<h2 id="glance">The four at a glance</h2>')
        w(figure(m["overview"], m.get("overview_caption", "")))

    w('<h2 id="fixed">What every concept shares</h2>')
    w(m.get("fixed_html", ""))

    for c in m["concepts"]:
        w('<section class="concept" id="c_%s">' % c["key"])
        w('<h2><span class="letter">%s</span>%s</h2>' % (html.escape(c["letter"]), html.escape(c["name"])))
        w('<p class="tagline">%s</p>' % html.escape(c.get("tagline", "")))
        w(c.get("idea_html", ""))
        if c.get("hero"):
            w(figure(c["hero"], c.get("hero_caption", "")))
        if c.get("place"):
            w(figure(c["place"], c.get("place_caption", "")))
        sec, plan = svg_inline(c.get("section_svg")), svg_inline(c.get("plan_svg"))
        if c.get("section"):
            sec = img_tag(c["section"], "section", max_w=1500, quality=90)
        if c.get("plan"):
            plan = img_tag(c["plan"], "plan", max_w=1500, quality=90)
        if sec or plan:
            w('<div class="two">')
            tog = ' onclick="this.classList.toggle(\'big\')" title="click to enlarge"'
            if sec:
                w('<div class="diagram"%s>%s</div>' % (tog, sec))
            if plan:
                w('<div class="diagram"%s>%s</div>' % (tog, plan))
            w("</div>")
            w('<p class="note">%s Click a drawing to enlarge it.</p>' % c.get("diagram_caption", ""))
        w('<div class="cols"><div>')
        if c.get("facts"):
            w("<table>")
            for k, v in c["facts"]:
                w("<tr><th>%s</th><td>%s</td></tr>" % (html.escape(k), v))
            w("</table>")
        w("</div><div>")
        if c.get("places"):
            w("<h3>Places you would remember</h3><ul>%s</ul>" % "".join("<li>%s</li>" % p for p in c["places"]))
        if c.get("pros_html"):
            w("<h3>Why pick it</h3>" + c["pros_html"])
        if c.get("risks_html"):
            w("<h3>Risks and costs</h3>" + c["risks_html"])
        w("</div></div>")
        w("</section>")

    cmp_ = m.get("compare")
    if cmp_:
        w('<h2 id="compare">Side by side</h2>')
        w("<table><tr>%s</tr>" % "".join("<th>%s</th>" % html.escape(h) for h in cmp_["headers"]))
        for row in cmp_["rows"]:
            w("<tr>%s</tr>" % "".join("<td>%s</td>" % cell for cell in row))
        w("</table>")

    w('<h2 id="pick">%s</h2>' % html.escape(m.get("pick_title", "My pick and the open questions")))
    w('<div class="pick">%s</div>' % m.get("recommendation_html", ""))
    w(m.get("questions_html", ""))

    for e in m.get("extra", []):
        w("<h2>%s</h2>" % html.escape(e["title"]))
        w(e.get("html", ""))
        if e.get("image"):
            fig = figure(e["image"], e.get("caption", ""))
            if e.get("image_width"):
                fig = fig.replace("<figure>", '<figure style="max-width:%s">' % e["image_width"], 1)
            w(fig)

    w('<p class="note" style="margin-top:50px">%s</p>' % m.get("footer_html", ""))
    w("</main>\n</body>\n</html>")
    return "\n".join(out)


def main():
    if len(sys.argv) != 3:
        print(__doc__)
        sys.exit(2)
    m = json.load(open(sys.argv[1], encoding="utf-8"))
    page = build(m)
    with open(sys.argv[2], "w", encoding="utf-8") as f:
        f.write(page)
    print("%s  %.1f MB" % (sys.argv[2], len(page.encode("utf-8")) / 1e6))


if __name__ == "__main__":
    main()
