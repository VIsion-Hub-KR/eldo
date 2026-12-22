#!/usr/bin/env python3
"""ELDO 내 기능(mods/*/mod.json)을 ELDO 파일에 적용한다. 여러 번 실행해도 안전하다.

사용:
  apply.py                 실제 ELDO 파일에 적용하고 status.json을 쓴다
  apply.py --root <dir>    <dir>을 HOME처럼 보고 적용한다(원본 복사본 시험용)
  apply.py --drift         원본 사본에 모든 기능을 적용한 결과와 실제 파일을 비교해, 등록 안 된 수정을 찾는다
  apply.py --snapshot      지금 ELDO 버전의 원본 사본을 만든다(업데이트 직후 auto.sh가 실행)
  apply.py --rebuild       원본 사본으로 ELDO 파일을 되돌린 뒤 켜진 기능만 다시 적용한다(기능을 끄거나 뺄 때)
  --quiet                  알림을 띄우지 않는다

target 형식:
  kit/<상대경로 glob>     ~/.connect-ai/connect-ai-browser/<버전>/ 아래(심볼릭 링크 current 제외)
  bridge/<glob>          ~/.connect-ai/browser/bridge-ext/ 아래
  browser/<상대경로>      ~/.connect-ai/browser/ 아래(config.json 등)
op 종류: regex, insert_after, insert_before, drop_lines, json_set. 각 op는 done 문자열이 이미 있으면 건너뛴다.
"""
import filecmp, json, pathlib, re, shutil, subprocess, sys, tempfile, time

ENGINE = pathlib.Path(__file__).resolve().parent
HOME_REAL = pathlib.Path.home()
STATE = HOME_REAL / ".local/share/ai-native/eldo-custom"
MODS_DIR = ENGINE.parent / "mods"   # 설치본은 eldo-custom/{engine,mods}, 정본은 스킬 폴더
IGNORE_BRIDGE = {"config.json", "manifest.json"}


def load_mods():
    mods = []
    for f in sorted(MODS_DIR.glob("*/mod.json")):
        m = json.loads(f.read_text()); m["_dir"] = str(f.parent)
        if not m.get("disabled"): mods.append(m)
    return mods


def kit_versions(home):
    base = home / ".connect-ai/connect-ai-browser"
    return [d for d in sorted(base.glob("*")) if d.is_dir() and not d.is_symlink() and (d / "lib").exists()]


def resolve(home, target):
    kind, _, rel = target.partition("/")
    if kind == "kit":
        return [p for v in kit_versions(home) for p in sorted(v.glob(rel)) if p.is_file() and not p.name.endswith(".orig")]
    if kind == "bridge":
        return [p for p in sorted((home / ".connect-ai/browser/bridge-ext").glob(rel)) if p.is_file() and not p.name.endswith(".orig")]
    if kind == "browser":   # 예: browser/config.json, browser/theme-ext/manifest.json (glob 허용)
        return [p for p in sorted((home / ".connect-ai/browser").glob(rel)) if p.is_file() and not p.name.endswith(".orig")]
    raise ValueError(f"unknown target {target}")


def run_op(s, op):
    """(새 내용, 상태) 상태: already|patched|MISSING|skip"""
    k = op["op"]
    if k == "drop_lines":
        keep = op.get("unless")
        t = "".join(l for l in s.splitlines(True) if op["contains"] not in l or (keep and keep in l))
        return t, ("patched" if t != s else "skip")
    if k == "json_set":
        d = json.loads(s or "{}"); changed = False
        for key, v in op["values"].items():
            cur = d
            parts = key.split(".")
            for p in parts[:-1]: cur = cur.setdefault(p, {})
            if cur.get(parts[-1]) != v: cur[parts[-1]] = v; changed = True
        return (json.dumps(d, ensure_ascii=False, indent=2) + "\n" if changed else s), ("patched" if changed else "already")
    if op.get("done") and op["done"] in s:
        return s, "already"
    if k == "regex":
        t, n = re.subn(op["pattern"], op["replace"], s, count=op.get("count", 1))
        if not n: return s, ("skip" if op.get("optional") else "MISSING")
        return t, ("patched" if t != s else "already")
    if k in ("insert_after", "insert_before"):
        for pat in op["anchors"]:
            m = re.search(pat, s, re.M)
            if not m: continue
            if k == "insert_after":
                j = s.find("\n", m.end()); j = len(s) if j < 0 else j + 1
            else:
                j = s.rfind("\n", 0, m.start()) + 1
            return s[:j] + op["text"] + s[j:], "patched"
        return s, ("skip" if op.get("optional") else "MISSING")
    raise ValueError(f"unknown op {k}")


