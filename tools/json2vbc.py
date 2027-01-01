#!/usr/bin/env python3
"""Convert a Psych Engine chart (.json) to the VibeCode chart format (.vbc).

Usage: python json2vbc.py chart.json [chart.vbc]

Layout: b"VBC1" + int32 raw size + zlib(payload), little-endian.
payload = int32 meta size + meta JSON + lanes + time deltas + sustains + types.
Times and sustains are stored in ticks of 0.1 ms.
"""
import io
import json
import struct
import sys
import zlib


def varint(out, value):
    while value >= 0x80:
        out.write(bytes(((value & 0x7F) | 0x80,)))
        value >>= 7
    out.write(bytes((value,)))


def ticks(ms):
    return int(ms * 10 + 0.5) if ms >= 0 else -int(-ms * 10 + 0.5)


def convert_old_events(song):
    """Same conversion the engine applies to old charts."""
    if song.get("gfVersion") is None:
        song["gfVersion"] = song.pop("player3", None)
    if song.get("events") is None:
        song["events"] = []
        for section in song["notes"]:
            kept = []
            for note in section["sectionNotes"]:
                if note[1] < 0:
                    song["events"].append([note[0], [[note[2], note[3], note[4]]]])
                else:
                    kept.append(note)
            section["sectionNotes"] = kept


def convert_psych_v1(song):
    """Psych 1.0 lanes are absolute; older charts count from mustHitSection."""
    if not str(song.get("format", "")).startswith("psych_v1"):
        return
    for section in song.get("notes", []):
        if not section.get("mustHitSection"):
            for note in section.get("sectionNotes", []):
                if 0 <= note[1] < 8:
                    note[1] = (int(note[1]) + 4) % 8
    del song["format"]


def encode(song):
    convert_psych_v1(song)
    convert_old_events(song)
    lanes, times, sustains, kinds = (io.BytesIO() for _ in range(4))
    types, sections, last = [], [], 0
    for section in song["notes"]:
        notes = section.get("sectionNotes") or []
        info = {k: v for k, v in section.items() if k != "sectionNotes"}
        info["__n"] = len(notes)
        sections.append(info)
        for note in notes:
            now = ticks(note[0])
            delta, last = now - last, now
            varint(lanes, int(note[1]))
            varint(times, delta * 2 if delta >= 0 else -delta * 2 - 1)  # zigzag
            varint(sustains, max(0, ticks(note[2] if len(note) > 2 and note[2] else 0)))
            kind = note[3] if len(note) > 3 else None
            if kind is None or kind == "":
                varint(kinds, 0)
            else:
                if kind not in types:
                    types.append(kind)
                varint(kinds, types.index(kind) + 1)
    meta = json.dumps({"song": {**song, "notes": sections}, "types": types},
                      separators=(",", ":")).encode()
    payload = b"".join((struct.pack("<i", len(meta)), meta, lanes.getvalue(),
                        times.getvalue(), sustains.getvalue(), kinds.getvalue()))
    return b"VBC1" + struct.pack("<i", len(payload)) + zlib.compress(payload, 9)


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    source = sys.argv[1]
    target = sys.argv[2] if len(sys.argv) > 2 else source.rsplit(".", 1)[0] + ".vbc"
    with open(source, encoding="utf-8-sig") as f:
        text = f.read()
    data = json.JSONDecoder().raw_decode(text.strip())[0]
    song = data["song"] if isinstance(data.get("song"), dict) else data
    data = encode(song)
    with open(target, "wb") as f:
        f.write(data)
    print(f"{source}: {len(text.encode()):,} bytes -> {target}: {len(data):,} bytes")


if __name__ == "__main__":
    main()
