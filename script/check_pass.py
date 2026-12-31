"""Check the one-page ERB example against the reviewed preview."""
from pathlib import Path

import pypdfium2 as pdfium
from PIL import Image, ImageChops
from pypdf import PdfReader

pdf = Path("pass.pdf")
reader = PdfReader(pdf)
assert len(reader.pages) == 1
page = reader.pages[0]
assert abs(float(page.mediabox.width) - 419.528) < 0.01
assert abs(float(page.mediabox.height) - 595.276) < 0.01
text = "".join(page.extract_text().split())
for value in ["Winterskywalk", "Rowan&Ellis", "Orion", "Telescopetour", "MO-2718"]:
    assert value in text, value

with pdfium.PdfDocument(pdf) as document:
    bitmap = document[0].render(scale=1.5).to_pil().convert("RGB")
    with Image.open("examples/pass.png") as reference:
        assert bitmap.size == reference.size
        assert ImageChops.difference(bitmap, reference.convert("RGB")).getbbox() is None
print("Verified one A5 page, guest and schedule, reference number and preview pixels")
