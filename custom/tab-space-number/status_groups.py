"""Read only active ELDO group numbers from the latest local Chromium session."""

import json
import struct


def observe(root):
    data = json.loads((root / "spaces.json").read_text())["spaces"]
    folder = root / "profile/Default/Sessions"
    path = max(folder.glob("Session_*"), key=lambda p: p.stat().st_mtime)
    if path.stat().st_size > 64000000:
        raise ValueError("session size")
    b = path.read_bytes()
    if b[:4] != b"SNSS" or len(b) > 64000000:
        raise ValueError("session format")
    i = 8
    tabs = {}
    titles = {}
    valid = {
        t.get("tabId") if isinstance(t, dict) else t
        for x in data.values()
        if not x.get("doneAt") and x.get("profile", "default") == "default"
        for t in (x.get("pages") or {}).values()
        if isinstance(t, (dict, int))
    }
    if not valid:
        return {}
    while i + 3 <= len(b):
        n = int.from_bytes(b[i : i + 2], "little")
        i += 2
        if not n or i + n > len(b):
            break
        c = b[i]
        d = b[i + 1 : i + n]
        i += n
        if c == 25 and len(d) == 32:
            tab = struct.unpack_from("<I", d)[0]
            if tab not in valid:
                continue
            tabs[tab] = d[8:24] if d[24] else None
        elif c == 27 and len(d) >= 24:
            size = struct.unpack_from("<I", d, 20)[0]
            if size <= 120 and len(d) >= 24 + 2 * size:
                titles[d[4:20]] = d[24 : 24 + 2 * size]
        elif c == 16 and len(d) >= 4:
            tabs.pop(struct.unpack_from("<I", d)[0], None)
    result = {}
    for k, x in data.items():
        if (
            not k.isdigit()
            or x.get("doneAt")
            or x.get("profile", "default") != "default"
            or not x.get("pages")
        ):
            continue
        names = {
            titles.get(tabs.get(t.get("tabId") if isinstance(t, dict) else t))
            for t in x["pages"].values()
            if isinstance(t, (int, dict))
        }
        names.discard(None)
        if len(names) != 1:
            result[k] = "unknown"
            continue
        name = names.pop().decode("utf-16le", "replace")
        if name == "Done":
            result[k] = "unknown"
            continue
        result[k] = "numbered" if name.startswith("#" + k + " ") else "missing"
    return result


def number_missing(root):
    # Never read website content or export names. Ignore inactive or unrecognized profiles.
    import os

    try:
        run = json.loads((root / "run.json").read_text())
        pid = int(run["chromePid"])
        if pid <= 1:
            return False
        os.kill(pid, 0)
        return "missing" in observe(root).values()
    except (
        OSError,
        KeyError,
        TypeError,
        ValueError,
        AttributeError,
        struct.error,
        OverflowError,
    ):
        return False