def patch_targets(home, pt):
    """각 kit 판본을 따로 검사한다. 이전 판본의 성공으로 누락을 가리지 않는다."""
    target = pt["target"]
    alt = pt.get("bundle")
    if target.startswith("kit/"):
        for v in kit_versions(home):
            rule = pt
            files = [p for p in v.glob(target[4:]) if p.is_file() and not p.name.endswith(".orig")]
            if alt and not files:
                rule = alt
                files = list(v.glob("lib/*.mjs"))
            hits = [p for p in files if p.is_file() and not p.name.endswith(".orig")
                    and (not rule.get("require") or rule["require"] in p.read_text())]
            if not hits or (rule is alt and len(hits) != 1):
                if not pt.get("optional"): yield None, str(v / target[4:])
            else:
                for f in hits: yield f, rule
        if not kit_versions(home) and not pt.get("optional"): yield None, target
        return
    found = False
    if alt and target == "bridge/sw*.js" and bridge_entry(home) and not (home / ".connect-ai/browser/bridge-ext" / bridge_entry(home)).is_file():
        yield None, bridge_entry(home)
    for f in resolve(home, target):
        src = f.read_text()
        if not pt.get("require") or pt["require"] in src: rule = pt
        elif alt and alt["require"] in src: rule = alt
        elif alt and f.name in ("sw.js", bridge_entry(home)):
            yield None, str(f)
            continue
        else: continue
        found = True
        yield f, rule
    if not found and not pt.get("optional"): yield None, target


def bridge_entry(home):
    try:
        return json.loads((home / ".connect-ai/browser/bridge-ext/manifest.json").read_text())["background"]["service_worker"]
    except (KeyError, OSError, ValueError): return ""


def apply_all(home, write=True, backup=True, kit_only=False):
    results, reloads, pending = [], set(), {}
    for m in load_mods():
        for pt in m.get("patches", []):
            if kit_only and not pt["target"].startswith("kit/"): continue
            for f, rule in patch_targets(home, pt):
                if f is None:
                    results.append([m["name"], pt["id"], rule, "NO_TARGET"])
                    continue
                s0 = pending.get(f, f.read_text())
                s = s0
                for op in rule["ops"]:
                    s, st = run_op(s, op)
                    if st == "MISSING": break
                else:
                    st = "patched" if s != s0 else "already"
                    if s != s0:
                        pending[f] = s
                        reloads.add(pt.get("reload", "restart"))
                results.append([m["name"], pt["id"], str(f), st])
    # 압축 형식이 다시 바뀌면 일부만 적용하지 않는다.
    if any(r[-1] in ("MISSING", "NO_TARGET") for r in results):
        return [r[:3]+["pending"] if r[3]=="patched" else r for r in results], []
    if write:
        for f, s in pending.items():
            if f.suffix in (".js", ".mjs"):
                mode = "module"
                subprocess.run(["node", "--input-type="+mode, "--check"], input=s, text=True, check=True, capture_output=True)
        for f, s in pending.items():
            if backup:
                b = f.with_name(f.name + ".orig")
                if not b.exists(): shutil.copy2(f, b)
            f.write_text(s)
    return results, sorted(reloads)


def bridge_pristine_for(name, pr_bridge, home):
    """live bridge 파일 이름 → 원본 사본 파일. 진입 파일(manifest의 service_worker)은 sw.js가 원본이다."""
    entry = ""
    try: entry = (json.loads((home / ".connect-ai/browser/bridge-ext/manifest.json").read_text()).get("background") or {}).get("service_worker", "")
    except Exception: pass
    src = pr_bridge / ("sw.js" if name == entry else name)
    return src if src.exists() else None


def kit_src(home):
    """지금 daemon이 쓰는 원본 kit(bridge 원본 sw.js가 있는 곳)."""
    try:
        cab = json.loads((home / ".connect-ai/browser/run.json").read_text()).get("cabBin", "")
        p = pathlib.Path(cab).parent.parent
        if (p / "assets/bridge/sw.js").exists(): return p.resolve()
    except Exception: pass
    cur = home / ".connect-ai/connect-ai-browser/current"
    if cur.is_dir(): return cur.resolve()
    vs = kit_versions(home)
    return vs[-1] if vs else None


def snapshot(force=False):
    """현재 버전 원본 사본: pristine/<kit버전>/{kit,bridge}. .orig와 앱 원본을 우선해 수정 전 상태를 만든다."""
    for v in kit_versions(HOME_REAL):
        dst = STATE / "pristine" / v.name
        if dst.exists() and not force: continue
        tmp = pathlib.Path(tempfile.mkdtemp(dir=STATE))
        for sub in ("lib", "bin", "assets"):
            if (v / sub).exists(): shutil.copytree(v / sub, tmp / "kit" / sub, ignore=shutil.ignore_patterns("node_modules", "*.orig"))
        for o in v.glob("**/*.orig"):
            if "node_modules" in o.parts: continue
            rel = o.relative_to(v).with_name(o.name[:-5])
            (tmp / "kit" / rel).parent.mkdir(parents=True, exist_ok=True); shutil.copy2(o, tmp / "kit" / rel)
        src = v
        if src and (src / "assets/bridge/sw.js").exists():
            shutil.copytree(src / "assets/bridge", tmp / "bridge")
        if dst.exists(): shutil.rmtree(dst)
        dst.parent.mkdir(parents=True, exist_ok=True); tmp.rename(dst)
        print(f"snapshot {v.name} -> {dst}")


