#!/usr/bin/env python3
"""Build, Verifikation und Export der Schraegbank.

  verify_and_export.py                    Default-Variante: STL, PNG, DXF, BOM, Cutlist, Calcs
  verify_and_export.py -s mobility_variant=workbench_casters [-s ...]
  verify_and_export.py --check-only --all-variants   alle 66 Kombinationen pruefen

Exit-Code 1, sobald eine Pruefung FAIL liefert. Alle Masse stammen aus config.scad (Echo).
"""
import argparse, ast, csv, hashlib, itertools, math, os, re, shutil, subprocess, sys, tempfile
from collections import OrderedDict
from concurrent.futures import ProcessPoolExecutor, ThreadPoolExecutor
from pathlib import Path

import numpy as np
import trimesh
import manifold3d as m3

import exploded_drawing

ROOT = Path(__file__).resolve().parents[1]
ASM = ROOT / "assembly.scad"
CACHE = ROOT / "out" / ".cache"
VARIANTS = OrderedDict(
    leg_drive_variant=["slim_flush", "offset_cantilever", "narrow_outrigger", "full_box"],
    mobility_variant=["tip_and_roll", "workbench_casters", "under_casters_50"],
    storage_variant=["open_bays_dividers", "dual_side_drawers", "end_drawer"],
    ladder_variant=["laser_notched_flatbar", "bolted_pin_ladder"])
def combos():
    """Alle zulaessigen Kombinationen; slim_flush hat keine Seitenfaecher fuer dual_side_drawers."""
    return [c for c in itertools.product(*VARIANTS.values()) if not (c[0] == "slim_flush" and c[2] == "dual_side_drawers")]


DEFAULT = {k: v[0] for k, v in VARIANTS.items()}
VOL_TOL = 1.0   # mm3, numerisches Rauschen koplanarer Kontakte

# ---------------------------------------------------------------- OpenSCAD

def scad(out, defs, extra=(), gui=False):
    cmd = ["openscad", "-o", str(out)]
    for k, v in defs.items():
        val = f'"{v}"' if isinstance(v, str) else str(v).lower() if isinstance(v, bool) else str(v)
        cmd += ["-D", f"{k}={val}"]
    cmd += [*extra, str(ASM)]
    if gui and not os.environ.get("DISPLAY") and shutil.which("xvfb-run"):
        cmd = ["xvfb-run", "-a", *cmd]
    r = subprocess.run(cmd, capture_output=True, text=True)
    bad = [l for l in r.stderr.splitlines() if l.startswith(("WARNING", "ERROR"))]
    if r.returncode or bad:
        raise RuntimeError(f"OpenSCAD {defs}: " + "\n".join(bad or [r.stderr[-1500:]]))


def csg_key(path):
    """Hash der CSG ohne leere Knoten, damit gleiche Geometrie variantenuebergreifend gleich hasht."""
    t = path.read_text()
    while True:
        n = re.sub(r"[ \t]*\w+\([^;{}]*\)(?:;| \{\s*\})\n", lambda m: m[0] if re.match(
            r"\s*(cube|sphere|cylinder|polyhedron|square|circle|polygon|text|import)\(", m[0]) else "", t)
        if n == t: break
        t = n
    return hashlib.sha256(t.encode()).hexdigest()[:24]


