"""Re-register the paper doll after atlas rebuilds. Never resample a texture.

Coordinates are the top edges of the packed quads measured from the canvas
centre, positive up. Absolute anchors make repeated runs safe. Transparent
placeholder backs (pins and circlets) stay untouched.
"""
from pathlib import Path
import re
import struct

from add_injured_brush_aliases import BRUSH_DIR, parse_wuxia_brush, save_wuxia_brush

# (portrait front, rear), (marching front, rear). Keep the two halves together.
SEATS = {
    "wx_hat_02": ((58, 33), (9, -2)),
    "wx_hat_03": ((59, 33), (10, -2)),
    "wx_hat_06": ((54, 35), (7, -1)),
    "wx_hat_07": ((59, 34), (9, -2)),
    "wx_hat_09": ((74, 44), (16, 3)),
    "wx_hat_10": ((74, 45), (16, 3)),
    "wx_hat_23": ((57, 28), (8, -5)),
    "wx_hat_26": ((62, 33), (11, -2)),
    "wx_hat_29": ((57, 29), (9, -4)),
    "wx_hat_30": ((63, 34), (11, -2)),
    "wx_helm_chiyou": ((56, 28), (8, -5)),
    "wx_char_hat_bamboo": ((62, 38), (11, -1)),
    "wx_char_hat_taoist": ((64, None), (12, None)),
    "wx_char_hat_topknot": ((54, None), (7, None)),
}

ROOT = Path(BRUSH_DIR)
SYSTEMS = ROOT.parent / "mod_wuxia" / "systems"


def quad(record):
    return struct.unpack_from("<4f", record["tail_bytes"], -19)


def set_quad(record, bounds):
    tail = bytearray(record["tail_bytes"])
    struct.pack_into("<4f", tail, len(tail) - 19, *bounds)
    record["tail_bytes"] = bytes(tail)


def fit(records, world):
    prefix = "wm_" if world else ""
    for name, positions in SEATS.items():
        for side, top in zip(("_front", "_back"), positions[world]):
            if top is None:
                continue
            key = prefix + name + side
            for record in (records[key], records.get(key + "_injured")):
                if record is None:
                    continue
                left, right, bottom, old = quad(record)
                if abs(top - old) > 8:
                    raise ValueError(f"Recheck {key} after atlas change")
                set_quad(record, (left, right, bottom + top - old, top))


def marching_faces(records):
    # Same crop and scale as make_world_bust_from_128, using the portrait UVs.
    for face in range(49, 58):
        source = records[f"wx_head_{face}"]
        name = f"wx_travel_head_{face}"
        meta = bytearray(source["meta53"])
        struct.pack_into("<IIhh", meta, 8, 68, 106, 0, 20)
        row = dict(source, id=name, meta53=bytes(meta))
        left, right, bottom, top = quad(source)
        def map_y(y):
            return 53 - 38 - (82 - y - 10) * 57 / 128
        set_quad(row, (left * 48 / 108, right * 48 / 108, map_y(bottom), map_y(top)))
        records[name] = row


def fallen_poses(records):
    # The native casualty screen asks for the visible brush + "_dead" before
    # the script switches to its fallen pose. Reuse those same mappings.
    coats = (SYSTEMS / "wx_waycoats.nut").read_text(encoding="utf-8")
    for base, name in re.findall(r'(wx_body_\w+)\s*=\s*"(wx_waycoat_\d+)"', coats):
        for suffix in ("_dead", "_worn_dead"):
            records[name + suffix] = dict(records[base + "_dead"], id=name + suffix)
    lore = (SYSTEMS / "wx_line_lore.nut").read_text(encoding="utf-8")
    refs = re.search(r'Fallen\s*=\s*\[([^\]]+)\]', lore).group(1)
    for index, ref in enumerate(re.findall(r'"(\d+)"', refs), 1):
        key = f"wx_roadface_{index:02d}_dead"
        records[key] = dict(records[f"wx_head_{ref}_dead"], id=key)


def update():
    for sheet, process in (
        ("wx_busts_0", lambda r: fit(r, False)),
        ("wx_world_entity_0", lambda r: fit(r, True)),
        ("wx_travelers_0", marching_faces),
        ("wx_corpses_1", fallen_poses),
    ):
        path = ROOT / (sheet + ".brush")
        source = parse_wuxia_brush(path)
        rows = {r["id"]: dict(r) for r in source["records"]}
        if len(rows) != len(source["records"]):
            raise ValueError(f"Duplicate IDs in {path}")
        process(rows)
        if list(rows.values()) != source["records"]:
            save_wuxia_brush(path, dict(source, records=list(rows.values())))
            print(f"{sheet} updated ({len(rows)} records)")


if __name__ == "__main__":
    update()
