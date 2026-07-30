# Blaster patch modules

Product landings currently live in `scripts/patch_blaster_*.py` and large
heredocs inside `scripts/run_blaster_manifest.sh`.

Migration target: move embedded Python out of the shell into importable modules
here. First slice: document ownership; runners still call the existing
`patch_blaster_*.py` entry points (no behavior change).
