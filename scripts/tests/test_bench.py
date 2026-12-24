"""Geometrische und physikalische Invarianten."""
import math
from concurrent.futures import ThreadPoolExecutor

import numpy as np
import pytest
import trimesh

import verify_and_export as ve


def test_design_load(model):
    p = model.p
    assert (p["m_user"] + p["m_barbell"])*p["g"]*p["k_dyn"]*p["SF_yield"] == pytest.approx(4209, abs=1)


def test_all_66_combinations_evaluate_and_respect_stackup():
    combos = [dict(zip(ve.VARIANTS, c)) for c in ve.combos()]
    with ThreadPoolExecutor(4) as ex:
        models = list(ex.map(ve.Model, combos))   # Model wirft bei WARNING/ERROR/assert
    assert len(models) == 66
    for m in models:
        p = m.p
        assert p["h_base"] == (72 if m.defs["mobility_variant"] == "under_casters_50" else 20)
        assert sum(p[k] for k in ("h_pad", "h_mech_flat", "t_top", "t_mat", "t_bot", "h_base", "h_storage_int")) == 450
        assert p["corpus"][2] == {"slim_flush": 249, "offset_cantilever": 480, "narrow_outrigger": 380, "full_box": 500}[m.defs["leg_drive_variant"]]
        assert 1180 <= p["L_total"] <= 1250


@pytest.mark.parametrize("bad", [{"backrest_angle_deg": 20}, {"ladder_variant": "foo"}, {"back_hole_dy": 100}, {"H_total": 300},
                                 {"storage_variant": "dual_side_drawers"}])
def test_invalid_config_is_rejected(bad):
    with pytest.raises(RuntimeError):
        ve.Model(**bad)


def test_strut_closes_linkage_in_every_notch(model):
    p = model.p
    for d, nx in zip(p["back_angles"], p["notch_x"]):
        (sx, sz), xl, _ = model.strut_geo(d)
        assert xl == pytest.approx(nx, abs=1e-2)
        assert math.hypot(sx - xl, sz - p["z_catch"]) == pytest.approx(p["l_strut"])
        assert math.hypot(sx - p["x_piv"], sz - p["z_piv"]) == pytest.approx(p["r_strut"])


@pytest.mark.parametrize("name", ["sr_arms", "bk_spars"])
def test_python_pose_matches_openscad(model, name, tmp_path):
    """Kollisionspruefung rechnet mit derselben Lage, die OpenSCAD darstellt."""
    ve.scad(tmp_path/"x.stl", {**model.defs, "export_part": name, "export_posed": True, "backrest_angle_deg": 45})
    assert np.allclose(trimesh.load(tmp_path/"x.stl").bounds, model.posed(45)[name].bounds, atol=0.02)


def test_meshes_watertight(model):
    for n, m in model.meshes().items():
        assert m.is_watertight, n


@pytest.mark.parametrize("fx", ["model", "pin_model"])
def test_no_collisions(fx, request):
    assert ve.collisions(request.getfixturevalue(fx), 5) == []


def test_collision_check_detects_interference():
    """Negativprobe: ohne Ruecksprung schneidet die Polsterkante bei 55 Grad die Basisrail."""
    assert any({"fr_rails", "pad_back"} == {a, b} for _, a, b, _ in ve.collisions(ve.Model(pad_setback=0), 5))


@pytest.mark.parametrize("dims", [{"L_back": 750, "L_seat": 330}, {"L_back": 800, "L_seat": 360}, {"plate_d": 210}])
def test_real_dimensions_can_be_entered(dims):
    """Gemessene Masse duerfen das Modell nicht brechen."""
    assert ve.collisions(ve.Model(**dims), 5) == []


def test_envelope(model):
    b = np.array([m.bounds for m in model.posed(0).values()])
    lo, hi = b[:, 0].min(0), b[:, 1].max(0)
    assert hi[2] == pytest.approx(450, abs=.01) and lo[2] >= -1e-6
    assert hi[1] - lo[1] <= model.p["W_target"]


def test_elbow_zone_not_wider_than_pad(model):
    """Bankdruecken: ueber 150 mm Hoehe ragt nichts nennenswert ueber das Polster."""
    for d in (0, 30):
        for n, m in model.posed(d).items():
            v = m.vertices[m.vertices[:, 2] > ve.ELBOW_Z]
            assert not len(v) or 2*np.abs(v[:, 1]).max() <= model.p["pad_w"] + 10, n


def test_nested_and_webs_under_rails(model):
    p, m = model.p, model.meshes()
    assert m["bk_spars"].bounds[1][1] < p["y_rail"] - p["rail"][0]/2           # Holme zwischen den Rails
    assert m["bk_spars"].bounds[0][2] < m["fr_rails"].bounds[1][2]             # und auf gleicher Hoehe
    v = m["corpus_webs"].vertices; v = np.abs(v[v[:, 1] > 0][:, 1])
    assert (v.min() + v.max())/2 == pytest.approx(p["y_rail"])


def test_five_mm_wheel_clearance(model):
    assert model.meshes()["mob_rollers"].bounds[0][2] == pytest.approx(5, abs=.1)


@pytest.mark.parametrize("fx", ["model", "pin_model"])
def test_statics_pass_and_scale_with_load(fx, request):
    m = request.getfixturevalue(fx)
    r = ve.Report(); ve.statics(m, r); assert not r.status("FAIL")
    old = m.p["m_barbell"]; m.p["m_barbell"] = 400
    try:
        r2 = ve.Report(); ve.statics(m, r2)
    finally:
        m.p["m_barbell"] = old
    assert r2.status("FAIL")


def test_storage_holds_40kg(model):
    p = model.p
    assert p["plate_n"]*p["plate_m"] == 40 and p["plate_cap"] >= p["plate_n"] and p["bars_ok"]


def test_bom_no_welds_and_lists(model, tmp_path):
    ve.write_lists(model, tmp_path)
    bom = (tmp_path/"bom.csv").read_text(encoding="utf-8-sig")
    assert "schwei" not in bom.lower() and "EPDM" in bom and "Rampa" in bom
    q = ve.aggregate(((n, s), k) for _, n, s, k, _ in model.bom)
    nuts = sum(v for (n, s), v in q.items() if "DIN 985" in n and s == "M8")
    washers = sum(v for (n, s), v in q.items() if n.startswith("Scheibe") and s == "M8")
    assert washers >= nuts > 0
    names = [c[1] for c in model.cut]
    assert names.count("Basisrail") == 2 and names.count("Lehnenholm") == 2 and names.count("Deckel") == 1
