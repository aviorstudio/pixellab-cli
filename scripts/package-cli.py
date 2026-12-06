"""Verify the candidate's actual native executable before Akros archives it."""

import platform
import sys
from pathlib import Path

from native_linkage import verify_linkage


binary, target = sys.argv[1:]
arch, _, platform_target = target.partition('-')
expected_arches = {
    'x86_64': {'x86_64', 'amd64'},
    'aarch64': {'aarch64', 'arm64'},
}
systems = {
    'unknown-linux-musl': 'Linux',
    'apple-darwin': 'Darwin',
    'pc-windows-msvc': 'Windows',
}
system = systems[platform_target]
if platform.system() != system or platform.machine().lower() not in expected_arches[arch]:
    raise ValueError('The release executable must be tested on its declared native platform')
verify_linkage(Path(binary), system)