class Model:
    """Parameter, Stueckliste und Komponentenliste einer Variante (nur Echo, kein Rendern)."""
    def __init__(self, variant=None, **extra):
        self.defs = {**DEFAULT, **(variant or {}), **extra}
        with tempfile.TemporaryDirectory() as t:
            f = Path(t) / "x.echo"
            scad(f, self.defs)
            txt = f.read_text()
        if re.search(r"^(WARNING|ERROR)", txt, re.M):
            raise RuntimeError(txt[:2000])
        self.p, self.bom, self.cut, self.comps = {}, [], [], OrderedDict()
        for line in re.findall(r'^ECHO: "(.*)"$', txt, re.M):
            f = line.split("|")
            if f[0] == "P":
                self.p[f[1]] = ast.literal_eval(f[2].replace("true", "True").replace("false", "False"))
            elif f[0] == "BOM":
                self.bom.append((f[1], f[2], f[3], int(f[4]), f[5]))
            elif f[0] == "CUT":
                self.cut.append((f[1], f[2], *(round(float(v), 1) for v in f[3:6]), f[6]))
            elif f[0] == "COMP":
                self.comps[f[1]] = dict(grp=f[2], kin=f[3], rho=float(f[4]), ex=ast.literal_eval(f[5]))

    def component(self, name):
        """STL in Montagelage 0 Grad; Cache-Schluessel = Hash der ausgewerteten CSG."""
        CACHE.mkdir(parents=True, exist_ok=True)
        with tempfile.TemporaryDirectory() as t:
            csg = Path(t) / "c.csg"
            scad(csg, {**self.defs, "export_part": name})
            key = csg_key(csg)
            stl = CACHE / f"{key}.stl"
            if not stl.exists():
                tmp = Path(t) / "c.stl"
                scad(tmp, {**self.defs, "export_part": name})
                shutil.copy(tmp, str(stl) + f".{os.getpid()}.{name}")
                os.replace(str(stl) + f".{os.getpid()}.{name}", stl)
        mesh = trimesh.load(stl); mesh.metadata["key"] = key
        return mesh

    def meshes(self):
        if not hasattr(self, "_m"):
            with ThreadPoolExecutor(os.cpu_count()) as ex:
                self._m = OrderedDict(zip(self.comps, ex.map(self.component, self.comps)))
        return self._m

    # -------- Kinematik (unabhaengig von OpenSCAD nachgerechnet)
    def strut_geo(self, deg):
        p, a = self.p, math.radians(deg)
        sx, sz = p["x_piv"] - p["r_strut"]*math.cos(a), p["z_piv"] + p["r_strut"]*math.sin(a)
        b = math.asin((sz - p["z_catch"]) / p["l_strut"])
        return (sx, sz), sx - p["l_strut"]*math.cos(b), b

    def pose(self, kin, deg):
        p = self.p
        if kin == "back":
            return trimesh.transformations.rotation_matrix(math.radians(deg), [0, 1, 0], [p["x_piv"], 0, p["z_piv"]])
        if kin == "strut":
            _, x0, b0 = self.strut_geo(0)
            _, x, b = self.strut_geo(deg)
            T = trimesh.transformations.rotation_matrix(b0 - b, [0, 1, 0], [x0, 0, p["z_catch"]])
            return trimesh.transformations.translation_matrix([x - x0, 0, 0]) @ T
        return np.eye(4)

    def posed(self, deg):
        return {n: m.copy().apply_transform(self.pose(self.comps[n]["kin"], deg)) for n, m in self.meshes().items()}

    def masses(self):
        """(Masse, Schwerpunkt) Bank leer und mit Equipment."""
        p, items = self.p, []
        eq = {"eq_plates": p["plate_m"]*min(p["plate_n"], p["plate_cap"]), "eq_bars": p["bar_n"]*p["bar_m"]}
        res = {}
        for label, with_eq in (("leer", False), ("beladen", True)):
            M, S = 0, np.zeros(3)
            for n, m in self.meshes().items():
                mass = eq[n] if n in eq else m.volume*1e-9*self.comps[n]["rho"]
                if n in eq and not with_eq:
                    continue
                M += mass; S += mass*m.center_mass
            res[label] = (M, S/M)
        return res


# ---------------------------------------------------------------- Kollision

def to_manifold(mesh):
    m = mesh.copy(); m.merge_vertices()
    man = m3.Manifold(m3.Mesh(np.asarray(m.vertices, np.float32), np.asarray(m.faces, np.uint32)))
    if man.status() != m3.Error.NoError or (man.is_empty() and len(mesh.faces)):
        raise RuntimeError(f"Netz nicht mannigfaltig: {man.status()}")
    return man


def overlap(a, b):
    """Schnittvolumen zweier Manifolds in mm3."""
    ba, bb = a.bounding_box(), b.bounding_box()
    if any(ba[i] >= bb[i+3] or bb[i] >= ba[i+3] for i in range(3)):
        return 0.0
    return (a ^ b).volume()


_PAIRS, _MANS = {}, {}   # Zwischenspeicher je Prozess: identische Geometrie nur einmal schneiden


