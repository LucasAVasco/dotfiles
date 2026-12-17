#!/usr/bin/env python3
import base64
import mimetypes
import shutil
import sys
import urllib.parse
import urllib.request
from pathlib import Path

dest_dir = Path(sys.argv[1]) if len(sys.argv) > 1 else Path.cwd()

for line in sys.stdin:
    uri = line.strip()
    if not uri:
        continue

    parsed = urllib.parse.urlparse(uri)

    # Local file or folder (file://...)
    if parsed.scheme == "file":
        src = Path(urllib.parse.unquote(parsed.path))
        if src.is_dir():
            shutil.copytree(src, dest_dir / src.name, dirs_exist_ok=True)
        elif src.exists():
            shutil.copy2(src, dest_dir / src.name)

    # Web link or image from browser (http:// or https://)
    elif parsed.scheme in ("http", "https"):
        filename = (
            Path(urllib.parse.unquote(parsed.path)).name or "downloaded_file"
        )
        req = urllib.request.Request(
            uri, headers={"User-Agent": "Mozilla/5.0"}
        )
        with (
            urllib.request.urlopen(req) as resp,
            open(dest_dir / filename, "wb") as out,
        ):
            shutil.copyfileobj(resp, out)

    # Inline base64 image from browser (data:image/png;base64,...)
    elif parsed.scheme == "data" and ";base64," in uri:
        header, b64_data = uri.split(";base64,", 1)
        mime = header.split(":", 1)[1]
        ext = mimetypes.guess_extension(mime) or ".bin"
        (dest_dir / f"dropped_image{ext}").write_bytes(
            base64.b64decode(b64_data)
        )
