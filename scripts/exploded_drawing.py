"""Beschriftete Explosionszeichnung: OpenSCAD-Rendering + Positionsnummern aus den echten Netzen."""
import math

import manifold3d as m3
import numpy as np
import trimesh
from PIL import Image, ImageDraw, ImageFont

# Name je Komponente; Stueckzahl None = nicht aus der Koerperzahl ableitbar
LABELS = {
    "pad_back": "Rückenpolster", "pad_seat": "Sitzpolster", "bk_cross": "Lehnen-Querträger 60x5", "bk_spars": "Lehnenholm 40x30x3",
    "sr_arms": "Strebenarm 30x8", "sr_pin": "Rastbolzen d12", "fr_carriers": "Sitzträger 40x10", "fr_rails": "Basisrail 40x40x3",
    "fr_brackets": "Scharnierbock 45x10", "fr_buffers": "Gummipuffer d25", "fr_anchors": "Rail-Anker L40x40x4", "la_bars": "Kerbleiter 50x6",
    "la_angles": "Leiterwinkel L30x30x4", "fr_posts": "Vordere Stütze 40x40x3", "mob_handle": "Griff", "corpus_top": "Deckel 21 mm",
    "corpus_webs": "Mittelsteg 21 mm", "corpus_panels": "Stirnwand 21 mm", "corpus_stiles": "Eckstiel 21 mm", "corpus_bulkheads": "Schott 21 mm",
    "corpus_bottom": "Boden 21 mm", "st_mats": "Gummimatte 4 mm", "st_lips": "Gummilippe 25x8", "st_dividers": "Trennsteg 12 mm",
    "st_drawers": "Schublade", "st_slides": "Schubladenschiene", "mob_feet": "Gummifuß d40x20", "mob_traverses": "Traverse 40x40x3",
    "mob_rollers": "Kipprolle d75", "mob_lift_casters": "Heberolle", "mob_casters": "Lenkrolle d50"}
SETS = {"fr_posts": 2, "mob_rollers": 2, "mob_lift_casters": 4, "mob_casters": 4, "mob_handle": 1, "st_drawers": None}
W, H, SS = 3700, 3000, 2            # Zeichenflaeche px, Supersampling-Faktor des Renderings
ROT, CENTER, DIST = (66, 0, 215), (590, 0, 475), 4700


def bodies(mesh):
    m = mesh.copy(); m.merge_vertices()
    return len(m3.Manifold(m3.Mesh(np.asarray(m.vertices, np.float32), np.asarray(m.faces, np.uint32))).decompose())


def font(size, bold=False):
    for f in ("DejaVuSans-Bold.ttf" if bold else "DejaVuSans.ttf", "Arial Bold.ttf" if bold else "Arial.ttf", "arial.ttf"):
        try: return ImageFont.truetype(f, size)
        except OSError: pass
    return ImageFont.load_default(size)


def project(p, w, h):
    """Orthogonale OpenSCAD-Kamera (FOV 22,5 Grad) -> Pixel und Tiefe (gross = nah)."""
    rx, ry, rz = (math.radians(-v) for v in ROT)
    rot = lambda a, ax: trimesh.transformations.rotation_matrix(a, ax)[:3, :3]
    q = (np.asarray(p) - CENTER) @ (rot(rx, [1, 0, 0]) @ rot(ry, [0, 1, 0]) @ rot(rz, [0, 0, 1])).T
    s = h/(2*DIST*math.tan(math.radians(11.25)))
    return np.column_stack([w/2 + q[:, 0]*s, h/2 - q[:, 1]*s]), q[:, 2]


