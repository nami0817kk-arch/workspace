"""勢力図（figure の type: territory。12-15）：場面の積み重ね・範囲の移り・塗り・出典・境の束ね方。

CI には地図の素材が無いので、その場で作った2つの四角い国と小さな陸で描いて確かめる。
"""
import json
import sys
from pathlib import Path

import pytest
from PIL import Image

from chiso import figures, script, territory

from test_port import FakePainter, _config

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "tools"))
import kuni_regions  # noqa: E402

SQ = lambda x0, y0, x1, y1: [[x0, y0], [x0, y1], [x1, y1], [x1, y0], [x0, y0]]   # 時計回り（shp の外周の向き）
FIG = {"type": "territory", "powers": {"甲": "red", "乙": "blue"},
       "steps": [{"year": "1555", "view": [130, 134, 33, 35], "own": {"甲": ["東国"], "乙": ["西国"]}},
                 {"year": "1557", "own": {"甲": ["西国"]}, "took": ["西国"], "arrows": [["東国", "西国"]],
                  "labels": [["山", 131.0, 34.0]]},
                 {"view": [129, 135, 32, 36]}]}


def _assets(tmp_path):
    maps = tmp_path / "maps"
    (maps / "regions").mkdir(parents=True)
    feats = [{"type": "Feature", "properties": {"name": "西国"}, "geometry": {"type": "Polygon", "coordinates": [SQ(130, 33, 132, 35)]}},
             {"type": "Feature", "properties": {"name": "東国"}, "geometry": {"type": "Polygon", "coordinates": [SQ(132, 33, 134, 35)]}}]
    (maps / "regions" / "kuni.geojson").write_text(json.dumps({"type": "FeatureCollection", "features": feats}), encoding="utf-8")
    (maps / "land_50m.geojson").write_text(json.dumps({"type": "FeatureCollection", "features": [
        {"type": "Feature", "geometry": {"type": "Polygon", "coordinates": [SQ(129.5, 32.5, 134.5, 35.5)]}}]}), encoding="utf-8")
    territory.regions.cache_clear()
    return tmp_path


def _painter(tmp_path):
    sc = script.parse({"title": "t", "sections": [{"title": "一", "lines": [{"語り": "a"}]}]})
    return FakePainter(_config(), sc, _assets(tmp_path), (960, 540))


def test_steps_stack_owners_and_keep_year_and_view():
    st = territory.states(FIG)
    assert st[1]["owner"] == {"東国": "甲", "西国": "甲"}
    assert st[1]["before"]["西国"] == "乙"                          # 取る前の持ち主（斜線の下の色）
    assert territory.shown_owner(st[1])["西国"] == "乙"
    assert st[1]["view"] == [130, 134, 33, 35] and st[2]["year"] == "1557"
    assert st[2]["took"] == [] and st[2]["arrows"] == []            # 取った国・矢印はその場面だけ
    assert territory.states({"steps": [{"view": [0, 1, 0, 1], "own": {"甲": ["a"]}}, {"own": {"": ["a"]}}]})[1]["owner"] == {}


def test_view_moves_center_straight_and_size_by_ratio():
    a, b = [0, 4, 0, 2], [10, 26, 10, 18]
    assert territory.view_between(a, b, 0) == a and territory.view_between(a, b, 1) == b
    w, e, s, n = territory.view_between(a, b, 0.5)
    assert (w + e) / 2 == pytest.approx(10) and (e - w) == pytest.approx(8)      # 幅 4→16 の真ん中は 8（倍率で）


def test_camera_fits_the_view_inside_the_screen():
    cam = territory.Camera([130, 134, 33, 35], (1920, 1080))
    w, e, s, n = cam.bounds()
    assert w <= 130 and e >= 134 and s <= 33 + 1e-9 and n >= 35 - 1e-9
    x, y = cam(132, 34)
    assert (x, y) == pytest.approx((960, 540))


@pytest.mark.parametrize("bad, msg", [({"steps": []}, "steps"), ({"steps": [{"year": "1"}]}, "view"),
                                      ({"steps": [{"view": [1, 2, 3]}]}, "view"),
                                      ({"steps": [{"view": [0, 1, 0, 1], "own": {"甲": "a"}}]}, "own"),
                                      ({"steps": [{"view": [0, 1, 0, 1], "arrows": [["a"]]}]}, "arrows"),
                                      ({"steps": [{"view": [0, 1, 0, 1]}], "upto": 2}, "upto")])
def test_bad_specs_are_stopped_when_reading_the_script(bad, msg):
    with pytest.raises(script.ScriptError, match=msg):
        script.parse({"title": "t", "sections": [{"title": "一", "lines": [{"語り": "a", "figure": {"type": "territory", **bad}}]}]})


def test_upto_on_the_next_line_moves_from_the_previous_scene():
    lines = script.parse({"title": "t", "sections": [{"title": "一", "lines": [
        {"語り": "a", "figure": {**FIG, "upto": 1}}, {"語り": "b", "figure": {**FIG, "upto": 2}}]}]}).lines
    assert json.loads(lines[1].figure)["grow_from"] == 1


