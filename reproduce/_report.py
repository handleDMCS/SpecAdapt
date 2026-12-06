"""Shared output of the check scripts: one line per check, exit code 1 if a required item is missing."""

import sys


class Report:
    def __init__(self, title):
        for stream in (sys.stdout, sys.stderr):
            if hasattr(stream, "reconfigure"):
                stream.reconfigure(encoding="utf-8", errors="backslashreplace")
        self.failed = 0
        self.optional = 0
        print(title)

    def section(self, name):
        print(f"\n{name}")

    def ok(self, what, detail=""):
        print(f"  [ok]      {what}" + (f": {detail}" if detail else ""))

    def missing(self, what, fix):
        """A required item. The script exits with code 1."""
        self.failed += 1
        print(f"  [MISSING] {what}\n            -> {fix}")

    def later(self, what, fix):
        """An item that only a later step or another route needs."""
        self.optional += 1
        print(f"  [later]   {what}\n            -> {fix}")

    def note(self, text):
        print(f"  [note]    {text}")

    def finish(self):
        print()
        if self.failed:
            print(f"{self.failed} required item(s) missing.")
            return 1
        print("Nothing required is missing." + (f" {self.optional} item(s) are for later steps." if self.optional else ""))
        return 0