def collisions(model, sweep_step=2.5):
    """Alle Paare in jeder Raststellung; Lehne zusaetzlich kontinuierlich 0..angle_max gegen feste Teile."""
    key = {n: m.metadata["key"] for n, m in model.meshes().items()}
    for n, m in model.meshes().items():
        if key[n] not in _MANS: _MANS[key[n]] = to_manifold(m)
    man = {n: _MANS[key[n]] for n in key}
    kin = {n: model.comps[n]["kin"] for n in man}
    hits, notches = [], model.p["back_angles"]
    def test(pairs, deg):
        T = {k: model.pose(k, deg)[:3].tolist() for k in ("back", "strut")}
        cur = {}
        def at(n):
            if n not in cur:
                cur[n] = man[n] if kin[n] == "static" else man[n].transform(T[kin[n]])
            return cur[n]
        for a, b in pairs:
            rel = 0 if kin[a] == kin[b] else (deg, kin[a], kin[b], str(T))
            k = (key[a], key[b], rel)
            if k not in _PAIRS: _PAIRS[k] = overlap(at(a), at(b))
            v = _PAIRS[k]
            if v > VOL_TOL:
                hits.append((deg, a, b, round(v, 1)))
    pairs = list(itertools.combinations(man, 2))
    test([q for q in pairs if kin[q[0]] == kin[q[1]]], 0)
    for d in notches:
        test([q for q in pairs if kin[q[0]] != kin[q[1]]], d)
    sweep = [q for q in pairs if {kin[q[0]], kin[q[1]]} == {"back", "static"}]
    for d in np.arange(sweep_step, model.p["angle_max"], sweep_step):
        if d not in notches:
            test(sweep, float(d))
    return hits


# ---------------------------------------------------------------- Statik

def circ_W(d): return math.pi*d**3/32
CORE = {6: 4.77, 8: 6.47, 10: 8.16, 12: 9.85, 16: 13.55}


class Report:
    def __init__(self): self.lines, self.checks = [], []
    def h(self, t): self.lines += ["", t, "-"*len(t)]
    def t(self, s=""): self.lines.append(s)
    def chk(self, name, val, lim, unit, warn_only=False):
        ok = val <= lim
        st = "OK  " if ok else "WARN" if warn_only else "FAIL"
        self.checks.append((name, val, lim, st.strip()))
        self.lines.append(f"[{st}] {name}: {val:.1f} <= {lim:.1f} {unit}  (Ausnutzung {100*val/lim if lim else 0:.0f} %)")
    def warn(self, s): self.checks.append((s, 1, 0, "WARN")); self.lines.append("[WARN] "+s)
    def status(self, st): return [c for c in self.checks if c[3] == st]


# Lastannahmen Statik (Abstaende ab Drehpunkt entlang der Lehne)
BODY_SHARE = 0.65      # Anteil Koerpermasse auf der Lehne
X_BAR = 500.0          # Langhantel (Brusthoehe)
ELBOW_Z = 150.0        # oberhalb davon soll nichts seitlich ueber das Polster ragen


