#!/usr/bin/env python3
"""backup/ 안의 sw-database-* 폴더를 최근 N개만 남긴다."""
import pathlib, shutil, sys
d = pathlib.Path(sys.argv[1]); keep = int(sys.argv[2])
old = sorted(d.glob("sw-database-*"), reverse=True)[keep:]
for p in old:
    if p.is_dir() and p.parent == d: shutil.rmtree(p)
