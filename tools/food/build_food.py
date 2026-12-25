"""Generate all food .glb files.  Usage: python3 tools/food/build_food.py [name-substring ...]"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import geo  # noqa: E402
import models  # noqa: E402

OUT = os.path.join(HERE, "..", "..", "assets", "models", "food")


def main():
    jobs = dict(models.ITEMS)
    try:
        import dishes
        jobs.update(dishes.PIECES)
    except ModuleNotFoundError:
        pass
    import xv_bowls
    jobs.update(xv_bowls.PIECES)
    import xv_plates
    jobs.update(xv_plates.PIECES)
    os.makedirs(OUT, exist_ok=True)
    wanted = sys.argv[1:]
    for name, fn in jobs.items():
        if wanted and not any(w in name for w in wanted):
            continue
        me = fn()
        soft = name.startswith(("v_", "fill_", "cup_", "roll_bun")) or name.startswith(("bun_whole_c", "banh_pho_whole_c", "soi_mi_whole_c", "hu_tieu_kho", "gia_"))
        ao = 0.16 if "noodle" in name else 0.22 if soft else 0.42
        geo.export(me, os.path.join(OUT, name + ".glb"), ao=getattr(me, "ao", ao))
        print(f"{name:28s} tris={me.tris()}")


if __name__ == "__main__":
    main()