def statics(model, r):
    p = model.p
    kSF = p["k_dyn"]*p["SF_yield"]*p["g"]
    F = (p["m_user"] + p["m_barbell"])*kSF
    r.h("1 Bemessungslast")
    r.t(f"F_design = (m_user + m_barbell) * g * k_dyn * SF = {F:.0f} N")
    r.t("SF ist in der Last enthalten; Spannungen werden daher direkt gegen fy verglichen.")
    Fb, Fk = p["m_barbell"]*kSF, BODY_SHARE*p["m_user"]*kSF
    Lb = p["x_piv"]
    Fr, a = Fb + Fk, (Fb*X_BAR + Fk*Lb/2)/(Fb + Fk)
    r.t(f"Lehne: 100 % Hantel bei {X_BAR:.0f} mm + {BODY_SHARE:.0%} Koerper gleichverteilt = {Fr:.0f} N, Resultierende {a:.0f} mm ab Drehpunkt")

    r.h("2 Stack-Up")
    r.t(" + ".join(f"{k}={p[k]}" for k in ("h_pad", "h_mech_flat", "t_top", "h_storage_int", "t_mat", "t_bot", "h_base")) + f" = {p['H_total']}")

    r.h("3 Strebenkraefte je Raststellung (Bemessungswerte)")
    r.t("Winkel  x_Raste  beta   Hebelarm  F_Strebe  R_Scharnier  V_Leiter  H_Leiter")
    S, Rm, Vm, Hm, tooth = 0, 0, 0, 0, 0
    for i, d in enumerate(p["back_angles"]):
        (sx, sz), xl, b = model.strut_geo(d)
        A = math.radians(d); arm = p["r_strut"]*math.sin(A + b)
        if d == 0:
            r.t(f"{d:5d}  {xl:7.1f}  {math.degrees(b):5.1f}   Auflage auf Gummipuffern, Strebe lastfrei"); continue
        N = Fr*math.cos(A)*a/arm
        Rx, Rz = -N*math.cos(b), Fr - N*math.sin(b)
        R = math.hypot(Rx, Rz); H, V = N*math.cos(b), N*math.sin(b)
        r.t(f"{d:5d}  {xl:7.1f}  {math.degrees(b):5.1f}  {arm:7.0f}  {N:8.0f}  {R:9.0f}  {V:10.0f}  {H:8.0f}")
        S, Rm, Vm, Hm = max(S, N), max(Rm, R), max(Vm, V), max(Hm, H)
        width = p["notch_x"][i] - p["notch_x"][i-1] - (p["d_catch"] + .5)
        tooth = max(tooth, 6*(H/2)*(p["d_catch"]/2 + .25)/(p["lad"][1]*width**2))
    N1 = S/2

    r.h("4 Verstellmechanik")
    w, t = p["arm"]
    r.chk("Strebenarm Knicken schwache Achse (Euler, beidseitig gelenkig)", N1, math.pi**2*210000*(w*t**3/12)/p["l_strut"]**2, "N")
    r.chk("Strebenarm Druck Nettoquerschnitt", N1/((w - 13)*t), p["fy_S235"], "N/mm2")
    fh = 0.11*(1 - .08)*690*p["kmod_ply"]/1.3   # Lochleibungsfestigkeit Multiplex
    y_c = p["y_pin"] if p["pin_ladder"] else p["y_lad"] + p["lad"][1]/2
    r.chk("Rastbolzen d12 42CrMo4+QT Biegung", N1*(p["y_arm"] + t/2 - y_c)/circ_W(p["d_catch"]), p["fy_pin"], "N/mm2")
    r.chk("Strebenlager M12-8.8 Biegung (Kernquerschnitt)", N1*(p["y_spar"] - p["y_arm"] - t/2)/circ_W(CORE[12]), p["fy_88"], "N/mm2")
    if p["pin_ladder"]:
        r.chk("Stehender Bolzen M10-8.8 Biegung (Kern)", Hm/2*p["d_catch"]/2/circ_W(CORE[10]), p["fy_88"], "N/mm2")
        r.chk("Stehender Bolzen M10-8.8 Abscheren", Hm/2, 0.6*800*math.pi/4*CORE[10]**2/1.25, "N")
        r.chk("Bolzenleiter Lochleibung Multiplex (Last auf 3 von 5 Bolzen)", Hm/2/3/(10*p["t_top"]), fh, "N/mm2")
        res, y_c = p["t_top"], p["y_pin"]
    else:
        r.chk("Kerbleiter Zahnfuss Biegung", tooth, p["fy_S235"], "N/mm2")
        r.chk("Leiter-Verankerung M8 Abscheren je Schraube", Hm/6, 0.6*800*math.pi/4*CORE[8]**2/1.25, "N")
        r.chk("Leiter-Verankerung Lochleibung Multiplex", Hm/6/(8*p["t_top"]), fh, "N/mm2")
        res = p["t_top"] - p["lad_sink"]
    r.chk("Deckel Biegung unter Leiter (mittragend 150 mm)", (Vm/2)*(p["y_web_i"] - y_c)/(150*res**2/6), p["fm_ply"]*p["kmod_ply"]/1.3, "N/mm2")

    r.chk("Rail-Verankerung Lochleibung Multiplex", Hm/2/p["n_anchor"]/(8*p["t_top"]), fh, "N/mm2")
    if p["is_slim"] and model.defs["storage_variant"] == "open_bays_dividers":
        x0, x1, hw = p["windows"][0]; top = p["h_storage_int"] + p["t_mat"] - 18 - hw
        M = Vm/2*(x1 - x0)/4      # Steg-Riegel und 100 mm Deckelstreifen tragen parallel, Rail ignoriert
        r.chk("Riegel ueber Scheibenfenster Biegung", M*p["t_top"]/2/(100*p["t_top"]**3/12 + 21*max(top, 0)**3/12), p["fm_ply"]*p["kmod_ply"]/1.3, "N/mm2")

    r.h("5 Lehnenrahmen und Scharnier")
    w, h, t = p["spar"]
    I = (w*h**3 - (w-2*t)*(h-2*t)**3)/12; o = Lb - p["r_strut"]
    M = Fb*(X_BAR - p["r_strut"]) + Fk*o/Lb*o/2
    r.chk("Lehnenholm Biegung am Strebenlager (2 Holme) + Normalkraft", M/2/(I/(h/2)) + N1/(w*h - (w-2*t)*(h-2*t)), p["fy_S235"], "N/mm2")
    w, t = p["cross"]
    r.chk("Quertraeger 0 Grad: 50 % Lehnenlast, Auflage nur Puffer", Fr*.5*2*p["y_rail"]/8/(w*t**2/6), p["fy_S235"], "N/mm2")
    r.chk("Scharnierbolzen M16-8.8 Biegung (Kern)", Rm/2*(p["y_rail"]-20-p["y_spar"]-p["spar"][0]/2)/circ_W(CORE[16]), p["fy_88"], "N/mm2")
    rs = p["stop"][0]
    r.chk("Endanschlag Zapfen M6-8.8: 200 N Handkraft am Lehnenende, eine Seite", 200*Lb/rs/(math.pi/4*CORE[6]**2), .6*800/1.25, "N/mm2")

    r.h("6 Basisrail, Sitz, Stuetze")
    w, h, t = p["rail"]
    I = (h**4 - (h-2*t)**4)/12; W = I/(h/2)
    if p["corpus"][1] < p["L_total"]:
        ov = min(p["cant_len"], p["L_total"] - p["corpus"][1])
        r.chk("Rail-Kragarm: F_design 50 mm hinter Sitzvorderkante, Stuetze ignoriert", F/2*max(ov-50, 1)/W, p["fy_S235"], "N/mm2")
        r.t(f"       Durchbiegung charakteristisch (ohne Stuetze): {F/p['SF_yield']/2*max(ov-50,1)**3/(3*210000*I):.2f} mm")
    if p["has_post"]:
        L = p["H_total"]
        r.chk("Stuetze Knicken (F_design auf eine Stuetze)", F, math.pi**2*210000*I/L**2, "N")
    w, t = p["carrier"]
    r.chk("Sitztraeger Biegung: F_design auf einem Traeger", F*2*p["y_rail"]/8/(w*t**2/6), p["fy_S235"], "N/mm2")