def test_draw_paints_owners_hatches_the_taken_land_and_names_unknown_regions(tmp_path):
    p = _painter(tmp_path)
    blank = Image.new("RGBA", (960, 540), (0, 0, 0, 255))
    one = figures.draw(p, blank, {**FIG, "upto": 1}, 1.0).convert("RGB")
    cam = territory.Camera([130, 134, 33, 35], (960, 540))
    r, g, b = one.getpixel(tuple(int(v) for v in cam(133.5, 33.3)))          # 東国＝甲（赤）
    assert r > b + 40
    r, g, b = one.getpixel(tuple(int(v) for v in cam(130.5, 33.3)))          # 西国＝乙（青）
    assert b > r + 40
    two = figures.draw(p, blank, {**FIG, "upto": 2, "grow_from": 1}, 1.0).convert("RGB")
    px = [two.getpixel((x, int(cam(130.5, 33.3)[1]))) for x in range(int(cam(130.2, 0)[0]), int(cam(130.9, 0)[0]))]
    assert any(c[0] > c[2] + 40 for c in px) and any(c[2] > c[0] + 40 for c in px)   # 青の上に赤の斜線
    mid = figures.draw(p, blank, {**FIG, "upto": 3, "grow_from": 2}, 0.5)
    assert mid.size == (960, 540)
    with pytest.raises(ValueError, match="無い国"):
        figures.draw(p, blank, {**FIG, "steps": [{"view": [130, 134, 33, 35], "own": {"甲": ["北国"]}}]}, 1.0)


def test_part_of_a_province_is_overlaid_and_its_border_shows_only_when_owned(tmp_path):
    p = _painter(tmp_path)
    path = tmp_path / "maps" / "regions" / "kuni.geojson"
    data = json.loads(path.read_text(encoding="utf-8"))
    data["features"].append({"type": "Feature", "properties": {"name": "西国の南", "part": True},
                             "geometry": {"type": "Polygon", "coordinates": [SQ(130, 33, 132, 34)]}})
    path.write_text(json.dumps(data), encoding="utf-8")
    territory.regions.cache_clear()
    territory.part_names.cache_clear()
    blank = Image.new("RGBA", (960, 540), (0, 0, 0, 255))
    step = lambda own: {"type": "territory", "names": False, "powers": {"甲": "red"}, "steps": [{"view": [130, 134, 33, 35], "own": own}]}
    x, y = (int(v) for v in territory.Camera([130, 134, 33, 35], (960, 540))(130.5, 34))
    none = figures.draw(p, blank, step({}), 1.0).convert("RGB")
    assert len({none.getpixel((x, yy)) for yy in range(y - 4, y + 5)}) == 1        # 塗っていない一部の境は出ない
    half = figures.draw(p, blank, step({"甲": ["西国の南"]}), 1.0).convert("RGB")
    north, south = half.getpixel((x, y - 20)), half.getpixel((x, y + 20))
    assert south[0] > south[2] + 40 and abs(north[0] - north[2]) < 10


def test_kuni_table_parts_sit_inside_their_province():
    import yaml
    table = yaml.safe_load((Path(__file__).resolve().parent.parent / "kuni.yaml").read_text(encoding="utf-8"))
    for pref, parts in table["一部"].items():
        for name, units in parts.items():
            owners = {next(k for k, us in table[pref].items() if u in us or "*" in us) for u in units}
            assert len(owners) == 1, (name, owners)


def test_credits_only_when_a_territory_map_is_used():
    assert territory.credit_lines([{"type": "map"}, None]) == []
    lines = territory.credit_lines([FIG, FIG])
    assert len(lines) == 2 and "国土数値情報" in lines[0] and "作成" in lines[0]


def test_dissolve_removes_the_shared_edge_and_keeps_the_outline():
    a = [(0, 0), (0, 1), (1, 1), (1, 0), (0, 0)]
    b = [(1, 0), (1, 1), (2, 1), (2, 0), (1, 0)]
    rings = kuni_regions.dissolve([a, b])
    assert len(rings) == 1 and rings[0][0] == rings[0][-1]
    assert abs(kuni_regions.area(rings[0])) == pytest.approx(2)
    spur = [(0, 0), (0, 1), (1, 1), (1, 0), (1, 0.1), (1, 0), (1, 0.1), (1, 0), (0, 0)]       # 細い往復のある形
    three = [(0, 0), (0, 1), (1, 1), (1, 0.1), (1, 0), (1, 0.1), (1, 0), (0, 0)]              # 同じ辺が3回出ても外周は切れない
    assert [len(kuni_regions.dissolve([r])) for r in (spur, three)] == [1, 1]
    line = [(x / 10, 0.0001 * (x % 2)) for x in range(11)] + [(1, 1), (0, 1), (0, 0)]
    assert len(kuni_regions.simplify(line)) < len(line)                  # 細かい揺れは間引く
