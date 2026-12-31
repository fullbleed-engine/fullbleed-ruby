"""Build native gems from verified Fullbleed Print archives. Maintainers only."""
import argparse
import hashlib
import io
import json
import os
import shutil
import subprocess
import tarfile
import tempfile
import urllib.request
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LOCK = json.loads((ROOT / "script/renderer.json").read_bytes())
VERSION = LOCK["version"]
ORIGIN = "https://github.com/fullbleed-engine/fullbleed-official/releases/download"
OUTPUT = ROOT / "pkg"


def check(data, expected, label):
    if hashlib.sha256(data).hexdigest() != expected:
        raise ValueError(f"SHA-256 mismatch for {label}")


def build(platform, cache):
    record = LOCK["platforms"][platform]
    archive = record["archive"]
    if cache:
        data = (cache / archive).read_bytes()
    else:
        with urllib.request.urlopen(f"{ORIGIN}/fullbleed-print-v{VERSION}/{archive}", timeout=60) as r:
            data = r.read()
    check(data, record["sha256"], archive)

    with tempfile.TemporaryDirectory() as tmp:
        dest = Path(tmp)
        for path in ["fullbleed-pdf.gemspec", "README.md", "LICENSE"]:
            shutil.copyfile(ROOT / path, dest / path)
        shutil.copytree(ROOT / "lib", dest / "lib")
        vendor = dest / "vendor"
        vendor.mkdir()
        windows = archive.endswith(".zip")
        exe = "fullbleed-print.exe" if windows else "fullbleed-print"
        prefix = archive.removesuffix(".zip" if windows else ".tar.gz")
        buf = io.BytesIO(data)
        with (zipfile.ZipFile(buf) if windows else tarfile.open(fileobj=buf, mode="r:gz")) as src:
            for filename in [exe, "LICENSE", "THIRD_PARTY_LICENSES.md"]:
                path = f"{prefix}/{filename}"
                raw = src.read(path) if windows else src.extractfile(path).read()
                if filename == exe:
                    check(raw, record["executable"], filename)
                (vendor / filename).write_bytes(raw)
        (vendor / exe).chmod(0o755)
        env = {**os.environ, "FULLBLEED_GEM_PLATFORM": platform}
        subprocess.run(
            ["ruby", "-rrubygems/gem_runner", "-e", "Gem::GemRunner.new.run(ARGV)",
             "--", "build", "fullbleed-pdf.gemspec", "--strict"], cwd=dest, check=True, env=env
        )
        package, = dest.glob("*.gem")
        if not package.name.endswith(f"-{platform}.gem"):
            raise ValueError(package.name)
        OUTPUT.mkdir(exist_ok=True)
        shutil.copyfile(package, OUTPUT / package.name)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--cache", type=Path, help="Directory of original release archives")
    parser.add_argument("--platform", choices=LOCK["platforms"])
    args = parser.parse_args()
    targets = [args.platform] if args.platform else LOCK["platforms"]
    for target in targets:
        build(target, args.cache)
