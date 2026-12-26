Lexicon build tools (not loaded by WoW - leave this folder out of release zips).
pip install wordfreq lupa
git clone --depth 1 --filter=blob:none --sparse https://github.com/freedict/fd-dictionaries.git fd
  (cd fd; git sparse-checkout set spa-eng eng-por por-eng eng-fra fra-eng)   -> /home/claude/fd
git clone --depth 1 https://github.com/SavSanta/ding-de.git ding                 -> /home/claude/ding
python3 build.py OUTDIR      builds OUTDIR/LexiconChat/Data/*.lua and OUTDIR/LexiconChat_ES/PT/FR/DE
python3 engine_test.py       translates samples.txt (paths at the top of the file)
python3 smoke.py ADDONDIR [standalone|cc]   fake-WoW load test (cc mode needs CommandCenter/UI.lua)
Edit handdata.py (phrases, words, verb forms, articles) to improve translations, then rebuild.

r5 grammar engine: git clone --depth 1 https://github.com/apertium/apertium-{eng,spa,por,fra,deu,eng-spa,fra-eng,eng-deu}.git  -> /home/claude/apx
  python3 gram.py OUTDIR [es pt fr de it]   builds LexiconChat_EN and each pack's Morph.lua / Bidix.lua (run after build.py)
  python3 engines_test.py samples2.txt ...  both engines side by side
r6 (Italian, Indonesian, Chinese):
  git clone --depth 1 https://github.com/apertium/apertium-ita.git and apertium-eng-ita.git  -> /home/claude/apx
  curl https://kaikki.org/dictionary/{Italian,Indonesian}/kaikki.org-dictionary-{Italian,Indonesian}.jsonl -> /home/claude/wk
  python3 extract_wk.py /home/claude/wk/Italian.jsonl /home/claude/wk/it.pkl   (same for Indonesian -> id.pkl)
  pip install pycccedict jieba   (CC-CEDICT for Chinese)
  python3 build.py OUTDIR [it,id,zh]   (no list = all seven languages)
  python3 new_langs_test.py OUTDIR samples7.txt
  Hand tables for the r6 languages are in handdata_x.py (same rows as handdata.py, columns it | id | zh).