def handling(model, r):
    p, mas = model.p, model.masses()
    fr, ff, fy = p["foot_x"][0], p["foot_x"][1], p["foot_y"]
    if p["has_post"]:
        ff = p["x_post"]
    r.h("7 Massen und Schwerpunkt")
    for k, (m, c) in mas.items():
        r.t(f"{k:8s}: {m:5.1f} kg, Schwerpunkt x={c[0]:.0f} y={c[1]:.0f} z={c[2]:.0f} mm")
    r.h("8 Kippsicherheit (leer = unguenstig)")
    m, c = mas["leer"]; k = p["k_dyn"]
    x = p["L_total"] - 50
    r.chk("Laengs vorn: Nutzer sitzt auf Vorderkante, Kipp-/Standmoment", max(0, p["m_user"]*k*(x-ff)), m*(ff-c[0]), "kg*mm")
    r.chk("Laengs hinten: Nutzer sitzt auf Kopfende (x=50)", max(0, p["m_user"]*k*(fr-50)), m*(c[0]-fr), "kg*mm")
    # Quer: Resultierende (x, y) gegen die Kippkante hinterer -> vorderer Fuss an derselben Stelle x
    one = (p["m_barbell"]-20)/2; xb = p["x_piv"]-X_BAR
    for name, loads in (
            ("Langhantel einseitig entladen (Scheiben bei y=950)", [(p["m_user"], 600, 0), (20, xb, 0), (one, xb, 950)]),
            ("Nutzer sitzt auf Seitenkante Sitz (y=150)", [(p["m_user"], p["L_total"]-150, 150)]),
            ("sitzend, 25 kg einseitig bei y=500", [(p["m_user"], p["x_piv"]+100, 0), (25, p["x_piv"]+100, 500)])):
        M = m + sum(q[0] for q in loads)
        xr = (m*c[0] + sum(q[0]*q[1] for q in loads))/M; yr = sum(q[0]*q[2] for q in loads)/M
        lim = fy[0] + (fy[1]-fy[0])*(xr-fr)/(ff-fr)
        r.chk(f"Quer: {name}, Resultierende bei x={xr:.0f}", yr, lim, "mm")
    if model.defs["storage_variant"] == "end_drawer":
        r.chk("Laengs hinten: Auszug voll (45 kg + 8 kg) 75 % offen", 53*max(0, fr-(p["corpus"][0]+300-450)), (m-8)*(c[0]-fr), "kg*mm")
    if model.defs["mobility_variant"] == "tip_and_roll":
        r.h("9 Tip & Roll")
        ax, hx = p["x_axle"], p["handle"][0]
        edge = fr - p["foot_d"]/2
        r.t(f"Rollen greifen ab {math.degrees(math.asin(p['wheel_gap']/(edge-ax))):.1f} Grad Kippwinkel (Hinterkante Fuss {edge-ax:.0f} mm vor Achse)")
        zax = p["wheel_gap"] + p["wheel_d"]/2; fmax = 0
        low = [m_.vertices for n, m_ in model.meshes().items() if n not in ("mob_rollers",)]
        V = np.vstack(low) - [ax, 0, zax]
        for d in np.arange(math.degrees(math.asin(p["wheel_gap"]/(edge-ax))) + .5, 45, .5):
            s, co = math.sin(math.radians(d)), math.cos(math.radians(d))
            if (V[:, 2]*co + V[:, 0]*s).min() < -p["wheel_d"]/2: break
            fmax = d
        hz = lambda d: zax + (hx-ax)*math.sin(math.radians(d)) + (p["handle"][1]-zax)*math.cos(math.radians(d))
        r.chk("Schleppwinkel 15 Grad ohne Bodenkontakt", 15, fmax, "Grad")
        r.t(f"Griffhoehe bei 15 Grad: {hz(15):.0f} mm, bei max. {fmax:.0f} Grad: {hz(fmax):.0f} mm")
        for kk, (m, c) in mas.items():
            Fh = m*p["g"]*(c[0]-ax)/(hx-ax)
            if kk == "leer": r.chk("Anhebekraft am Griff, leer", Fh, 350, "N", True)
            else: r.chk("Anhebekraft am Griff, mit Equipment", Fh, 350, "N", True)
            r.t(f"       Last je Rolle ({kk}): {(m - Fh/p['g'])/2:.0f} kg")
    else:
        M = mas["beladen"][0]
        r.h("9 Rollenlast")
        r.t(f"Rollen verfahren beladen, ohne Nutzer: {M/4:.0f} kg je Rolle (Mittel)")
        if model.defs["mobility_variant"] == "under_casters_50":
            tot = (M + p["m_user"] + p["m_barbell"])
            r.chk("Lenkrolle d50 im Training (Last auf 3 Rollen)", tot/3, 100, "kg")
            r.warn("under_casters_50: Bank steht im Training dauerhaft auf Rollen - alle 4 mit Totalfeststeller ausfuehren; Rollhoehe verkleinert Stauraum")


