"""Makes the offline dictionary from Open English WordNet.

python -I tool/dictionary.py english-wordnet-2026-json.zip

Writes 256 small files to assets/dictionary/en, so that the app only reads the one
that holds a word. Each is a compressed JSON map from a word in small letters to:
  {"e": [{"w": word, "p": part of speech, "s": sound, "m": [[meaning, example...]]}],
   "f": [words of which this is an irregular form]}
"""

import gzip
import json
import pathlib
import re
import sys
import zipfile

SHARDS = 256
out = pathlib.Path(__file__).resolve().parents[1] / "assets/dictionary/en"


def shard(word):
    """FNV-1a, as in lib/features/dictionary/dictionary.dart."""
    h = 0x811C9DC5
    for byte in word.encode():
        h = ((h ^ byte) * 0x01000193) & 0xFFFFFFFF
    return h % SHARDS


def sound(pronunciations):
    # Without a variety it holds for all English.
    for variety in ("US", None, "GB"):
        for p in pronunciations:
            if p.get("variety") == variety:
                return p["value"]
    return pronunciations[0]["value"] if pronunciations else None


entries, synsets = {}, {}
with zipfile.ZipFile(sys.argv[1]) as z:
    for name in z.namelist():
        file = name.rsplit("/", 1)[-1]
        if not file.endswith(".json") or file == "frames.json":
            continue
        data = json.loads(z.read(name))
        (entries if file.startswith("entries-") else synsets).update(data)

words = {}
count = 0
for word, parts in sorted(entries.items()):
    here = words.setdefault(word.lower(), {})
    for part, entry in parts.items():
        meanings = []
        for sense in entry["sense"]:
            synset = synsets[sense["synset"]]
            examples = [e if isinstance(e, str) else e["text"] for e in synset.get("example", [])]
            # Examples are shared by synonyms; keep the ones that use this word.
            stem = re.escape(word.lower()[: max(3, len(word) - 2)])
            examples = [e for e in examples if re.search(r"\b" + stem, e.lower())][:2]
            meanings.append([synset["definition"][0], *examples])
        item = {"w": word, "p": part[0].replace("s", "a"), "m": meanings}
        if s := sound(entry.get("pronunciation", [])):
            item["s"] = s
        here.setdefault("e", []).append(item)
        count += len(meanings)
        for form in entry.get("form", []):
            if form.lower() != word.lower():
                forms = words.setdefault(form.lower(), {}).setdefault("f", [])
                if word.lower() not in forms:
                    forms.append(word.lower())

files = [{} for _ in range(SHARDS)]
for word in sorted(words):
    if words[word]:
        files[shard(word)][word] = words[word]
out.mkdir(parents=True, exist_ok=True)
size = 0
for i, content in enumerate(files):
    text = json.dumps(content, ensure_ascii=False, separators=(",", ":")).encode()
    data = gzip.compress(text, 9, mtime=0)
    size += len(data)
    (out / f"{i:02x}.bin").write_bytes(data)
print(f"{len(words)} words, {count} meanings, {size / 1e6:.1f} MB")
