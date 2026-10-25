"""Minimal dependency-free PDF writer for seeding hospital policy documents."""
import zlib


def _escape(text: str) -> str:
    return text.replace("\\", r"\\").replace("(", r"\(").replace(")", r"\)")


def make_pdf(pages: list) -> bytes:
    """pages: list of pages, each a list of text lines. Returns valid PDF bytes."""
    objects = []  # each entry: bytes or str

    def add(obj) -> int:
        objects.append(obj)
        return len(objects)

    font_id = add("<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>")

    page_obj_ids = []
    for lines in pages:
        stream_parts = ["BT /F1 11 Tf 72 760 Td 16 TL"]
        for line in lines:
            stream_parts.append(f"({_escape(line)}) Tj T*")
        stream_parts.append("ET")
        compressed = zlib.compress("\n".join(stream_parts).encode("latin-1", "replace"))
        stream_obj = (b"<< /Length " + str(len(compressed)).encode()
                      + b" /Filter /FlateDecode >>\nstream\n" + compressed + b"\nendstream")
        content_id = add(stream_obj)
        # {PAGES} placeholder is replaced after the Pages object is added
        page_id = add(f"<< /Type /Page /Parent {{PAGES}} 0 R /MediaBox [0 0 612 792] "
                      f"/Resources << /Font << /F1 {font_id} 0 R >> >> /Contents {content_id} 0 R >>")
        page_obj_ids.append(page_id)

    kids = " ".join(f"{pid} 0 R" for pid in page_obj_ids)
    pages_id = add(f"<< /Type /Pages /Kids [{kids}] /Count {len(page_obj_ids)} >>")
    catalog_id = add(f"<< /Type /Catalog /Pages {pages_id} 0 R >>")

    for page_id in page_obj_ids:
        objects[page_id - 1] = objects[page_id - 1].replace("{PAGES}", str(pages_id))

    out = bytearray(b"%PDF-1.4\n")
    offsets = []
    for i, obj in enumerate(objects, start=1):
        offsets.append(len(out))
        out += f"{i} 0 obj\n".encode()
        out += obj if isinstance(obj, bytes) else obj.encode("latin-1", "replace")
        out += b"\nendobj\n"
    xref_pos = len(out)
    out += f"xref\n0 {len(objects) + 1}\n".encode()
    out += b"0000000000 65535 f \n"
    for offset in offsets:
        out += f"{offset:010d} 00000 n \n".encode()
    out += (f"trailer\n<< /Size {len(objects) + 1} /Root {catalog_id} 0 R >>\n"
            f"startxref\n{xref_pos}\n%%EOF").encode()
    return bytes(out)
