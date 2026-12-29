#!/usr/bin/env python3
"""Fetch Telegram CIDR list and write RouterOS-ready artifacts."""

from __future__ import annotations

import argparse
import ipaddress
import sys
import urllib.request
from pathlib import Path

OFFICIAL_URL = "https://core.telegram.org/resources/cidr.txt"
MIN_IPV4 = 5
MIN_IPV6 = 1


def fetch_text(url: str, timeout: int = 30) -> str:
    req = urllib.request.Request(url, headers={"User-Agent": "routeros-telegram-static-routes/1.0"})
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        return resp.read().decode("utf-8", errors="replace")


def parse_cidrs(text: str) -> tuple[list[str], list[str]]:
    ipv4: list[str] = []
    ipv6: list[str] = []
    seen: set[str] = set()
    for raw in text.splitlines():
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        try:
            net = ipaddress.ip_network(line, strict=False)
        except ValueError:
            continue
        cidr = str(net)
        if cidr in seen:
            continue
        seen.add(cidr)
        if net.version == 4:
            ipv4.append(cidr)
        else:
            ipv6.append(cidr)
    ipv4.sort(key=lambda c: ipaddress.ip_network(c))
    ipv6.sort(key=lambda c: ipaddress.ip_network(c))
    return ipv4, ipv6


def write_lines(path: Path, lines: list[str]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text("".join(f"{line}\n" for line in lines), encoding="utf-8", newline="\n")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--url", default=OFFICIAL_URL)
    parser.add_argument("--out-dir", default="dist")
    args = parser.parse_args()

    text = fetch_text(args.url)
    ipv4, ipv6 = parse_cidrs(text)
    if len(ipv4) < MIN_IPV4:
        print(f"refusing to write dist: only {len(ipv4)} IPv4 prefixes", file=sys.stderr)
        return 1
    if len(ipv6) < MIN_IPV6:
        print(f"refusing to write dist: only {len(ipv6)} IPv6 prefixes", file=sys.stderr)
        return 1

    out = Path(args.out_dir)
    write_lines(out / "telegram-cidr.txt", ipv4 + ipv6)
    write_lines(out / "telegram-ipv4.txt", ipv4)
    write_lines(out / "telegram-ipv6.txt", ipv6)
    print(f"wrote {len(ipv4)} IPv4 and {len(ipv6)} IPv6 prefixes to {out}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
