#!/usr/bin/env python3
"""Genera App/Sources/BibliaWidgets/Resources/verses-of-day.json con una lista curada de
versículos conocidos, con el texto tomado de bible.sqlite (BLM, español moderno, dominio público;
RV1909 como respaldo). El widget «Versículo del día» elige uno por día del año."""
import json
import sqlite3
import sys
from pathlib import Path

# (libro 1-66, capítulo, versículo). Lista curada de pasajes muy conocidos.
REFS = [
    (43, 3, 16), (19, 23, 1), (20, 3, 5), (20, 3, 6), (50, 4, 13), (45, 8, 28),
    (24, 29, 11), (23, 41, 10), (6, 1, 9), (19, 46, 1), (40, 11, 28), (40, 6, 33),
    (50, 4, 6), (50, 4, 7), (48, 2, 20), (45, 12, 2), (46, 13, 4), (46, 13, 13),
    (23, 40, 31), (19, 119, 105), (20, 16, 3), (40, 5, 16), (43, 14, 6), (43, 15, 5),
    (44, 1, 8), (45, 6, 23), (45, 5, 8), (45, 10, 9), (49, 2, 8), (49, 2, 10),
    (55, 1, 7), (58, 11, 1), (58, 12, 2), (59, 1, 2), (59, 1, 5), (60, 5, 7),
    (62, 1, 9), (62, 4, 8), (62, 4, 19), (66, 3, 20), (19, 27, 1), (19, 37, 4),
    (19, 91, 1), (19, 91, 2), (19, 121, 1), (19, 121, 2), (19, 139, 14), (20, 18, 10),
    (20, 22, 6), (21, 3, 1), (23, 26, 3), (23, 53, 5), (23, 55, 8), (24, 33, 3),
    (25, 3, 22), (25, 3, 23), (33, 6, 8), (36, 3, 17), (40, 28, 19), (40, 28, 20),
    (41, 10, 27), (42, 1, 37), (43, 1, 1), (43, 8, 12), (43, 10, 10), (43, 13, 34),
    (43, 16, 33), (45, 15, 13), (46, 10, 13), (47, 5, 17), (47, 12, 9), (48, 5, 22),
    (48, 5, 23), (49, 3, 20), (49, 6, 10), (50, 1, 6), (50, 4, 19), (51, 3, 23),
    (52, 5, 16), (52, 5, 17), (52, 5, 18), (55, 3, 16), (58, 4, 12), (58, 13, 8),
    (59, 4, 7), (59, 4, 8), (60, 2, 9), (62, 5, 14), (66, 21, 4), (19, 118, 24),
    (5, 31, 6), (19, 34, 8), (19, 103, 2), (20, 17, 17), (40, 7, 7),
]


def main() -> int:
    db_path = sys.argv[1] if len(sys.argv) > 1 else "App/Resources/bible.sqlite"
    out_path = sys.argv[2] if len(sys.argv) > 2 else "App/Sources/BibliaWidgets/Resources/verses-of-day.json"
    con = sqlite3.connect(f"file:{db_path}?mode=ro", uri=True)
    cur = con.cursor()

    names = {b: n for b, n in cur.execute("SELECT book, name FROM book_names WHERE language='es'")}

    out = []
    missing = []
    for (book, chap, verse) in REFS:
        text = None
        for tid in ("BLM", "RV1909"):
            row = cur.execute(
                "SELECT text FROM verses WHERE translation_id=? AND book=? AND chapter=? AND verse=?",
                (tid, book, chap, verse)).fetchone()
            if row and row[0].strip():
                text = row[0].strip()
                break
        if text is None:
            missing.append((book, chap, verse))
            continue
        name = names.get(book, f"Libro {book}")
        out.append({
            "ref": f"{name} {chap}:{verse}",
            "book": book, "chapter": chap, "verse": verse,
            "text": text,
        })

    Path(out_path).parent.mkdir(parents=True, exist_ok=True)
    with open(out_path, "w", encoding="utf-8") as f:
        json.dump(out, f, ensure_ascii=False, indent=1)
    print(f"Escritos {len(out)} versículos en {out_path}")
    if missing:
        print("FALTAN (ni BLM ni RV1909):", missing)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
