"""Tiny artificial import fixtures for the Swift tests."""
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED, ZIP_STORED

folder = Path(".build/fixtures")
folder.mkdir(parents=True, exist_ok=True)
score = """<?xml version="1.0"?>
<score-partwise version="4.0"><work><work-title>Import test</work-title></work>
<part id="P1"><measure number="1">
<attributes><divisions>4</divisions><time><beats>4</beats><beat-type>4</beat-type></time></attributes>
<direction><sound tempo="83"/></direction>
<note><pitch><step>C</step><octave>4</octave></pitch><duration>4</duration><staff>1</staff><notations><technical><fingering>1</fingering></technical></notations></note>
<note><chord/><pitch><step>E</step><alter>-1</alter><octave>4</octave></pitch><duration>4</duration></note>
<note><rest/><duration>4</duration></note>
<note><pitch><step>G</step><octave>4</octave></pitch><duration>8</duration><tie type="start"/></note>
<backup><duration>16</duration></backup>
<note><pitch><step>C</step><octave>3</octave></pitch><duration>16</duration><staff>2</staff></note>
</measure><measure number="2">
<note><pitch><step>G</step><octave>4</octave></pitch><duration>4</duration><tie type="stop"/></note>
<note><pitch><step>A</step><octave>4</octave></pitch><duration>4</duration></note>
</measure></part></score-partwise>"""
manifest = """<container xmlns="urn:oasis:names:tc:opendocument:xmlns:container"><rootfiles><rootfile full-path="scores/lesson.musicxml"/></rootfiles></container>"""
(folder / "score.musicxml").write_text(score)
for method, name in [(ZIP_STORED, "store"), (ZIP_DEFLATED, "deflate")]:
    with ZipFile(folder / (name + ".mxl"), "w", compression=method) as archive:
        archive.writestr("META-INF/container.xml", manifest)
        archive.writestr("scores/lesson.musicxml", score)
(folder / "corrupt.mxl").write_bytes((folder / "store.mxl").read_bytes().replace(b"Import test", b"Test failed"))
track = bytes.fromhex("00 ff 51 03 07 a1 20 00 ff 58 04 03 02 18 08 00 ff 2f 00")
notes = bytes.fromhex("00 90 3c 64 00 40 64 83 60 3c 00 00 40 00 00 99 24 7f 00 90 43 7f 81 70 80 43 00 00 ff 2f 00")
def chunk(content):
    return b"MTrk" + len(content).to_bytes(4,"big") + content
(folder / "fixture.mid").write_bytes(b"MThd" + bytes.fromhex("00 00 00 06 00 01 00 02 01 e0") + chunk(track) + chunk(notes))
(folder / "solo.mid").write_bytes(b"MThd" + bytes.fromhex("00 00 00 06 00 00 00 01 01 e0") + chunk(notes))

other = bytes.fromhex("00 ff 03 04 42 61 73 73 00 91 30 7f 83 60 81 30 00 00 ff 2f 00")
(folder / "parts.mid").write_bytes(b"MThd" + bytes.fromhex("00 00 00 06 00 01 00 03 01 e0") + chunk(track) + chunk(notes) + chunk(other))
