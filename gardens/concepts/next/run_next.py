#!/usr/bin/env python3
"""run_next.py -- run a concept script against the NEXT copy of the model.

    python gardens/concepts/next/run_next.py TARGET.py [args...]

Puts gardens/concepts/next first on sys.path, then gardens/concepts, so that "import spiral2_model"
finds the copy in next/ while the kit modules (cam, gk3d, gkflora, ...) are still found. TARGET may be
a bare file name (looked up in next/, then in concepts/) or a path. Runs it with runpy as __main__.
"""
import os
import runpy
import sys

HERE = os.path.dirname(os.path.abspath(__file__)).replace("\\", "/")
CONCEPTS = os.path.dirname(HERE)


class _NextFinder:
    """Resolve "spiral2_model" to next/spiral2_model.py, always."""

    def find_spec(self, name, path=None, target=None):
        if name != "spiral2_model":
            return None
        import importlib.util
        return importlib.util.spec_from_file_location(name, os.path.join(HERE, "spiral2_model.py"))


def main():
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(2)
    target = sys.argv[1]
    if not os.path.exists(target):
        for d in (HERE, CONCEPTS):
            p = os.path.join(d, target)
            if os.path.exists(p):
                target = p
                break
    target = os.path.abspath(target)
    # the scripts insert concepts/ at sys.path[0] themselves, which would put the live model ahead
    # of the copy again; a meta-path finder pins "spiral2_model" to the copy in next/ whatever the
    # path order is (import stays lazy, so a script can still set SPIRAL2_PRESET before importing).
    for p in (CONCEPTS, HERE):
        while p in sys.path:
            sys.path.remove(p)
    sys.path.insert(0, CONCEPTS)
    sys.path.insert(0, HERE)
    sys.meta_path.insert(0, _NextFinder())
    sys.argv = [target] + sys.argv[2:]
    runpy.run_path(target, run_name="__main__")


if __name__ == "__main__":
    main()
