#!/usr/bin/env python3
"""build_sheet.py -- assemble the GARDENS concept sheet (one self-contained local HTML).

    python gardens/concepts/build_sheet.py [OUT.html]

Reads the editor's texts (screenshots/gardens/_work/sheet_texts.json), the manager's own texts
(sheet_manager.json next to this file: title, what was asked, the pick, the questions), the eight
paintings and the eight drawings, builds the 2 x 2 overview of the far views, writes the manifest
and runs make_sheet.py. Missing pictures show as a note, so the sheet can be built at any time.
"""
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
WATCH = "C:/code/darkdeco/screenshots/gardens"
WORK = WATCH + "/_work"
OUT = sys.argv[1] if len(sys.argv) > 1 else WATCH + "/CONCEPTS.html"

CONCEPTS = [("stair", "A", "THE GREAT STAIR"), ("cleft", "B", "THE CLEFT"),
            ("spiral", "C", "THE SPIRAL"), ("crescent", "D", "THE CRESCENT")]


def load(path, default):
    try:
        return json.load(open(path, encoding="utf-8"))
    except Exception as e:
        print("note: %s not read (%s)" % (path, e))
        return default


def pic(name):
    p = "%s/%s" % (WORK, name)
    return p if os.path.exists(p) else None


def painting(key, view):
    """The painter's final file, or (while it is still missing) its newest posted frame with the
    label bar cut off."""
    p = pic("%s_%s.png" % (key, view))
    if p:
        return p
    import glob
    from PIL import Image
    posts = sorted(glob.glob("%s/%s_%s_[0-9][0-9].png" % (WATCH, key, view)))
    if not posts:
        return None
    im = Image.open(posts[-1]).convert("RGB")
    bar = im.height - round(im.width * 941 / 1672)          # post.py puts a label bar on top
    if 0 < bar < 80:
        im = im.crop((0, bar, im.width, im.height))
    out = "%s/_wip_%s_%s.png" % (WORK, key, view)
    im.save(out)
    print("note: %s_%s is not final yet, using %s" % (key, view, os.path.basename(posts[-1])))
    return out


def main():
    texts = load(WORK + "/sheet_texts.json", {})
    mine = load(os.path.join(HERE, "sheet_manager.json"), {})
    tc = texts.get("concepts", {})

    over = WORK + "/overview_heroes.png"
    args = [sys.executable, os.path.join(HERE, "overview.py"), over]
    for key, letter, name in CONCEPTS:
        args += ["%s=%s" % (letter, painting(key, "hero") or "%s/%s_hero.png" % (WORK, key)), name]
    subprocess.run(args, check=False)

    concepts = []
    for key, letter, name in CONCEPTS:
        t = tc.get(key, {})
        cap = mine.get("captions", {}).get(key, {})
        concepts.append({
            "key": key, "letter": letter, "name": name,
            "tagline": t.get("tagline", ""), "idea_html": t.get("idea_html", ""),
            "hero": painting(key, "hero") or WORK + "/%s_hero.png" % key,
            "hero_caption": cap.get("hero", "Far view from the city."),
            "place": painting(key, "place") or WORK + "/%s_place.png" % key,
            "place_caption": cap.get("place", "Close view of its signature place."),
            "section": pic(key + "_section.png"), "plan": pic(key + "_plan.png"),
            "diagram_caption": t.get("diagram_caption", ""),
            "facts": t.get("facts", []), "places": t.get("places", []),
            "pros_html": t.get("pros_html", ""), "risks_html": t.get("risks_html", ""),
        })

    extra = []
    if texts.get("site_html"):
        extra.append({"title": "Where it could stand", "html": texts["site_html"], "image": pic("site_map.png"),
                      "image_width": "780px",
                      "caption": mine.get("site_caption", "The four sites, to scale against the city grid.")})
    if texts.get("also_html"):
        extra.append({"title": "Two more directions, in words only", "html": texts["also_html"], "image": None,
                      "caption": ""})
    for e in mine.get("extra", []):
        extra.append(e)

    manifest = {
        "title": mine.get("title", "THE GARDENS"),
        "subtitle_html": mine.get("subtitle_html", "") + (
            '<br><b style="color:#f6c27a">%s</b>' % mine["wip_note_html"] if mine.get("wip_note_html") else ""),
        "asked_html": mine.get("asked_html", ""),
        "reference": WATCH + "/reference_user.png",
        "reference_caption": mine.get("reference_caption", "Your reference picture."),
        "overview": over if os.path.exists(over) else None,
        "overview_caption": mine.get("overview_caption", ""),
        "fixed_html": mine.get("fixed_html") or texts.get("fixed_html", ""),
        "concepts": concepts,
        "compare": mine.get("compare") or texts.get("compare"),
        "pick_title": mine.get("pick_title", "My pick and the open questions"),
        "recommendation_html": mine.get("recommendation_html", ""),
        "questions_html": mine.get("questions_html", ""),
        "extra": extra,
        "top": mine.get("top", []),
        "footer_html": mine.get("footer_html", ""),
    }
    mpath = WORK + "/manifest.json"
    json.dump(manifest, open(mpath, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    subprocess.run([sys.executable, os.path.join(HERE, "make_sheet.py"), mpath, OUT], check=True)


if __name__ == "__main__":
    main()
