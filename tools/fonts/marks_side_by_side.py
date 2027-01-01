"""Sets two marks under one letter side by side.

The fonts as published put the meteg on top of the vowel, in some on every
letter and in some only on the narrow ones, so that a segol or a patah with a
meteg looks like a qamats. The hiriq of Yerushalaim falls on its patah in the
same way. This adds the missing rule to a font: the first mark moves a little
to the right, and the next one stands on its left.

    python tools/fonts/marks_side_by_side.py published.ttf assets/fonts/x.ttf

Used for all the prayer fonts of the app. Cardo places the meteg well by
itself: its Regular gets the word "hiriq" at the end, its Bold needs nothing.

Needs fonttools. Run it once on a font as published; it refuses to run twice.
"""

import sys

from fontTools.otlLib import builder
from fontTools.ttLib import TTFont
from fontTools.ttLib.tables import otTables

NOTE = "; marks side by side (Siddur Am Israel)"

VOWELS = [*range(0x05B0, 0x05B9), 0x05BB, 0x05C7]
METEG = 0x05BD
HIRIQ = 0x05B4
# Under the letter, between it and the next one.
TEAMIM = [0x0591, 0x0596, 0x059B, *range(0x05A3, 0x05A8), 0x05AA]

# Of the size of the letters.
GAP = 0.045


def set_marks_side_by_side(font, next_marks):
    names = font.getBestCmap()
    glyphs = font["glyf"]
    ids = font.getReverseGlyphMap()
    gpos = font["GPOS"].table
    gap = round(GAP * font["head"].unitsPerEm)

    def named(characters):
        return [names[c] for c in characters if c in names]

    def add(lookup):
        gpos.LookupList.Lookup.append(lookup)
        gpos.LookupList.LookupCount += 1
        return gpos.LookupList.LookupCount - 1

    vowels = named(VOWELS)
    followers = named(next_marks)
    widths = {g: glyphs[g].xMax - glyphs[g].xMin for g in followers}

    # The first mark makes room on its left for half of the next one.
    added = []
    for width in sorted(set(widths.values())):
        move = builder.buildValue({"XPlacement": round((width + gap) / 2)})
        moved = add(
            builder.buildLookup(
                builder.buildSinglePos({v: move for v in vowels}, ids)
            )
        )
        rule = otTables.ChainContextPos()
        rule.Format = 3
        rule.BacktrackGlyphCount = 0
        rule.BacktrackCoverage = []
        rule.InputGlyphCount = 1
        rule.InputCoverage = [builder.buildCoverage(vowels, ids)]
        rule.LookAheadGlyphCount = 1
        rule.LookAheadCoverage = [
            builder.buildCoverage([g for g in followers if widths[g] == width], ids)
        ]
        record = otTables.PosLookupRecord()
        record.SequenceIndex = 0
        record.LookupListIndex = moved
        rule.PosCount = 1
        rule.PosLookupRecord = [record]
        added.append(add(builder.buildLookup([rule])))

    # The next one hangs on the left of the mark before it.
    before = [*vowels, *named([METEG])]
    sides = builder.buildMarkBasePosSubtable(
        {g: (0, builder.buildAnchor(glyphs[g].xMax, 0)) for g in followers},
        {g: {0: builder.buildAnchor(glyphs[g].xMin - gap, 0)} for g in before},
        ids,
    )
    hang = otTables.MarkMarkPos()
    hang.Format = 1
    hang.ClassCount = 1
    hang.Mark1Coverage = sides.MarkCoverage
    hang.Mark1Array = sides.MarkArray
    hang.Mark2Coverage = sides.BaseCoverage
    hang.Mark2Array = otTables.Mark2Array()
    hang.Mark2Array.Mark2Record = []
    for base in sides.BaseArray.BaseRecord:
        record = otTables.Mark2Record()
        record.Mark2Anchor = base.BaseAnchor
        hang.Mark2Array.Mark2Record.append(record)
    hang.Mark2Array.Mark2Count = len(hang.Mark2Array.Mark2Record)
    added.append(add(builder.buildLookup([hang])))

    for record in gpos.FeatureList.FeatureRecord:
        if record.FeatureTag == "mark":
            record.Feature.LookupListIndex += added
            record.Feature.LookupCount = len(record.Feature.LookupListIndex)


def main(source, target, only=None):
    font = TTFont(source)
    version = font["name"].getDebugName(5)
    if NOTE in version:
        sys.exit(f"{source} was already changed")
    set_marks_side_by_side(
        font, [HIRIQ] if only == "hiriq" else [METEG, HIRIQ, *TEAMIM]
    )
    for record in font["name"].names:
        if record.nameID == 5:
            record.string = record.toUnicode() + NOTE
    font.save(target)


if __name__ == "__main__":
    main(*sys.argv[1:])
