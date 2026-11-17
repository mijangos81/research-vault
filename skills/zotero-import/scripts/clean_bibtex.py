#!/usr/bin/env python3
"""
Clean raw BibTeX from CrossRef DOI content-negotiation into Zotero-friendly form.

Reads BibTeX on stdin, writes cleaned BibTeX to stdout.

Transformations:
- <i>X</i> -> \\textit{X}      (preserve italics for taxon names etc.)
- strip any other HTML tags
- collapse runs of whitespace to single space
- en-dash in page ranges -> double hyphen (BibTeX convention)
- pretty-print field boundaries onto separate lines
"""

import re
import sys


def clean(s: str) -> str:
    # Italics: <i>...</i> -> \textit{...}
    s = re.sub(r"<i>([^<]+)</i>", r"\\textit{\1}", s)
    # Strip any remaining HTML/XML tags
    s = re.sub(r"<[^>]+>", "", s)
    # Collapse runs of spaces/tabs (preserve newlines)
    s = re.sub(r"[ \t]+", " ", s)
    # En-dash -> double hyphen in page ranges
    s = s.replace("–", "--")
    # Strip leading/trailing whitespace
    s = s.strip()
    # Put each top-level field on its own indented line
    s = re.sub(r"},\s*", "},\n  ", s)
    s = s.replace("@article{", "@article{\n  ", 1)
    s = s.replace("@inproceedings{", "@inproceedings{\n  ", 1)
    s = s.replace("@book{", "@book{\n  ", 1)
    s = s.replace("@incollection{", "@incollection{\n  ", 1)
    s = s.replace("@misc{", "@misc{\n  ", 1)
    return s


if __name__ == "__main__":
    sys.stdout.write(clean(sys.stdin.read()) + "\n")
