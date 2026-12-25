"""Cuts the Chinese, Japanese, Korean and Thai fonts down to the characters the game uses.

Run after changing data/i18n/strings.csv (needs: pip install fonttools; npm on the path):
    python3 tools/fonts/subset.py <empty work dir>
The full fonts come from the @expo-google-fonts npm packages; all are under the SIL Open Font License.
"""
import csv
import pathlib
import subprocess
import sys

from fontTools import subset

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/fonts/intl"
# language: {face: (package, file)}
FONTS = {
    "zh": {"soft": ("noto-sans-sc@0.4.4", "500Medium/NotoSansSC_500Medium"),
           "body": ("noto-sans-sc@0.4.4", "700Bold/NotoSansSC_700Bold"),
           "title": ("zcool-kuaile@0.4.2", "400Regular/ZCOOLKuaiLe_400Regular")},
    "ja": {"soft": ("m-plus-rounded-1c@0.4.4", "500Medium/MPLUSRounded1c_500Medium"),
           "body": ("m-plus-rounded-1c@0.4.4", "700Bold/MPLUSRounded1c_700Bold"),
           "title": ("m-plus-rounded-1c@0.4.4", "900Black/MPLUSRounded1c_900Black")},
    "ko": {"soft": ("noto-sans-kr@0.4.4", "500Medium/NotoSansKR_500Medium"),
           "body": ("noto-sans-kr@0.4.4", "700Bold/NotoSansKR_700Bold"),
           "title": ("jua@0.4.1", "400Regular/Jua_400Regular")},
    "th": {"soft": ("mitr@0.4.1", "400Regular/Mitr_400Regular"),
           "body": ("mitr@0.4.1", "500Medium/Mitr_500Medium"),
           "title": ("mitr@0.4.1", "700Bold/Mitr_700Bold")},
}


def fetch(package, work):
    folder = work / package.replace("@", "-")
    if not folder.exists():
        name = subprocess.run(["npm", "pack", "--silent", "@expo-google-fonts/" + package], cwd=work, check=True,
                              capture_output=True, text=True).stdout.strip().splitlines()[-1]
        folder.mkdir()
        subprocess.run(["tar", "xzf", str(work / name), "-C", str(folder)], check=True)
    return folder / "package"


def main():
    work = pathlib.Path(sys.argv[1]).resolve()
    work.mkdir(parents=True, exist_ok=True)
    OUT.mkdir(parents=True, exist_ok=True)
    rows = list(csv.DictReader(open(ROOT / "data/i18n/strings.csv", encoding="utf8")))
    for lang, faces in FONTS.items():
        text = "".join(sorted({c for row in rows for c in row[lang]} - {"\n"}))
        if lang == "th":
            text += "".join(map(chr, range(0x0E01, 0x0E5C)))
        for face, (package, name) in faces.items():
            options = subset.Options(layout_features=["*"], name_IDs=["*"], notdef_outline=True)
            font = subset.load_font(str(fetch(package, work) / (name + ".ttf")), options)
            cutter = subset.Subsetter(options)
            cutter.populate(text=text)
            cutter.subset(font)
            missing = {c for c in text if ord(c) not in font.getBestCmap()}
            subset.save_font(font, str(OUT / f"{lang}_{face}.ttf"), options)
            print(lang, face, len(text), "missing:", "".join(sorted(c for c in missing if ord(c) > 127)))
        for package in {p for p, _ in faces.values()}:
            licence = (fetch(package, work) / "LICENSE_FONT").read_text(encoding="utf8")
            (OUT / f"OFL-{package.split('@')[0]}.txt").write_text(licence, encoding="utf8")


if __name__ == "__main__":
    main()
