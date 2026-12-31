#!/usr/bin/env python3
"""Met à jour public/index.html à partir du prototype (artefact Claude) : python3 tools/importer.py prototype.html"""
import sys, pathlib
src = pathlib.Path(sys.argv[1]).read_text(encoding="utf-8")
tags = '<script src="config.js"></script>\n<script src="vendor/supabase.js"></script>\n<script src="backend.js"></script>\n'
assert "bootOnline" in src and "backend.js\"" not in src, "ce fichier n'est pas le prototype"
head, sep, tail = src.rpartition("</body>")
out = pathlib.Path(__file__).parent.parent / "public" / "index.html"
out.write_text(head + tags + sep + tail, encoding="utf-8")
print("Écrit :", out, len(src) // 1024, "Ko")
