"""Confere o tamanho e SHA-256 das fontes recebidas antes de refazer a ETL."""

import argparse, hashlib, json
from pathlib import Path

p = argparse.ArgumentParser(description=__doc__)
p.add_argument("pasta", type=Path)
a = p.parse_args()
root = Path(__file__).resolve().parents[1]
for row in json.loads((root / "docs/fontes_manifesto.json").read_text()):
    f = a.pasta / row["arquivo"]
    if not f.is_file():
        raise SystemExit(f"Arquivo ausente: {f.name}")
    h = hashlib.sha256()
    with f.open("rb") as fp:
        for chunk in iter(lambda: fp.read(1024 * 1024), b""):
            h.update(chunk)
    if f.stat().st_size != row["bytes"] or h.hexdigest() != row["sha256"]:
        raise SystemExit(f"Conteúdo divergente: {f.name}")
    print("OK", f.name)
