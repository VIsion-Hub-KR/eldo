#!/usr/bin/env python3
"""NAS 정본(스킬 폴더)의 engine/·mods/를 설치본에 맞춘다. 두 Mac이 같은 기능 목록을 쓰게 한다.

- 정본 경로는 install.sh가 source-path에 적는다.
- 기능 폴더 내용이 바뀐 기능은 그 기능의 install.sh를 다시 실행한다(보조 프로그램 재빌드 등).
- 바뀐 것이 있으면 exit 0, 없으면 exit 1. --stamp-only는 현재 해시만 기록한다.
"""
import hashlib, json, pathlib, subprocess, sys, time

S = pathlib.Path.home() / ".local/share/ai-native/eldo-custom"


def read(f: pathlib.Path):
    # 동기화 폴더가 파일을 받는 중이면 EDEADLK(11)로 잠깐 읽기가 막힌다. 잠시 뒤 다시 읽는다.
    for i in range(10):
        try: return f.read_bytes()
        except OSError as e:
            if e.errno != 11 or i == 9: raise
            time.sleep(3)


def tree_hash(d: pathlib.Path):
    h = hashlib.sha256()
    for f in sorted(p for p in d.rglob("*") if p.is_file() and "node_modules" not in p.parts and "__pycache__" not in p.parts):
        h.update(str(f.relative_to(d)).encode()); h.update(read(f))
    return h.hexdigest()


def main():
    src = pathlib.Path((S / "source-path").read_text().strip())
    if not (src / "engine/apply.py").exists():
        print(f"sync: 정본 없음 {src}"); sys.exit(1)
    stamp_f = S / "sync-stamp.json"
    old = json.loads(stamp_f.read_text()) if stamp_f.exists() else {}
    new = {"engine": tree_hash(src / "engine")}
    for m in sorted((src / "mods").iterdir()):
        if m.is_dir(): new["mod:" + m.name] = tree_hash(m)
    if "--stamp-only" in sys.argv:
        stamp_f.write_text(json.dumps(new, indent=1)); return
    if new == old:
        sys.exit(1)
    for part in ("engine", "mods"):
        subprocess.run(["rsync", "-a", "--delete", "--exclude", "node_modules", f"{src / part}/", f"{S / part}/"], check=True)
    subprocess.run("chmod +x " + str(S) + "/engine/*.sh " + str(S) + "/engine/*.py " + str(S) + "/mods/*/*.sh 2>/dev/null", shell=True)
    changed = [k[4:] for k in new if k.startswith("mod:") and new[k] != old.get(k)]
    for name in changed:
        mj = S / "mods" / name / "mod.json"
        inst = S / "mods" / name / "install.sh"
        if inst.exists() and mj.exists() and not json.loads(mj.read_text()).get("disabled"):
            subprocess.run(["zsh", str(inst)])
    stamp_f.write_text(json.dumps(new, indent=1))
    print("sync: 정본 변경 반영 " + ", ".join(["engine"] if new["engine"] != old.get("engine") else []) + " " + ", ".join(changed))


if __name__ == "__main__":
    main()