def anchors(model, cell=8):
    """Je Komponente ein sichtbarer Punkt (Tiefenpuffer aus Oberflaechenpunkten)."""
    pts, dep, own = [], [], []
    names = list(model.meshes())
    for i, n in enumerate(names):
        m = model.meshes()[n]
        s = np.asarray(trimesh.sample.sample_surface(m, int(min(120000, 4000 + m.area/12)), seed=1)[0]) + model.comps[n]["ex"]
        xy, d = project(s, W, H); pts.append(xy); dep.append(d); own.append(np.full(len(d), i))
    pts, dep, own = np.vstack(pts), np.hstack(dep), np.hstack(own)
    ij = np.floor(pts/cell).astype(int); grid = np.full((H//cell + 2, W//cell + 2), -1)
    ok = (ij >= 0).all(1) & (ij[:, 0] < grid.shape[1]) & (ij[:, 1] < grid.shape[0])
    o = np.argsort(dep[ok]); grid[ij[ok][o, 1], ij[ok][o, 0]] = own[ok][o]      # naechster Punkt gewinnt
    res = {}
    for i, n in enumerate(names):
        if n not in LABELS: continue
        vis = grid == i
        if not vis.any(): continue
        pad = np.pad(vis, 2)                                                     # moeglichst mitten auf der Flaeche
        score = sum(pad[2+a:pad.shape[0]-2+a, 2+b:pad.shape[1]-2+b] for a in range(-2, 3) for b in range(-2, 3)).astype(float)*vis
        res[n] = score
    return res, cell


def draw(model, render, out_png, out_pdf):
    """render(path, w, h) schreibt das unbeschriftete Rendering."""
    tmp = out_png.with_suffix(".tmp.png")
    render(tmp, W*SS, H*SS)
    img = Image.open(tmp).convert("RGB").resize((W, H), Image.LANCZOS); tmp.unlink()
    a = np.array(img); a[(np.abs(a.astype(int) - a[2, 2]) < 4).all(2)] = 255; img = Image.fromarray(a)
    dr = ImageDraw.Draw(img); score, cell = anchors(model)
    side = {-1: [], 1: []}
    mid = {n: (np.argwhere(s > 0).mean(0)[1] + .5)*cell for n, s in score.items()}
    order = sorted(score, key=lambda n: mid[n])
    for k, n in enumerate(order): side[-1 if k < len(order)/2 else 1].append(n)
    place = {}
    for sd, names in side.items():
        for n in names:                         # gut sichtbarer Punkt, der Beschriftung zugewandt
            s = score[n]; ys, xs = np.nonzero(s >= .8*s.max()); j = np.argmax(xs*sd)
            place[n] = ((xs[j]+.5)*cell, (ys[j]+.5)*cell)
        names.sort(key=lambda n: place[n][1])
    allp = sorted(place, key=lambda n: place[n][1]); pos = {n: i+1 for i, n in enumerate(allp)}
    f, fb = font(36), font(36, True); R = 34; top, bot = 330, H-190
    for sd, names in side.items():
        step = (bot-top)/max(1, len(names)-1); gap = min(step, 92)
        y = [place[n][1] for n in names]
        for i in range(1, len(y)): y[i] = max(y[i], y[i-1]+gap)
        if y and y[-1] > bot:
            y[-1] = bot
            for i in range(len(y)-2, -1, -1): y[i] = min(y[i], y[i+1]-gap)
        for n, yy in zip(names, y):
            px, py = place[n]; cx = 90 if sd < 0 else W-90
            q = SETS.get(n, bodies(model.meshes()[n]))
            t = (f"{q}x " if q else "") + LABELS[n]; tw = dr.textlength(t, font=f)
            tx = cx + R + 16 if sd < 0 else cx - R - 16 - tw
            end = tx + tw + 14 if sd < 0 else tx - 14
            dr.line([(end, yy), (end - sd*40, yy), (px, py)], fill="black", width=3)
            dr.ellipse([px-8, py-8, px+8, py+8], fill="black", outline="white", width=2)
            dr.ellipse([cx-R, yy-R, cx+R, yy+R], fill="white", outline="black", width=4)
            dr.text((cx, yy), str(pos[n]), font=fb, fill="black", anchor="mm")
            dr.text((tx, yy), t, font=f, fill="black", anchor="lm")
    dr.text((60, 60), "Schrägbank – Explosionszeichnung", font=font(64, True), fill="black")
    dr.text((60, 150), "Variante: " + ", ".join(model.defs[k] for k in ("leg_drive_variant", "mobility_variant", "storage_variant", "ladder_variant")), font=font(34), fill="black")
    dr.text((60, H-90), "Schrauben, Muttern und Muffen: out/bom.csv. Zuschnitt: out/cutlist.md. Polster: Maße [UNVERIFIED].", font=font(34), fill="black")
    img.quantize(256).save(out_png, optimize=True); img.save(out_pdf, resolution=W/11.0)