def geometry(model, r, sweep=2.5):
    p = model.p
    r.h("10 Geometrie und Kollision")
    cur = model.posed(0); lo = np.min([m.bounds[0] for m in cur.values()], 0); hi = np.max([m.bounds[1] for m in cur.values()], 0)
    r.dim = hi - lo
    r.t(f"Huellmass 0 Grad: L {hi[0]-lo[0]:.0f} x B {hi[1]-lo[1]:.0f} x H {hi[2]:.0f} mm; Polsterlaenge {p['L_total']} mm, Polsterspalt {p['pad_gap']} mm")
    r.chk("Gesamthoehe flach", hi[2], p["H_total"], "mm")
    r.chk("Gesamtbreite (hart)", hi[1]-lo[1], p["W_max"], "mm")
    r.chk("Gesamtbreite (Ziel Tuerdurchgang)", hi[1]-lo[1], p["W_target"], "mm", True)
    zone = max(np.abs(m.vertices[m.vertices[:, 2] > ELBOW_Z][:, 1]).max(initial=0) for m in cur.values())
    r.chk(f"Ellenbogenzone: Breite aller Teile ueber z={ELBOW_Z:.0f}", 2*zone, p["pad_w"] + 10, "mm", True)
    r.chk("Bodendurchdringung", max(0, -lo[2]), .01, "mm")
    col = collisions(model, sweep)
    r.chk(f"Kollisionen in Rasten {p['back_angles']} und Schwenk in {sweep}-Grad-Schritten", len(col), 0, "Paare")
    for c in col: r.t(f"       {c[0]} Grad: {c[1]} x {c[2]}: {c[3]} mm3")
    if p["pad_gap"] > 50:
        r.warn(f"Polsterspalt {p['pad_gap']} mm bei 0 Grad: folgt zwingend aus Drehpunkt unter dem Polster, starrem Sitz und {p['angle_max']} Grad")
    if not p["plates_fit"]: r.warn(f"Scheiben d{p['plate_d']} passen in dieser Variante nicht hochkant in den Stauraum")
    elif p["plate_cap"] < p["plate_n"]: r.warn(f"Stauraum fasst {p['plate_cap']} von {p['plate_n']} Scheiben")
    if not p["bars_ok"]: r.warn("KH-Stangen finden in dieser Variante keinen Platz im Fach")


def verify(model, sweep=2.5):
    r = Report()
    r.t("BERECHNUNGSPROTOKOLL Schraegbank"); r.t("Variante: " + ", ".join(model.defs[k] for k in VARIANTS))
    r.t("Handrechnung an Ersatzsystemen; Polster-, Scheiben- und Rollenmasse sind [UNVERIFIED].")
    statics(model, r); handling(model, r); geometry(model, r, sweep)
    r.h("Ergebnis"); r.t(f"{len(r.status('OK'))} OK, {len(r.status('WARN'))} WARN, {len(r.status('FAIL'))} FAIL")
    return r