def drift():
    """원본 사본 + 모든 기능 = 기대 상태. 실제 파일이 기대와 다르면 등록 안 된 수정이다."""
    out = []
    for v in kit_versions(HOME_REAL):
        pr = STATE / "pristine" / v.name
        if not pr.exists():
            out.append(["NO_PRISTINE", v.name]); continue
        with tempfile.TemporaryDirectory() as td:
            th = pathlib.Path(td)
            kv = th / ".connect-ai/connect-ai-browser" / v.name
            shutil.copytree(pr / "kit", kv)
            be = th / ".connect-ai/browser/bridge-ext"
            live_be = HOME_REAL / ".connect-ai/browser/bridge-ext"
            if v == kit_src(HOME_REAL) and (pr / "bridge").exists():
                shutil.copytree(pr / "bridge", be)
                for lf in live_be.glob("*.js"):
                    src = bridge_pristine_for(lf.name, pr / "bridge", HOME_REAL)
                    if src and src.name != lf.name: shutil.copy2(src, be / lf.name)
            for f in ("config.json",):
                lf = HOME_REAL / ".connect-ai/browser" / f
                if lf.exists(): (th / ".connect-ai/browser").mkdir(parents=True, exist_ok=True); shutil.copy2(lf, th / ".connect-ai/browser" / f)
            checks, _ = apply_all(th, write=True, backup=False, kit_only=not be.exists())
            if any(row[3] in ("NO_TARGET","MISSING") for row in checks):
                out.append(["NO_TARGET", v.name])
                continue
            for exp in kv.rglob("*"):
                if exp.is_file():
                    live = v / exp.relative_to(kv)
                    if not live.exists() or not filecmp.cmp(exp, live, shallow=False): out.append(["DRIFT", str(live)])
            if be.exists():
                for exp in be.rglob("*"):
                    if exp.is_file() and exp.name not in IGNORE_BRIDGE:
                        live = live_be / exp.relative_to(be)
                        if live.exists() and not filecmp.cmp(exp, live, shallow=False): out.append(["DRIFT", str(live)])
    return out


def rebuild():
    """원본 사본으로 되돌리고 켜진 기능만 다시 적용한다."""
    n = 0
    for v in kit_versions(HOME_REAL):
        pr = STATE / "pristine" / v.name / "kit"
        if not pr.exists():
            print(f"원본 사본 없음: {v.name}"); continue
        for exp in pr.rglob("*"):
            if exp.is_file():
                live = v / exp.relative_to(pr)
                if live.exists() and not filecmp.cmp(exp, live, shallow=False): shutil.copy2(exp, live); n += 1
        prb = STATE / "pristine" / v.name / "bridge"
        if v == kit_src(HOME_REAL) and prb.exists():
            for lf in (HOME_REAL / ".connect-ai/browser/bridge-ext").glob("*.js"):
                src = bridge_pristine_for(lf.name, prb, HOME_REAL)
                if src and not filecmp.cmp(src, lf, shallow=False): shutil.copy2(src, lf); n += 1
    print(f"원본으로 되돌린 파일 {n}개")


def notify(msg):
    subprocess.run(["osascript", "-e", f'display notification "{msg}" with title "ELDO 내 기능"'], capture_output=True)


def main():
    a = sys.argv[1:]
    if "--snapshot" in a:
        STATE.mkdir(parents=True, exist_ok=True); snapshot("--force" in a); return
    if "--rebuild" in a:
        rebuild()
    if "--drift" in a:
        d = drift()
        (STATE / "drift.json").write_text(json.dumps({"ts": int(time.time()), "items": d}, ensure_ascii=False, indent=1))
        for x in d: print(*x)
        real = [x for x in d if x[0] == "DRIFT"]
        if real and "--quiet" not in a:
            notify(f"등록 안 된 ELDO 수정 {len(real)}곳이 있습니다. 업데이트 때 사라집니다. AI에게 'ELDO 내 기능 등록해 줘'라고 말씀해 주세요.")
        sys.exit(1 if d else 0)
    home = pathlib.Path(a[a.index("--root") + 1]) if "--root" in a else HOME_REAL
    results, reloads = apply_all(home)
    for r in results: print(*r)
    bad = [r for r in results if r[3] in ("MISSING", "NO_TARGET")]
    if home == HOME_REAL:
        man = {}
        try: man = json.loads((home / ".connect-ai/browser/bridge-ext/manifest.json").read_text())
        except Exception: pass
        STATE.mkdir(parents=True, exist_ok=True)
        (STATE / "status.json").write_text(json.dumps({"ts": int(time.time()), "bridge_version": man.get("version"), "ok": not bad,
                                                       "reloads": reloads, "results": results}, ensure_ascii=False, indent=1))
    print("RELOADS " + ",".join(reloads))
    if bad and "--quiet" not in a:
        notify("새 버전에서 내 기능 일부의 수정 자리를 못 찾았습니다. AI에게 'ELDO 내 기능 다시 맞춰 줘'라고 말씀해 주세요.")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
