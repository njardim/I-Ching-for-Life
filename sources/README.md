# Source texts

These six files are the evidence for every text in the app (section 6 of
`docs/SPEC.md`). They are kept exactly as received: never edit them. Their
checksums are in `SHA256SUMS` and a test compares them.

The repository is public since 31 December 2026, by the owner's choice, and these
files with it. The terms of each one are below. They never ship in the app. What the
app takes from them word for word is the Chinese text (`content/classic.json`) and, for
those who choose them, the texts of Legge (`content/legge/`) and Wilhelm (`content/wilhelm/`).

All six were supplied by the owner on 27 December 2026 and copied without change.
The addresses are the ones in the specification. The *Checked* column says what
was confirmed from the file itself.

| File | Work | Address | Checked in the file |
|---|---|---|---|
| `zhouyi.txt` | 易經 with the Ten Wings, Project Gutenberg eBook 25501, released 17 May 2008, updated 1 July 2021 | https://www.gutenberg.org/ebooks/25501.txt.utf-8 | Number and dates in the header. **No printed edition is named.** |
| `zhouyi-zhengyi.epub` | 周易正義, Kong Yingda, with the notes of Wang Bi and Han Kangbo. Chinese Wikisource, exported 27 December 2026 01:23 UTC | https://ws-export.wmcloud.org?format=epub&lang=zh&page=周易正義 | Source page, date and licence in the package file. No printed edition is named. |
| `legge-1882-yi-king.pdf` | *The Yî King*, James Legge, Sacred Books of the East vol. XVI, Oxford, Clarendon Press, 1882. 524 pages | https://archive.org/download/sacredbooksofchi16conf/sacredbooksofchi16conf.pdf | Title page: Clarendon Press, 1882, vol. XVI, part II. Archive item in the metadata. |
| `legge-1882-yi-king.epub` | The same scan as text, by automatic character recognition | https://archive.org/download/sacredbooksofchi16conf/sacredbooksofchi16conf.epub | Archive notice inside: the text is unchecked. |
| `wilhelm-1924-i-ging-1.pdf` | *I Ging. Das Buch der Wandlungen*, Books 1 and 2, Richard Wilhelm. 310 pages | https://www.oaw.ruhr-uni-bochum.de/mam/slc/content/wilhelm_yijing_1.pdf | See "The Wilhelm scans" below. |
| `wilhelm-1924-i-ging-2.pdf` | The same, Book 3. 275 pages | https://www.oaw.ruhr-uni-bochum.de/mam/slc/content/wilhelm_yijing_2.pdf | See "The Wilhelm scans" below. |

## The Wilhelm scans are a post-war reprint, not the 1924 printing

The specification lists them as Jena, Eugen Diederichs, 1924. The files say
otherwise:

- Both title pages read "Eugen Diederichs Verlag, **Düsseldorf / Köln**", not Jena.
- The imprint is "6.-8. Tausend".
- Volume 2 ends with two pages of publisher's advertisements priced in **DM**
  (PDF pages 274 and 275). The Deutsche Mark dates from 1948.
- The Centre in Bochum labels them "EA Düsseldorf 1924", while the biography on
  the same page gives "Jena 1924".

**They can still be used.** The preface is Wilhelm's own, dated "Peking, im Sommer
1923"; the Chinese title page has the year 1924; and no preface, note or name of a
later editor was found in the front matter, the contents or a search of the
recognised text. Wilhelm died in 1930.

What is **not** proven is that every word equals the first printing. To close that,
the owner can compare a few pages with the Jena copy at HathiTrust
(https://catalog.hathitrust.org/Record/103049296), which automated tools cannot
open. Ignore PDF pages 274 and 275 of volume 2: they are not by Wilhelm.

## Terms of each site

Read on 27 December 2026 through a page reader, because the network of the work
environment blocks these sites.

| Site | What it says |
|---|---|
| Project Gutenberg | "Public domain in the USA". The licence in the file asks that its name and licence are kept if the file is passed on as a Project Gutenberg book. The app uses only the Chinese text, without the name or the licence. |
| Chinese Wikisource | The work is marked as in the public domain worldwide. The export carries CC BY-SA 3.0 and the GFDL for the edition made by its volunteers. We use it to compare, and do not reproduce its notes or punctuation. |
| Internet Archive | "Possible copyright status: NOT_IN_COPYRIGHT". The catalogue gives 1879 as the date; the title page says 1882. |
| Ruhr-Universität Bochum | No conditions of use are stated for the scans. The page footer has "Copyright © OAW 2024". |

## Working from them

- The Chinese text needs the corrections in `docs/source-comparison.md` before use.
- Legge and Wilhelm come from character recognition and have many errors. Read any
  doubtful passage on the page image. In their texts of the 64 hexagrams this is done:
  take them from `content/legge/en-GB.json` and `content/wilhelm/de-DE.json`. Legge's
  notes and Wilhelm's commentary still need it.
- In the Wilhelm PDFs the hidden text writes "ch" as "dJ", "dl" or "d1" and "A" as "R" or
  ".H". Book 1, the text, is on PDF pages 23 to 212 of volume 1: PDF page = printed page + 22.
- In the epub of Legge the page printed 70 is broken, and its words are inside a tag.
  The PDF has it whole.
- To add or replace a file, record it here and run
  `sha256sum legge* wilhelm* zhouyi* > SHA256SUMS` inside this directory.
