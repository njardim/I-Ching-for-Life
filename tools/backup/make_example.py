"""Makes the example backup that Android and iOS must both read and write.

It follows docs/backup-format.md with other libraries than the app, so that the same mistake
cannot hide on both sides. Everything is fixed, so the result is always the same bytes.

    pip install cryptography
    python3 tools/backup/make_example.py
"""

import hashlib
import json
import unicodedata
from pathlib import Path

from cryptography.hazmat.primitives.ciphers.aead import AESGCM

HERE = Path(__file__).parent
# With letters that a keyboard may write in two ways.
PASSPHRASE = "a montanha não tem pressa"
# Fewer than in a real file, so that a slow test phone ends in time.
ITERATIONS = 20_000
SALT = bytes(range(16))
NONCE = bytes(range(100, 112))

CONTENT = {
    "readings": [
        {
            "id": "00112233445566778899aabbccddeeff",
            "day": "2026-12-27",
            "made_at": 1798394400000,
            "utc_offset": 0,
            "number": 2,
            "coins": "virtual",
            "lines": "787697",
            "question": "O que devo ver no meu trabalho?",
            "notes": "Esperar também é um passo. 漸",
            "content_version": "0.4.0",
            "language": "pt-PT",
            "changed_at": 1798394460000,
            "tags": ["career"],
            "texts": [0],
        }
    ],
    "texts": [{"language": "pt-PT", "name": "example", "body": "{}"}],
}


def main() -> None:
    content = json.dumps(CONTENT, ensure_ascii=False, separators=(",", ":")).encode()
    header = b"IChingB" + bytes([1]) + ITERATIONS.to_bytes(4, "big") + SALT + NONCE
    letters = unicodedata.normalize("NFC", PASSPHRASE).encode()
    key = hashlib.pbkdf2_hmac("sha256", letters, SALT, ITERATIONS, 32)
    (HERE / "example.iching").write_bytes(header + AESGCM(key).encrypt(NONCE, content, header))
    (HERE / "example.json").write_bytes(content)


if __name__ == "__main__":
    main()
