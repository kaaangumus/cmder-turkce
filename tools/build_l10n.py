#!/usr/bin/env python3
"""
Cmder / ConEmu Turkce dil dosyasi ureticisi.

Kaynak ConEmu.l10n dosyasini okur, translations/tr.json icindeki Turkce
metinleri "tr" dili olarak ekler ve ConEmu'nun bekledigi bicimde yazar.

ConEmu (CLngRc::LoadSection) her kaydi tersten okur ve su kurallari arar:
  * "en" alani ILK sirada olmali,
  * "id" alani EN SON sirada olmali,
  * dil alani ("tr") "id" alanindan once gelmeli.
Bu kurallardan biri bozulursa ConEmu dosyayi yuklemez ve arayuz Ingilizce kalir.

Kullanim:
  python tools/build_l10n.py                     # upstream'den indirip uretir
  python tools/build_l10n.py --source ConEmu.l10n --out ConEmu.l10n
"""

import argparse
import io
import json
import os
import sys
import urllib.request

UPSTREAM_URL = (
    "https://raw.githubusercontent.com/Maximus5/ConEmu/daily/Release/ConEmu/ConEmu.l10n"
)
SECTIONS = ("cmnhints", "mnuhints", "controls", "strings")
LANG_ID = "tr"
LANG_NAME = "T\u00fcrk\u00e7e"
REPO_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def read_source(path):
    if path:
        with open(path, "rb") as f:
            return json.loads(f.read().decode("utf-8-sig"))
    print("ConEmu.l10n indiriliyor: %s" % UPSTREAM_URL)
    with urllib.request.urlopen(UPSTREAM_URL, timeout=30) as r:
        return json.loads(r.read().decode("utf-8-sig"))


def load_translations(path):
    with open(path, "rb") as f:
        return json.loads(f.read().decode("utf-8"))


def ordered_entry(entry, translation):
    """en -> diger diller -> tr -> id siralamsi."""
    out = {}
    if "en" in entry:
        out["en"] = entry["en"]
    for key, value in entry.items():
        if key in ("en", LANG_ID, "id"):
            continue
        out[key] = value
    if translation is not None:
        out[LANG_ID] = translation
    if "id" in entry:
        out["id"] = entry["id"]
    for key, value in entry.items():
        if key not in out:
            out[key] = value
    return out


def validate(data):
    """ConEmu'nun okuma mantigini taklit eder. Hata listesi dondurur."""
    errors = []
    languages = data.get("languages", [])
    ids = [l.get("id") for l in languages]
    if LANG_ID not in ids:
        errors.append("dil listesinde %r yok" % LANG_ID)
    elif not languages[ids.index(LANG_ID)].get("name"):
        errors.append("%r dilinin adi bos" % LANG_ID)

    for section in SECTIONS:
        entries = data.get(section)
        if not isinstance(entries, dict):
            errors.append("%s: nesne degil" % section)
            continue
        for key, entry in entries.items():
            if not isinstance(entry, dict):
                errors.append("%s.%s: nesne degil" % (section, key))
                continue
            names = list(entry.keys())
            where = "%s.%s" % (section, key)
            if not names or names[0] != "en":
                errors.append("%s: 'en' ilk alan degil" % where)
            if not names or names[-1] != "id":
                errors.append("%s: 'id' son alan degil" % where)
            if not isinstance(entry.get("id"), int):
                errors.append("%s: 'id' sayi degil" % where)
            value = entry.get(LANG_ID)
            if value is not None and not (
                isinstance(value, str)
                or (isinstance(value, list) and all(isinstance(x, str) for x in value))
            ):
                errors.append("%s: 'tr' degeri metin veya metin dizisi degil" % where)
            if isinstance(value, str) and not value.strip():
                errors.append("%s: 'tr' degeri bos" % where)
    return errors


def main():
    parser = argparse.ArgumentParser(description="ConEmu.l10n Turkce surumunu uretir.")
    parser.add_argument("--source", help="Kaynak ConEmu.l10n (bos ise upstream indirilir)")
    parser.add_argument(
        "--translations",
        default=os.path.join(REPO_ROOT, "translations", "tr.json"),
        help="Turkce ceviri dosyasi",
    )
    parser.add_argument(
        "--out",
        default=os.path.join(REPO_ROOT, "ConEmu.l10n"),
        help="Uretilecek ConEmu.l10n",
    )
    parser.add_argument(
        "--check-only",
        action="store_true",
        help="Dosya yazmadan yalnizca dogrular",
    )
    args = parser.parse_args()

    data = read_source(args.source)
    translations = load_translations(args.translations)

    missing = []
    for section in SECTIONS:
        source_entries = data.get(section, {})
        section_translations = translations.get(section, {})
        for key, entry in source_entries.items():
            translation = section_translations.get(key)
            if translation is None:
                missing.append("%s.%s" % (section, key))
            data[section][key] = ordered_entry(entry, translation)

    ids = [l.get("id") for l in data.get("languages", [])]
    if LANG_ID in ids:
        data["languages"][ids.index(LANG_ID)]["name"] = LANG_NAME
    else:
        data["languages"].append({"id": LANG_ID, "name": LANG_NAME})

    errors = validate(data)
    total = sum(len(data[s]) for s in SECTIONS)
    translated = total - len(missing)
    print("anahtar: %d, cevrilmis: %d, eksik: %d" % (total, translated, len(missing)))
    if missing:
        print("eksik anahtarlar (Ingilizce gosterilir):")
        for key in missing[:20]:
            print("  -", key)
        if len(missing) > 20:
            print("  ... %d tane daha" % (len(missing) - 20))

    if errors:
        print("\nHATA: dil dosyasi gecersiz, ConEmu bunu yuklemez:", file=sys.stderr)
        for err in errors[:30]:
            print("  -", err, file=sys.stderr)
        return 1
    print("dogrulama: gecti (en ilk, tr ortada, id son)")

    if args.check_only:
        return 0

    with open(args.out, "w", encoding="utf-8-sig", newline="\n") as f:
        json.dump(data, f, ensure_ascii=False, indent=1)
    print("yazildi: %s (%d bayt)" % (args.out, os.path.getsize(args.out)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
