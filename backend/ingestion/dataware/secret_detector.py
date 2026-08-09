"""Conservative secret detection used before any source is read into a snapshot."""
from __future__ import annotations

import re


_SECRET_PATTERNS = (
    re.compile(r"(?i)(?:password|passwd|pwd)\s*[:=]\s*['\"]?[^\s'\"${}]{4,}"),
    re.compile(r"(?i)(?:secret|token|api[_-]?key)\s*[:=]\s*['\"]?[^\s'\"${}]{8,}"),
    re.compile(r"-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----"),
)


def contains_suspected_secret(text: str) -> bool:
    """Return True for concrete-looking credentials, but not env placeholders."""
    scrubbed = re.sub(r"\$\{[^}]+\}", "", text)
    return any(pattern.search(scrubbed) for pattern in _SECRET_PATTERNS)
