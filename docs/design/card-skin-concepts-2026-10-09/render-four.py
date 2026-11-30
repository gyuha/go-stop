from pathlib import Path
import runpy
# Compatibility entrypoint; renders the current three concepts.
runpy.run_path(str(Path(__file__).with_name("render.py")), run_name="__main__")
