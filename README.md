# Lexicon

> **Open source.** Lexicon is free software under the GNU General Public License, version 3: see [LICENSE](LICENSE). Its dictionary and word data come from other open projects, listed below.

An addon for **World of Warcraft: Forever**. Chat translation both ways: other languages get English under them, and you can write back in theirs. Spanish, Portuguese, French, German, Italian, Indonesian and Chinese.

## Repository
- `LexiconChat/` - the addon
- `LexiconChat_DE/` - language data
- `LexiconChat_EN/` - language data
- `LexiconChat_ES/` - language data
- `LexiconChat_FR/` - language data
- `LexiconChat_ID/` - language data
- `LexiconChat_IT/` - language data
- `LexiconChat_PT/` - language data
- `LexiconChat_ZH/` - language data
- `.pkgmeta` - packaging for CurseForge; `.github/workflows/` - a syntax check on every push and a release workflow run by hand.

Install by copying the addon folders into `Interface\AddOns`.

## Where the language data comes from
- FreeDict and Ding (Frank Richter, TU Chemnitz): GNU GPL version 2 or later
- Apertium dictionaries: GNU GPL version 2 or later / version 3
- wordfreq (Robyn Speer): CC BY-SA 4.0. It is built from, among others:
  - SUBTLEX-US, -UK, -CH, -DE and -NL by Marc Brysbaert et al., freely available at http://crr.ugent.be/programs-data/subtitle-frequencies
  - OPUS OpenSubtitles 2018 (http://opus.nlpl.eu/OpenSubtitles.php), from http://www.opensubtitles.org/
  - Google Books Ngrams (http://books.google.com/ngrams), the Leeds Internet Corpus, Wikipedia and ParaCrawl
- English Wiktionary by way of kaikki.org (Tatu Ylonen, wiktextract): CC BY-SA 4.0 and GFDL
- CC-CEDICT (MDBG): CC BY-SA 4.0
- jieba (Sun Junyi): MIT

Each folder's `LICENSE.txt` says which of these it holds. The tools that build the data are in `LexiconChat/tools/`.

## Copyright
Copyright (c) 2026 Fatedfr for Lexicon's own code and tables. Licence: GNU GPL version 3.
