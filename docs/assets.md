# Assets

Origin and licence of every image, sound and font that ships in the app.

| Asset | Origin | Licence |
|---|---|---|
| App icons (`app/android/**/ic_launcher*.png`, `app/ios/**/AppIcon.appiconset`) | Ours: `app/tool/draw_icons_test.dart` draws them with the brush of the app. The trigram Fire, 離, with its open line in cinnabar | Ours |
| Paper, brush strokes, coins and seal | Ours: drawn by `app/lib/paint/` while the app runs. The coins follow the pattern of a cash coin of the Qianlong reign (1736 to 1795): 乾隆通寶 on one side, the mint of Beijing in Manchu on the other | Ours; the pattern is out of copyright |
| `app/sounds/coins.wav`, `app/sounds/brush.wav` | Ours: `tools/sounds/build_sounds.py` computes them. No recording is used | Ours |
| `app/fonts/EBGaramond-*.ttf` | Google Fonts, version 33, cut to the Latin letters by `tools/fonts/build_fonts.py` | SIL OFL 1.1 |
| `app/fonts/LXGWWenKaiTC-Regular.ttf` | Google Fonts, version 11, cut to the characters shown | SIL OFL 1.1 |
| `app/fonts/NotoSerifTC-Medium.ttf` | Google Fonts, version 37, cut to the coin and two characters the other lacks | SIL OFL 1.1 |
| `app/fonts/NotoSansMongolian-Regular.ttf` | Google Fonts, version 24, cut to the Manchu of the coin | SIL OFL 1.1 |

The licence text and the copyright lines of the fonts are in `app/fonts/OFL.txt`, which the app
shows in About, Licences.

The pictures for the stores do not ship in the app. `app/tool/draw_store_test.dart` draws them from
the app itself, with the same paper, brush and fonts and the captions of `store/`. They show no
phone of any maker, and the questions in the journal of the pictures are invented. The pictures of
the front page on GitHub, in `docs/front-page/`, come from the same place.