# ---------------------------------------------------------------- Ausgabe

def fmt(v): return f"{v:g}"


def aggregate(rows):
    d = OrderedDict()
    for key, n in rows: d[key] = d.get(key, 0) + n
    return d


def write_lists(model, out):
    cuts = aggregate(((c, 1) for c in model.cut))
    mats = OrderedDict()
    for (mat, *rest), n in cuts.items(): mats.setdefault(mat, []).append((rest, n))
    sheet = lambda m: "Multiplex" in m or "matte" in m
    md = ["# Zuschnittliste", "", "Variante: " + ", ".join(f"`{model.defs[k]}`" for k in VARIANTS), "",
          "Fertigmasse in mm ohne Saegeblattzugabe. Generiert, nicht von Hand aendern.", ""]
    rows = []
    for mat in sorted(mats):
        its = mats[mat]; md += [f"## {mat}", ""]
        if sheet(mat):
            md += ["| Stk | Bauteil | Laenge | Breite | Dicke | Hinweis |", "|---:|---|---:|---:|---:|---|"]
            md += [f"| {n} | {i[0]} | {fmt(i[1])} | {fmt(i[2])} | {fmt(i[3])} | {i[4]} |" for i, n in its]
            q = sum(n*i[1]*i[2] for i, n in its)/1e6; unit = "m2"; txt = "Nettoflaeche"
        else:
            md += ["| Stk | Bauteil | Laenge | Hinweis |", "|---:|---|---:|---|"]
            md += [f"| {n} | {i[0]} | {fmt(i[1])} | {i[4]} |" for i, n in its]
            q = sum(n*i[1] for i, n in its)/1e3; unit = "m"; txt = "Nettolaenge"
        md += ["", f"{txt}: **{q:.2f} {unit.replace('m2', 'm²')}**", ""]
        rows.append(("Halbzeug", mat, "Zuschnitt siehe cutlist.md", f"{q:.2f}", unit, "netto, Verschnitt zuschlagen"))
    (out/"cutlist.md").write_text("\n".join(md), encoding="utf-8")
    def order(k): return (k[0], k[1], [int(s) for s in re.findall(r"\d+", k[2])] or [0])
    parts = aggregate((((c, n, s, note), q) for c, n, s, q, note in model.bom))
    for (c, n, s, note), q in sorted(parts.items(), key=lambda kv: order(kv[0])):
        rows.append((c, n, s, q, "Stk", note))
    with open(out/"bom.csv", "w", newline="", encoding="utf-8-sig") as f:
        w = csv.writer(f, delimiter=";")
        w.writerow(["Pos", "Kategorie", "Bezeichnung", "Spezifikation", "Menge", "Einheit", "Bemerkung"])
        for i, row in enumerate(rows, 1): w.writerow([i, *row])


VIEWS = {  # Name: (Winkel, Kamera, Zusatz)
    "iso_000": (0, "590,0,200,62,0,215,2700", {}), "iso_045": (45, "590,0,330,65,0,215,3300", {}),
    "iso_055_rear": (55, "590,0,330,65,0,300,3300", {}), "side_000": (0, "590,0,230,90,0,0,2600", {}),
    "front": (0, "590,0,230,90,0,90,1700", {}), "rear": (0, "590,0,230,90,0,270,1700", {}),
    "top": (0, "590,0,230,0,0,0,2700", {}), "bottom": (0, "590,0,230,180,0,0,2700", {}),
    "side_055": (55, "590,0,480,90,0,0,3400", {}),
    "section_000": (0, "590,0,230,90,0,0,2600", {"section_view": True, "section_y": 36}),
    "section_030": (30, "590,0,330,90,0,0,3000", {"section_view": True, "section_y": 36}),
    "mechanism": (30, "480,0,350,65,0,325,2500", {"show_pads": False}),
    "exploded": (0, "590,0,430,68,0,215,5200", {"explode": 1})}


