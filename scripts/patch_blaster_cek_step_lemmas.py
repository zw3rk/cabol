#!/usr/bin/env python3
from pathlib import Path
import argparse, sys
MARKER = "cabol_step_return_right_app_builtin_argv_more"
def main():
    ap=argparse.ArgumentParser(); ap.add_argument("packages_root", type=Path)
    args=ap.parse_args()
    cek=args.packages_root/"PlutusCore/PlutusCore/UPLC/CekMachine.lean"
    if not cek.is_file():
        print(f"error: missing {cek}", file=sys.stderr); sys.exit(1)
    t=cek.read_text()
    if MARKER in t:
        print(f"already: {cek}"); return
    frag=Path(__file__).with_name("cabol_cek_step_lemmas.lean.fragment").read_text()
    end="end PlutusCore.UPLC.CekMachine"
    if end not in t:
        print("error: no end", file=sys.stderr); sys.exit(1)
    cek.write_text(t.replace(end, frag+"\n"+end, 1))
    print(f"patched {cek}")
if __name__=="__main__": main()
