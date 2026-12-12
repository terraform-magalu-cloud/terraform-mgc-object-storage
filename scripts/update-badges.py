#!/usr/bin/env python3
"""Update Terraform and MGC provider version badges in docs/.header.md from version.tf."""

import pathlib
import re
import urllib.parse

ROOT = pathlib.Path(__file__).resolve().parent.parent
VERSION_TF = ROOT / "version.tf"
HEADER_MD = ROOT / "docs" / ".header.md"


def main() -> None:
    version_text = VERSION_TF.read_text(encoding="utf-8")

    tf_match = re.search(r'required_version\s*=\s*"([^"]+)"', version_text)
    mgc_match = re.search(
        r'mgc\s*=\s*\{[^}]*version\s*=\s*"([^"]+)"', version_text, re.DOTALL
    )

    if not tf_match or not mgc_match:
        raise SystemExit("Could not parse required_version or mgc version from version.tf")

    tf_ver = urllib.parse.quote(tf_match.group(1), safe="")
    mgc_ver = urllib.parse.quote(mgc_match.group(1), safe="")

    header_text = HEADER_MD.read_text(encoding="utf-8")
    header_text = re.sub(
        r"(https://img\.shields\.io/badge/Terraform-)[^-]+(-623CE4\.svg)",
        rf"\g<1>{tf_ver}\g<2>",
        header_text,
    )
    header_text = re.sub(
        r"(https://img\.shields\.io/badge/MGC%20Provider-)[^-]+(-0086FF\.svg)",
        rf"\g<1>{mgc_ver}\g<2>",
        header_text,
    )
    HEADER_MD.write_text(header_text, encoding="utf-8")
    print(f"Updated badges: Terraform={tf_match.group(1)}, MGC={mgc_match.group(1)}")


if __name__ == "__main__":
    main()