def export(model, out):
    for sub in ("stl", "png"):
        shutil.rmtree(out/sub, ignore_errors=True); (out/sub).mkdir(parents=True)
    groups = OrderedDict()
    for n, m in model.meshes().items(): groups.setdefault(model.comps[n]["grp"], []).append(m)
    for g, ms in groups.items(): trimesh.util.concatenate(ms).export(out/"stl"/f"{g}.stl")
    for d in model.p["back_angles"]:
        trimesh.util.concatenate(list(model.posed(d).values())).export(out/"stl"/f"assembly_{d:03d}.stl")
    def png(item):
        name, (deg, cam, extra) = item
        scad(out/"png"/f"{name}.png", {**model.defs, "backrest_angle_deg": deg, **extra},
             ["--imgsize", "1600,1000", "--camera", cam, "--projection", "o" if name[:4] in ("side", "fron", "rear", "top", "bott", "sect") else "p",
              "--colorscheme", "Tomorrow"], gui=True)
    with ThreadPoolExecutor(os.cpu_count()) as ex: list(ex.map(png, VIEWS.items()))
    d = exploded_drawing
    d.draw(model, lambda path, w, h: scad(path, {**model.defs, "backrest_angle_deg": 0, "explode": 1, "show_equipment": False}, [
        "--imgsize", f"{w},{h}", "--camera", ",".join(map(str, (*d.CENTER, *d.ROT, d.DIST))), "--projection", "o", "--colorscheme", "Tomorrow"], gui=True),
        out/"exploded.png", out/"exploded.pdf")
    (out/"ladder.dxf").unlink(missing_ok=True)
    if not model.p["pin_ladder"]: scad(out/"ladder.dxf", {**model.defs, "export_part": "ladder_2d"})
    write_lists(model, out)


def prerender(todo):
    """Fuellt den STL-Cache; jede einzigartige Geometrie wird genau einmal gerendert."""
    with ThreadPoolExecutor(os.cpu_count()) as ex, tempfile.TemporaryDirectory() as t:
        models = list(ex.map(lambda c: Model(dict(zip(VARIANTS, c))), todo))
        def csg(job):
            i, (m, n) = job; f = Path(t)/f"{i}.csg"
            scad(f, {**m.defs, "export_part": n})
            return csg_key(f), (m, n)
        uniq = dict(ex.map(csg, enumerate((m, n) for m in models for n in m.comps)))
        print(f"{len(uniq)} einzigartige Komponenten in {len(models)} Varianten")
        list(ex.map(lambda mn: mn[0].component(mn[1]), uniq.values()))


def check_combo(combo):
    m = Model(dict(zip(VARIANTS, combo))); r = verify(m, 5); f = r.status("FAIL")
    warn = "; ".join(c[0].split(":")[0] for c in r.status("WARN"))
    row = ("| " + " | ".join(combo) + f" | {r.dim[0]:.0f} x {r.dim[1]:.0f} x {m.p['H_total']} | {m.p['h_storage_int']} | "
           f"{m.masses()['leer'][0]:.0f} kg | {len(f)} | {warn} |")
    return row, [l for l in r.lines if l.startswith("[FAIL") or "mm3" in l]


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("-s", "--set", action="append", default=[], metavar="VARIANTE=WERT")
    ap.add_argument("--check-only", action="store_true", help="nur pruefen, nichts exportieren")
    ap.add_argument("--all-variants", action="store_true", help="alle 66 Kombinationen pruefen -> variants.md")
    ap.add_argument("-o", "--out", type=Path, default=ROOT/"out")
    a = ap.parse_args()
    sel = {}
    for s in a.set:
        k, _, v = s.partition("=")
        if v not in VARIANTS.get(k, ()): ap.error(f"{s}: erlaubt sind {dict(VARIANTS)}")
        sel[k] = v
    a.out.mkdir(parents=True, exist_ok=True)
    model = Model(sel); rep = verify(model)
    print("\n".join(rep.lines)); fails = len(rep.status("FAIL"))
    if not a.check_only:
        (a.out/"calcs.txt").write_text("\n".join(rep.lines)+"\n", encoding="utf-8")
        export(model, a.out)
    if a.all_variants:
        rows = ["# Variantenmatrix", "", "| Bein | Mobilitaet | Stauraum | Leiter | L x B x H | h_storage_int | Leermasse | FAIL | Warnungen |", "|---|---|---|---|---|---:|---:|---:|---|"]
        todo = combos()
        prerender(todo)
        with ProcessPoolExecutor(os.cpu_count()) as ex:
            for row, bad in ex.map(check_combo, todo, chunksize=3):
                rows.append(row); fails += sum(l.startswith("[FAIL") for l in bad)
                if bad: print(row, *bad, sep="\n    ")
        print(f"{len(todo)} Varianten geprueft, siehe {a.out/'variants.md'}")
        (a.out/"variants.md").write_text("\n".join(rows)+"\n", encoding="utf-8")
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main())
