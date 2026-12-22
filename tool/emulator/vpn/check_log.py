#!/usr/bin/env python3
"""No key of this run may be in the log of the device, and the app never hangs.

    check_log.py <logcat file> <file with one base64 key per line>

Names where one was found, never the key itself.
"""
import base64
import re
import sys

log = open(sys.argv[1], errors='replace').read().splitlines()
keys = [k for k in open(sys.argv[2]).read().split() if k]
assert len(keys) >= 3 and len(log) > 100, f'nothing to check: {len(keys)} keys, {len(log)} lines'
# As text and in the hexadecimal form WireGuard uses inside; a part is enough.
forms = [f for k in keys for f in (k[:20], base64.b64decode(k).hex()[:20])]
found = [line for line in log if any(f.lower() in line.lower() for f in forms)]
named = [line for line in log if re.search(r'private_?key|preshared_?key', line, re.I)]


def redacted(line):
    return re.sub(r'[A-Za-z0-9+/=]{40,}', '<…>', line)[:200]


for line in sorted({re.sub(r'^[\d\- :.]+', '', redacted(x)) for x in named})[:10]:
    print(f'mentions keys: {line}')
for line in found[:10]:
    print(f'::error::A key is in the log of the device: {redacted(line)}')
print(f'{len(log)} lines checked for {len(keys)} keys: {len(found)} found')
hung = [line for line in log if 'ANR in dev.gatget.node' in line]
for line in hung:
    print(f'::error::{line[:200]}')
sys.exit(1 if found or hung else 0)
