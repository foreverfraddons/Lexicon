#!/usr/bin/env python3
"""Build Lexicon's data files (core detection data + one load-on-demand pack per language).
Sources: FreeDict spa-eng, por-eng, eng-por, fra-eng, eng-fra (GPL-2+), Ding de-en (GPL-2+),
wordfreq word frequencies (data CC BY-SA 4.0), hand tables in handdata.py."""
import lzma, os, re, sys, unicodedata
from collections import defaultdict
import wordfreq
sys.path.insert(0, os.path.dirname(__file__))
import handdata as H
import handdata_x as X
# ---- r6: Italian, Indonesian, Mandarin columns are kept in handdata_x.py and merged in here
LANGS = H.LANGS + X.XLANGS
def _merge_cols(name):
    a = getattr(H, name).strip().splitlines(); b = getattr(X, name).strip().splitlines()
    assert len(a) == len(b), name
    out = []
    for la, lb in zip(a, b):
        ka, kb = la.split("|")[0].strip(), lb.split("|")[0].strip()
        assert ka == kb, (name, ka, kb)
        out.append(la.rstrip() + " |" + lb.split("|", 1)[1])
    setattr(H, name, "\n".join(out))
for _n in ("CORE", "PHRASES", "PHRASES_MORE", "NOUN_ROWS", "VERB_ROWS", "DUNGEONS"): _merge_cols(_n)
for _d in ("SLANG", "OVERRIDE", "FORMS", "CONJ", "DETS_OUT", "WAS", "GENDER_EXTRA"): getattr(H, _d).update(getattr(X, _d))

OUT = sys.argv[1] if len(sys.argv) > 1 else "/home/claude/out"
CORE = "LexiconChat"
FD = "/home/claude/fd"
DING = "/home/claude/ding/de-en.txt.2026-11-25.xz"
N_FORMS, N_EN, N_WORDS = 26000, 16000, 16000

def zipf(w, lang): return wordfreq.zipf_frequency(w, lang)

def strip(s):
    s = s.replace("ß", "ss").replace("œ", "oe").replace("æ", "ae")
    return "".join(c for c in unicodedata.normalize("NFD", s) if unicodedata.category(c) != "Mn")

WORDRE = re.compile(r"^[a-zà-ÿœæß'\-]+$")
def good_word(w): return bool(WORDRE.match(w)) and len(w) <= 24

CJK = re.compile(r"^[\u4e00-\u9fff]+$")
def top(lang, n):
    out = []
    for w in wordfreq.iter_wordlist(lang, "large" if lang != "id" else "best"):
        if (CJK.match(w) and len(w) <= 6) if lang == "zh" else good_word(w): out.append(w)
        if len(out) >= n: break
    return out

def clean_en(s):
    s = re.sub(r"\(.*?\)|\[.*?\]|\{.*?\}|/.*?/", "", s)
    s = re.sub(r"\b(sth|sb|something|somebody|someone|oneself|one's)\b\.?", "", s, flags=re.I)
    s = re.sub(r"[{}\[\]()<>]", "", s)
    s = s.strip().strip(".,;:!?").strip().lower()
    s = re.sub(r"^to ", "", s)
    s = re.sub(r"\s+", " ", s)
    return s

def clean_x(s):
    s = re.sub(r"\(.*?\)|\[.*?\]|\{.*?\}|/.*?/", "", s)
    s = re.sub(r"\b(etw|jdm|jdn|jds|jd|sich)\b\.?", "", s)
    s = re.sub(r"[{}\[\]()<>]", "", s)
    s = s.strip().strip(".,;:!?").strip().lower()
    return re.sub(r"\s+", " ", s)

# ------------------------------------------------------------------ dictionaries
TEI_ENTRY = re.compile(r"<entry.*?</entry>", re.S)
def tei_pairs(path, reverse=False):
    """yield (foreign, english, rank, pos) ; reverse: file is eng-X"""
    text = open(path, encoding="utf8").read()
    for m in TEI_ENTRY.finditer(text):
        e = m.group(0)
        orths = re.findall(r"<orth>(.*?)</orth>", e)
        if not orths: continue
        pos = (re.findall(r"<pos>(.*?)</pos>", e) or [""])[0]
        quotes = re.findall(r'<cit type="trans"[^>]*>\s*<quote>(.*?)</quote>', e, re.S)
        for o in orths[:1]:
            for r, q in enumerate(quotes):
                if reverse: yield clean_x(q), clean_en(o), r, pos, True
                else: yield clean_x(o), clean_en(q), r, pos, False

def ding_pairs(wanted):
    with lzma.open(DING, "rt", encoding="utf8") as f:
        for line in f:
            if line.startswith("#") or "::" not in line: continue
            de, en = line.rstrip("\n").split("::", 1)
            dparts, eparts = de.split(" | "), en.split(" | ")
            for dp, ep in zip(dparts, eparts):
                dws = [clean_x(x) for x in dp.split(";")]
                ews = [clean_en(x) for x in ep.split(";")]
                for d in dws:
                    if d not in wanted: continue
                    for r, e in enumerate(ews):
                        if e: yield d, e, r, "", False

ADJ_EN = set()
ADJ_X = set()
DE_GENDER = {}
DE_NONNOUN = set()
DING_ADJ, DING_NOT_ADJ = set(), set()
EN_NOUN_BIG = set()
def ding_prepass():
    with lzma.open(DING, "rt", encoding="utf8") as f:
        for line in f:
            if line.startswith("#") or "::" not in line: continue
            de, en = line.rstrip("\n").split("::", 1)
            for dp, ep in zip(de.split(" | "), en.split(" | ")):
                first = dp.split(";")[0]
                if re.search(r"\{(adj|adv|vt|vi|vr|prp|conj|pron|art|num)\}", dp):
                    for w in dp.split(";"):
                        w = clean_x(w)
                        if " " not in w: DE_NONNOUN.add(w)
                m = re.search(r"\{([mfn])\}", first)
                if m:
                    w = clean_x(first)
                    if " " not in w and w not in DE_GENDER: DE_GENDER[w] = m.group(1)
                if "{adj}" in dp:
                    for e in ep.split(";"):
                        e = clean_en(e)
                        if e and " " not in e and zipf(e, "en") >= 2.5: DING_ADJ.add(e)
                if re.search(r"\{v[tir]\}", dp):
                    for e in ep.split(";"):
                        e = e.strip()
                        if e.startswith("to "):
                            e = clean_en(e)
                            if e and " " not in e and zipf(e, "en") >= 2.8: EN_VERBS.add(e)
                if re.search(r"\{[mfn]\}", dp):
                    for e in ep.split(";"):
                        e = clean_en(e)
                        if e and " " not in e and zipf(e, "en") >= 3.0: EN_NOUN_BIG.add(e)
                elif re.search(r"\{[mfn]\}|\{pl\}|\{v[ti]?\}", dp):
                    for e in ep.split(";"):
                        e = clean_en(e)
                        if e and " " not in e: DING_NOT_ADJ.add(e)
FR_GENDER = {}
def fr_prepass():
    for path, rev in ((f"{FD}/fra-eng/fra-eng.tei", False), (f"{FD}/eng-fra/eng-fra.tei", True)):
        text = open(path, encoding="utf8").read()
        for m in TEI_ENTRY.finditer(text):
            e = m.group(0)
            g = re.findall(r"<gen>(.*?)</gen>", e)
            if not g: continue
            words = re.findall(r"<orth>(.*?)</orth>", e) if not rev else re.findall(r"<quote>(.*?)</quote>", e)
            for w in words[:1]:
                w = clean_x(w)
                if " " not in w: FR_GENDER.setdefault(w, "f" if g[0].startswith("f") else "m")

FEM_END = {"es": ("a", "ión", "dad", "tad", "tud", "umbre", "ie"), "pt": ("a", "ção", "são", "dade", "gem", "ice", "ie"),
           "fr": ("tion", "sion", "té", "ure", "ence", "ance", "ette", "ée", "ie", "ade", "ise", "elle", "esse", "ière", "eur"),
           "it": ("a", "zione", "sione", "tà", "tù", "udine", "ie", "i")}
MASC_EXC = set("día dia problema mapa sistema tema programa idioma planeta clima poema drama pijama guía guia sofá sofa papá papa bonheur honneur malheur serveur joueur moteur coeur cœur lycée musée trophée génie parapluie incendie".split())
FEM_EXC = set("mano foto moto radio flor flores imagem fois".split())
GEN_X = {l: dict(x.split(":") for x in H.GENDER_EXTRA[l].split()) for l in H.GENDER_EXTRA}
def gender(w, lang):
    if w in GEN_X.get(lang, {}): return GEN_X[lang][w]
    if lang == "de": return DE_GENDER.get(w, "m")
    if lang == "fr" and w in FR_GENDER: return FR_GENDER[w]
    if lang in ("id", "zh"): return "m"
    if lang == "it" and w in WK_GENDER.get("it", {}): return WK_GENDER["it"][w]
    if w in FEM_EXC: return "f"
    if w in MASC_EXC: return "m"
    return "f" if w.endswith(FEM_END[lang]) else "m"

# ---- r6: Wiktionary (kaikki.org extracts, CC BY-SA 4.0), CC-CEDICT (CC BY-SA 4.0), Apertium eng-ita (GPL)
WK = "/home/claude/wk"
WK_GENDER = {}
GLOSS_DROP = re.compile(r"^(alternative|obsolete|archaic|misspelling|abbreviation|initialism|synonym|clipping|eye dialect|nonstandard|used |plural of|feminine|masculine|form of|variant|surname|a surname|cl:|see |\(|letter )", re.I)
def split_gloss(g):
    g = re.sub(r"\([^)]*\)", "", g)
    out = []
    for part in re.split(r"[;,]", g):
        p = clean_en(part)
        if p and len(p.split()) <= 3 and not GLOSS_DROP.match(part.strip()) and re.match(r"^[a-z][a-z' \-]*$", p): out.append(p)
    return out
def en_inflect(g, tags):
    if " " in g: return g
    t = set(tags)
    pers = "I" if "first-person" in t and "singular" in t else "we" if "first-person" in t else "you" if "second-person" in t else "they" if ("third-person" in t and "plural" in t) else "3" if "third-person" in t else ""
    if "gerund" in t: return en_ing(g)
    if "participle" in t and "past" in t: return en_pp(g)
    if "participle" in t: return en_ing(g)
    if "imperative" in t: return g
    if "future" in t: return (pers + " will " + g).replace("3 ", "").strip() if pers else "will " + g
    if "conditional" in t: return (pers + " would " + g).replace("3 ", "").strip() if pers else "would " + g
    if "past" in t or "imperfect" in t or "historic" in t: return ((pers + " ") if pers in ("I", "you", "we", "they") else "") + en_past(g)
    if "present" in t or "indicative" in t:
        if pers == "3": return en_3s(g)
        return (pers + " " + g) if pers else g
    return g
def wk_pairs(lang, wanted):
    import pickle
    ents = pickle.load(open(f"{WK}/{lang}.pkl", "rb"))
    gl = defaultdict(list)                 # lemma -> [(rank, gloss, pos)]
    gen = {}
    for w, pos, glosses, formof, g, forms in ents:
        w = w.lower()
        if g in ("m", "f") and pos == "noun" and " " not in w: gen.setdefault(w, g)
        r = 0
        for gg in glosses:
            for e in split_gloss(gg):
                gl[(w, pos)].append((r, e)); r += 1
    WK_GENDER[lang] = gen
    pairs = []
    for (w, pos), lst in gl.items():
        for r, e in lst[:8]:
            pairs.append((w, e, r, pos, False))
    # inflected forms -> gloss of their lemma, with person / tense in English
    for w, pos, glosses, formof, g, forms in ents:
        w = w.lower()
        if not formof or w not in wanted: continue
        for lem, tags in formof[:2]:
            src = gl.get((lem.lower(), pos))
            if not src: continue
            r0, e0 = src[0]
            if pos == "verb": e = en_inflect(e0, tags)
            elif pos == "noun" and "plural" in tags: e = en_plural(e0)
            else: e = e0
            pairs.append((w, e, 0, pos, False))
            if len(src) > 1 and pos != "verb": pairs.append((w, src[1][1], 1, pos, False))
    return pairs
CED_T2S = {}
def cedict_pairs():
    import gzip
    path = "/usr/local/lib/python3.13/site-packages/pycccedict/data/cedict_1_0_ts_utf-8_mdbg.txt.gz"
    pairs = []
    with gzip.open(path, "rt", encoding="utf8") as f:
        for line in f:
            if line.startswith("#"): continue
            m = re.match(r"^(\S+) (\S+) \[([^\]]*)\] /(.*)/\s*$", line)
            if not m: continue
            trad, simp, py, defs = m.groups()
            if len(trad) == 1 and len(simp) == 1 and trad != simp: CED_T2S.setdefault(trad, simp)
            r = 0
            for d in defs.split("/"):
                if d.startswith(("CL:", "surname ", "variant of", "old variant", "see ", "abbr. for", "used in ", "(Tw)", "Taiwan pr.", "also written", "also pr.", "erhua variant")): continue
                for e in split_gloss(d):
                    pairs.append((simp, e, r, "", False)); r += 1
                    if r >= 6: break
                if r >= 6: break
    return pairs
def apx_bidix(path, left_is_en=True):
    """yield (foreign lemma, english lemma) from an Apertium bilingual dictionary (default entries only)"""
    from lxml import etree
    for ev, el in etree.iterparse(path, tag="e"):
        if el.get("r") == "RL" and left_is_en or el.get("r") == "LR" and not left_is_en: pass
        p = el.find("p")
        if p is not None:
            l, r = p.find("l"), p.find("r")
            if l is not None and r is not None:
                lt = (l.text or "").strip().lower(); rt = (r.text or "").strip().lower()
                for b in l.findall("b"): lt += " " + (b.tail or "").strip().lower()
                for b in r.findall("b"): rt += " " + (b.tail or "").strip().lower()
                lt, rt = lt.strip(), rt.strip()
                if lt and rt: yield (rt, lt) if left_is_en else (lt, rt)
        el.clear()

def load_pairs(lang, wanted):
    pairs = []
    if lang == "it":
        pairs += wk_pairs("it", wanted)
        for x, e in apx_bidix("/home/claude/apx/apertium-eng-ita/apertium-eng-ita.eng-ita.dix"):
            if len(x.split()) <= 3 and len(e.split()) <= 3: pairs.append((x, e, 0, "", True))
    elif lang == "id":
        pairs += wk_pairs("id", wanted)
    elif lang == "zh":
        pairs += cedict_pairs()
    if lang == "es":
        pairs += list(tei_pairs(f"{FD}/spa-eng/spa-eng.tei"))
    elif lang == "pt":
        pairs += list(tei_pairs(f"{FD}/por-eng/por-eng.tei"))
        for x, e, r, pos, rev in tei_pairs(f"{FD}/eng-por/eng-por.tei", True):
            if pos == "adj" and " " not in e: ADJ_EN.add(e)
            pairs.append((x, e, r, pos, rev))
    elif lang == "fr":
        pairs += list(tei_pairs(f"{FD}/fra-eng/fra-eng.tei"))
        pairs += list(tei_pairs(f"{FD}/eng-fra/eng-fra.tei", True))
    elif lang == "de":
        pairs += list(ding_pairs(wanted))
    return [p for p in pairs if p[0] and p[1] and len(p[1].split()) <= 3 and len(p[0].split()) <= 3]

# ------------------------------------------------------------------ inflection
RULES = {
 "es": [("aste","ar"),("iste","er"),("iste","ir"),("ieron","er"),("ieron","ir"),("aron","ar"),("í","er"),("í","ir"),("ciones","ción"),("es",""),("s",""),("ando","ar"),("iendo","er"),("iendo","ir"),("amos","ar"),("emos","er"),("imos","ir"),
        ("aron","ar"),("ieron","er"),("ieron","ir"),("ados","ar"),("adas","ar"),("ado","ar"),("ada","ar"),("idos","er"),("idos","ir"),
        ("ido","er"),("ido","ir"),("ida","er"),("ida","ir"),("ábamos","ar"),("aban","ar"),("aba","ar"),("ía","er"),("ía","ir"),("ó","ar"),("ió","er"),("ió","ir"),
        ("é","ar"),("as","ar"),("an","ar"),("en","er"),("en","ir"),("es","er"),("es","ir"),("o","ar"),("o","er"),("o","ir"),
        ("a","ar"),("e","er"),("e","ir"),("a","o"),("as","o"),("os","o")],
 "pt": [("ávamos","ar"),("ava","ar"),("aram","ar"),("eram","er"),("iram","ir"),("ei","ar"),("i","er"),("i","ir"),("ções","ção"),("ões","ão"),("ns","m"),("is","l"),("s",""),("ando","ar"),("endo","er"),("indo","ir"),("amos","ar"),
        ("emos","er"),("imos","ir"),("aram","ar"),("eram","er"),("iram","ir"),("ados","ar"),("adas","ar"),("ado","ar"),("ada","ar"),
        ("idos","er"),("idos","ir"),("ido","er"),("ido","ir"),("ou","ar"),("eu","er"),("iu","ir"),("ei","ar"),("am","ar"),
        ("em","er"),("em","ir"),("as","ar"),("es","er"),("o","ar"),("o","er"),("o","ir"),("a","ar"),("e","er"),("e","ir"),
        ("a","o"),("as","o"),("os","o")],
 "fr": [("i","ir"),("ées","er"),("ée","er"),("ie","ir"),("ue","re"),("aux","al"),("s",""),("x",""),("ées","er"),("és","er"),("ée","er"),("é","er"),("ons","er"),("ez","er"),("ent","er"),
        ("ais","er"),("ait","er"),("aient","er"),("ant","er"),("es","er"),("e","er"),("issons","ir"),("issez","ir"),("issent","ir"),
        ("is","ir"),("it","ir"),("ie","ir"),("s","re"),("t","re"),("ons","re"),("ez","re"),("ent","re"),("u","re"),("e",""),("es","")],
 "de": [("en",""),("n",""),("e",""),("er",""),("es",""),("s",""),("em",""),("st","en"),("t","en"),("e","en"),("te","en"),
        ("ten","en"),("test","en"),("tet","en"),("end","en"),("ere",""),("eren","")],
 "it": [("iamo","are"),("iamo","ere"),("iamo","ire"),("ate","are"),("ete","ere"),("ite","ire"),("ano","are"),("ono","ere"),("ono","ire"),("ato","are"),("ata","are"),("ati","are"),("ate","are"),
        ("uto","ere"),("uta","ere"),("ito","ire"),("ita","ire"),("ando","are"),("endo","ere"),("endo","ire"),("avo","are"),("evo","ere"),("ivo","ire"),("ava","are"),("eva","ere"),("iva","ire"),
        ("ò","are"),("ì","ire"),("ai","are"),("i","o"),("e","a"),("i","e"),("o","are"),("o","ere"),("o","ire"),("a","are"),("e","ere"),("e","ire"),("i","are")],
 "id": [("nya",""),("lah",""),("kah",""),("kan",""),("i",""),("an","")],
 "zh": [],
}
def lemma_candidates(w, lang):
    out = []
    for suf, rep in RULES[lang]:
        if w.endswith(suf) and len(w) - len(suf) >= 2:
            out.append((w[: len(w) - len(suf)] + rep, suf))
    if lang == "id":                                   # meN- / di- / ber- / ter- prefixes: membeli -> beli, menunggu -> tunggu
        for pre, rep in (("meny", "s"), ("meng", "k"), ("meng", ""), ("mem", "p"), ("mem", ""), ("men", "t"), ("men", ""), ("me", ""), ("di", ""), ("ber", ""), ("be", ""), ("ter", ""), ("pe", ""), ("ke", "")):
            if w.startswith(pre) and len(w) - len(pre) >= 3:
                st = rep + w[len(pre):]
                out.append((st, pre))
                for suf in ("kan", "i", "nya"):
                    if st.endswith(suf) and len(st) - len(suf) >= 3: out.append((st[: -len(suf)], pre + suf))
    if lang == "de" and w.startswith("ge") and w.endswith("t") and len(w) > 5:
        out.append((w[2:-1] + "en", "ge"))
    return out

PLURAL_SUF = {"es","s","x","ns","is","ões","ções","ciones","aux","os","as"}
def en_plural(e):
    if " " in e or e.endswith("s"): return e
    if e.endswith("y") and e[-2:-1] not in "aeiou": return e[:-1] + "ies"
    if e.endswith(("ch", "sh", "x", "z")): return e + "es"
    return e + "s"

def en_lemma_candidates(w):
    c = []
    if w.endswith("ies"): c.append(w[:-3] + "y")
    if w.endswith("es"): c.append(w[:-2])
    if w.endswith("s") and not w.endswith("ss"): c.append(w[:-1])
    if w.endswith("ing"): b = w[:-3]; c += [b, b + "e"] + ([b[:-1]] if len(b) > 2 and b[-1] == b[-2] else [])
    if w.endswith("ied"): c.append(w[:-3] + "y")
    if w.endswith("ed"): b = w[:-2]; c += [b, w[:-1]] + ([b[:-1]] if len(b) > 2 and b[-1] == b[-2] else [])
    return c

def x_plural(t, lang):
    if " " in t: return None
    if lang == "es": return t + ("s" if t[-1] in "aeiouáéó" else "es")
    if lang == "pt":
        if t.endswith("ão"): return t[:-2] + "ões"
        if t.endswith("m"): return t[:-1] + "ns"
        if t.endswith("l"): return t[:-1] + "is"
        return t + ("s" if t[-1] in "aeiouáéó" else "es")
    if lang == "fr": return t if t[-1] in "sxz" else t + "s"
    if lang == "it":
        if t[-1] in "àèéìòù" or t[-1] not in "aeio": return t
        if t.endswith(("ca", "ga")): return t[:-1] + "he"
        if t.endswith("io"): return t[:-1]
        if t.endswith("a"): return t[:-1] + "e"
        return t[:-1] + "i"
    return None

# ------------------------------------------------------------------ hand tables
def parse_rows(block):
    rows = []
    for line in block.strip().splitlines():
        cols = line.strip().split("|")
        if len(cols) != 1 + len(LANGS): raise SystemExit("bad row: " + line)
        rows.append([[("" if v.strip() == "~" else v.strip().lower()) for v in c.split("/") if v.strip()] for c in cols])
    return rows

def parse_forms(block):
    out = []
    for part in re.split(r";|\n", block):
        if "=" in part:
            k, v = part.split("=", 1)
            out.append((k.strip().lower(), v.strip()))
    return out

CORE_ROWS, PHRASE_ROWS = parse_rows(H.CORE), parse_rows(H.PHRASES) + parse_rows(H.PHRASES_MORE)
DUNGEON_ROWS = parse_rows(H.DUNGEONS)
EN_SHORT = dict(H.EN_SHORT); EN_SHORT.update(H.EN_SHORT_MORE)
PASSTHRU = set(H.PASSTHRU.split())

# ------------------------------------------------------------------ lua writing
def q(s): return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'
def lua_map(d):
    return "{\n" + "".join(f"[{q(k)}]={q(v)},\n" for k, v in sorted(d.items())) + "}"
def lua_list(lst): return "{\n" + ",".join(q(x) for x in lst) + "\n}"
def lua_numset(d): return "{\n" + "".join(f"[{q(k)}]={v},\n" for k, v in d.items()) + "}"
def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf8", newline="\n") as f: f.write(text)

HEAD = "-- Lexicon language data (generated by tools/build.py - do not edit by hand)\n"
NAMES = {"es": ("Spanish", "Español"), "pt": ("Portuguese", "Português"), "fr": ("French", "Français"), "de": ("German", "Deutsch")}
NAMES.update(X.NAMES)
DETS = {
 "es": "el la los las un una unos unas mi mis tu tus su sus este esta ese esa estos estas nuestro nuestra",
 "pt": "o a os as um uma uns umas meu minha meus minhas seu sua seus suas este esta esse essa nosso nossa",
 "fr": "le la les un une des mon ma mes ton ta tes son sa ses ce cet cette ces du notre nos votre vos",
 "de": "",
}
DETS.update(X.DETS)
EN_DETS = "the a an my your his her our their this that these those some its"
# French adjectives that normally come before the noun (no swap when going out)
PRE_X = {
 "es": "buen bueno buena mal gran grande primer primera último última otro otra mismo misma mucho mucha muchos muchas poco poca todo toda todos todas cada algún alguna ningún",
 "pt": "bom boa grande primeiro primeira último última outro outra mesmo mesma muito muita muitos muitas pouco pouca todo toda todos todas cada algum alguma nenhum",
 "fr": "bon bonne grand grande petit petite nouveau nouvelle vieux vieille premier première dernier dernière autre même beau belle jeune gros grosse mauvais mauvaise tout toute tous toutes chaque",
}
PRE_X.update(X.PRE_X)

LICENSE = """Lexicon language pack data.
Dictionary data: FreeDict (spa-eng, por-eng, eng-por, fra-eng, eng-fra) and Ding de-en
(Frank Richter, TU Chemnitz), both GNU GPL version 2 or later.
Grammar engine data (Morph.lua, Bidix.lua): built from the Apertium project's dictionaries
(apertium-spa, apertium-por, apertium-fra, apertium-deu, apertium-eng-spa, apertium-fra-eng,
apertium-eng-deu; https://apertium.org), GNU GPL version 2 or later / version 3.
This folder as a whole is distributed under the GNU GPL version 3 - see COPYING.
Word frequencies: wordfreq (Robyn Speer), data CC BY-SA 4.0.
Hand-made phrase and word tables: Lexicon authors.
"""

LICENSE_X = {
 "it": """Lexicon language pack data - Italian.
Dictionary data: English Wiktionary via kaikki.org (Tatu Ylonen, wiktextract), CC BY-SA 4.0 and GFDL;
Apertium apertium-eng-ita (https://apertium.org), GNU GPL.
Grammar engine data (Morph.lua, Bidix.lua): built from apertium-ita and apertium-eng-ita, GNU GPL version 3.
This folder as a whole is distributed under the GNU GPL version 3 - see COPYING.
Word frequencies: wordfreq (Robyn Speer), data CC BY-SA 4.0.
Hand-made phrase and word tables: Lexicon authors.
""",
 "id": """Lexicon language pack data - Indonesian.
Dictionary data: English Wiktionary via kaikki.org (Tatu Ylonen, wiktextract), CC BY-SA 4.0 and GFDL.
This folder as a whole is distributed under the GNU GPL version 3 - see COPYING.
Word frequencies: wordfreq (Robyn Speer), data CC BY-SA 4.0.
Hand-made phrase and word tables: Lexicon authors.
""",
 "zh": """Lexicon language pack data - Mandarin Chinese (simplified; traditional characters are read too).
Dictionary data: CC-CEDICT (MDBG, https://www.mdbg.net/chinese/dictionary?page=cc-cedict), CC BY-SA 4.0.
Word segmentation frequencies: wordfreq / jieba (Robyn Speer; Sun Junyi), data CC BY-SA 4.0 / MIT.
This folder as a whole is distributed under the GNU GPL version 3 - see COPYING.
Hand-made phrase and word tables (official zhCN WoW names): Lexicon authors.
""",
}
CANDS = {}
EN_VERBS = set()
PERSON = {
 "es": {"ando": ("", 3), "iendo": ("", 3), "aba": ("", 1), "ábamos": ("we", 1), "aban": ("", 1), "o": ("I", 0), "as": ("you", 0), "es": ("you", 0), "amos": ("we", 0), "emos": ("we", 0), "imos": ("we", 0), "a": ("3", 0), "e": ("3", 0),
        "é": ("I", 1), "í": ("I", 1), "aste": ("you", 1), "iste": ("you", 1), "ó": ("", 1), "ió": ("", 1), "aron": ("", 1), "ieron": ("", 1),
        "ado": ("", 2), "ido": ("", 2), "ada": ("", 2), "ida": ("", 2), "ados": ("", 2), "idos": ("", 2)},
 "pt": {"ando": ("", 3), "endo": ("", 3), "indo": ("", 3), "ava": ("", 1), "ávamos": ("we", 1), "o": ("I", 0), "amos": ("we", 0), "emos": ("we", 0), "imos": ("we", 0), "a": ("3", 0), "e": ("3", 0),
        "ei": ("I", 1), "i": ("I", 1), "ou": ("", 1), "eu": ("", 1), "iu": ("", 1), "aram": ("", 1), "eram": ("", 1), "iram": ("", 1),
        "ado": ("", 2), "ido": ("", 2), "ada": ("", 2), "ida": ("", 2)},
 "fr": {"é": ("", 2), "ée": ("", 2), "és": ("", 2), "ées": ("", 2), "i": ("", 2), "ie": ("", 2), "is": ("", 2), "u": ("", 2), "ue": ("", 2)},
 "de": {"ge": ("", 2)},
 "it": {"ando": ("", 3), "endo": ("", 3), "avo": ("I", 1), "evo": ("I", 1), "ivo": ("I", 1), "iamo": ("we", 0), "ano": ("", 0), "ono": ("", 0), "o": ("I", 0), "a": ("3", 0), "e": ("3", 0),
        "ato": ("", 2), "ata": ("", 2), "ati": ("", 2), "uto": ("", 2), "uta": ("", 2), "ito": ("", 2), "ita": ("", 2), "ò": ("", 1), "ì": ("", 1)},
 "id": {}, "zh": {},
}
EN_PAST_OF, EN_PP_OF = {}, {}
for part in re.split(r"[;\n]", H.EN_IRREG):
    p = part.split()
    if len(p) == 3: EN_PAST_OF[p[0]] = p[1]; EN_PP_OF[p[0]] = p[2]
def en_past(v):
    if v in EN_PAST_OF: return EN_PAST_OF[v]
    if v.endswith("e"): return v + "d"
    if v.endswith("y") and v[-2:-1] not in "aeiou": return v[:-1] + "ied"
    if len(v) <= 4 and len(v) >= 3 and v[-1] not in "aeiouwxy" and v[-2] in "aeiou" and v[-3] not in "aeiou": return v + v[-1] + "ed"
    return v + "ed"
def en_pp(v): return EN_PP_OF.get(v) or en_past(v)
IRR3 = {"have": "has", "do": "does", "go": "goes", "be": "is", "can": "can", "will": "will", "must": "must"}
def en_3s(v):
    if v in IRR3: return IRR3[v]
    if v.endswith(("s", "sh", "ch", "x", "z", "o")): return v + "es"
    if v.endswith("y") and v[-2:-1] not in "aeiou": return v[:-1] + "ies"
    return v + "s"
INF_END = {"es": ("ar", "er", "ir", "ír"), "pt": ("ar", "er", "ir", "or"), "fr": ("er", "ir", "re", "oir"), "de": ("en", "ern", "eln"),
           "it": ("are", "ere", "ire", "rre"), "id": ("\x00",), "zh": ("\x00",)}
ES_PT = [("ciones","ções"),("ción","ção"),("dad","dade"),("tad","dade"),("ue","o"),("ie","e"),("ñ","nh"),("ll","lh"),("ja","lha"),("jo","lho"),("z","ç"),("ble","vel"),("bles","veis")]
def es_to_pt(w):
    outs = [w, strip(w)]
    for a, b in ES_PT:
        for base in list(outs):
            if a in base: outs.append(base.replace(a, b))
    seen, res = set(), []
    for o in outs:
        if o not in seen: seen.add(o); res.append(o)
    return res

PROPER_EN = {"thunder bluff", "booty bay", "silvermoon", "undercity", "stormwind", "ironforge", "orgrimmar", "darnassus"}
NOT_VERB = {
 "fr": set("encore autre contre notre votre entre libre pauvre propre rare titre maître ordre nombre lettre membre chambre centre genre monde rêve sabre arbre cadre vitre poivre chiffre livre fenêtre bière mère père frère".split()),
 "es": set("ayer mujer lugar hogar mar bar par azar collar altar militar popular similar particular familiar regular mayor menor peor mejor exterior interior anterior posterior".split()),
 "pt": set("lugar mar bar par popular similar particular familiar regular militar ar melhor pior maior menor".split()),
 "de": set("morgen garten wagen boden regen namen frieden kuchen rücken magen laden ofen hafen orden zeichen".split()),
}
def _kv(txt): return dict(x.strip().split(':', 1) for x in re.split(r';|\n', txt) if ':' in x)
SUBJ = {"es": _kv(H.ES_SUBJ)}
GER = {"es": _kv(H.ES_GER), "pt": _kv(H.PT_GER)}
COMP = {"de": _kv(H.DE_COMP)}
def en_ing(v):
    if v.endswith("ie"): return v[:-2] + "ying"
    if v.endswith("e") and not v.endswith(("ee", "ye", "oe")) and len(v) > 2: return v[:-1] + "ing"
    if len(v) <= 4 and len(v) >= 3 and v[-1] not in "aeiouwxy" and v[-2] in "aeiou" and v[-3] not in "aeiou": return v + v[-1] + "ing"
    return v + "ing"
def build_lang(lang):
    print("==", lang, flush=True)
    forms = top(lang, N_FORMS)
    wanted = set(forms)
    pairs = load_pairs(lang, wanted)
    # ---- X -> EN (dictionary layer)
    cand = defaultdict(list)                       # x -> [(score, en)]
    inv = defaultdict(list)                        # en -> [(score, x)]
    for x, e, r, pos, rev in pairs:
        ez = zipf(e.split()[0] if " " not in e else e, "en") if " " not in e else min(zipf(p, "en") for p in e.split()) - 0.7
        if ez < 1.5: continue
        cand[x].append((ez + max(0, 1.2 - 0.4 * r) + (0.6 if " " not in e else 0), e))
        xz = zipf(x, lang) if " " not in x else min(zipf(p, lang) for p in x.split()) - 0.7
        if xz >= 1.5:
            inv[e].append((xz + (1.0 if (rev and r == 0) else 0) + max(0, 0.6 - 0.2 * r), x))
        if lang in ("es", "fr") and pos == "adj" and " " not in e: ADJ_EN.add(e)
        if lang in ("it", "id") and pos == "adj" and " " not in e and r == 0: ADJ_X.add(e)
    if lang == "es" and "pt" in CANDS:            # Spanish dictionary is small: borrow Portuguese cognates
        ptc, ptset = CANDS["pt"], set(top("pt", 40000))
        for w in forms[:20000]:
            if w in cand: continue
            for c in es_to_pt(w):
                if c in ptc and c in ptset:
                    for sc, e in ptc[c]:
                        cand[w].append((sc - 0.8, e))
                        if " " not in e and zipf(w, "es") >= 2.0: inv[e].append((zipf(w, "es") - 0.8, w))
                    break
    CANDS[lang] = cand
    x2e = {}
    for x, lst in cand.items():
        if x in wanted or " " in x:
            x2e[x] = max(lst)[1]
    for w in forms:                                 # inflected forms -> lemma's gloss
        if w in x2e: continue
        for lem, suf in lemma_candidates(w, lang):
            if lem in cand:
                g = max(cand[lem])[1]
                isverb = lem.endswith(INF_END[lang])
                if isverb and " " not in g and g in EN_VERBS and suf in PERSON[lang]:
                    p, tense = PERSON[lang][suf]
                    if tense == 0: g = (p + " " + g) if p in ("I", "you", "we") else (en_3s(g) if p == "3" else g)
                    elif tense == 1: g = (p + " " + en_past(g)) if p else en_past(g)
                    elif tense == 3: g = en_ing(g)
                    else: g = en_pp(g)
                elif suf in PLURAL_SUF and lang != "de" and not lem.endswith(("ar","er","ir","re","en")):
                    g = en_plural(g)
                x2e[w] = g
                break
    # ---- EN -> X (dictionary layer)
    en_words = top("en", N_EN)
    base = {e: max(lst)[1] for e, lst in inv.items() if " " not in max(lst)[1] or len(e.split()) > 1}
    e2x = {}
    xset = set(forms)
    for w in en_words:
        if w in base: e2x[w] = base[w]; continue
        for lem in en_lemma_candidates(w):
            if lem in base:
                t = base[lem]
                if w.endswith("s") and not w.endswith("ss"):
                    p = x_plural(t, lang)
                    if p and p in xset: t = p
                e2x[w] = t
                break
    # ---- hand layer (wins over everything)
    li = LANGS.index(lang) + 1
    hx2e, he2x = {}, {}
    for rows in (PHRASE_ROWS, CORE_ROWS):
        for row in rows:
            ens, xs = row[0], row[li]
            for e in ens:
                he2x.setdefault(e, xs[0])
            for x in xs:
                if x: hx2e.setdefault(x, ens[0])
    if lang in X.XLANGS:                           # r6 game words, then fixes for common words
        xi = X.XLANGS.index(lang) + 1
        for line in X.EXTRA.strip().splitlines():
            cols = [c.strip() for c in line.split("|")]
            alts = [a.strip().lower() for a in cols[xi].split("/") if a.strip()]
            he2x.setdefault(cols[0], alts[0])
            for a in alts: hx2e.setdefault(a, cols[0])
        for k, v in parse_forms(X.OVERRIDE_X.get(lang, "")):
            hx2e[k] = v
    for k, v in parse_forms(H.SLANG[lang]):
        hx2e[k] = v                                # chat slang / short forms
    for k, v in parse_forms(H.OVERRIDE[lang]):
        hx2e.setdefault(k, v)                      # fixes for common words (CORE rows still win)
    for k, v in parse_forms(H.FORMS[lang]):
        hx2e[k] = v                                # forms are more specific than CORE rows
    if lang == "zh":
        for k, v in parse_forms(X.ZH_NUM): hx2e[k] = v
    def gloss_of(inf):
        g = hx2e.get(inf) or (max(cand[inf])[1] if inf in cand else None)
        return g if g and " " not in g else None
    past_tbl = {}
    for part in re.split(r";|\n", H.PAST.get(lang, "")):
        if ":" in part:
            inf, fs = part.split(":", 1); inf = inf.strip(); fl = fs.split()
            if len(fl) == 6:
                past_tbl[inf] = fl
                g = gloss_of(inf)
                if g:
                    pg = en_past(g)
                    for i, f in enumerate(fl):
                        hx2e.setdefault(f, {0: "I " + pg, 1: "you " + pg, 3: "we " + pg}.get(i, pg))
    part_tbl = {}
    src_part = {"fr": H.FR_PART, "de": H.DE_PART}.get(lang, "")
    for part in re.split(r";|\n", src_part):
        if ":" in part:
            inf, p = [x.strip() for x in part.split(":", 1)]
            part_tbl[inf] = p
            g = gloss_of(inf)
            if g: hx2e.setdefault(p, en_pp(g))
    for row in DUNGEON_ROWS:                       # dungeon names -> English name
        en_name = " ".join(w.capitalize() if w not in ("the", "of") else w for w in row[0][0].split())
        en_name = en_name[0].upper() + en_name[1:]
        for x in row[li]:
            hx2e[x] = en_name
    if lang in ("es", "pt"):                       # barata -> barato (cheap), not "cockroach"
        for w in forms:
            if w in hx2e or " " in w: continue
            for suf, rep in (("a", "o"), ("as", "o"), ("os", "o"), ("es", "")):
                if w.endswith(suf) and w[: -len(suf)] + rep in hx2e:
                    hx2e[w] = hx2e[w[: -len(suf)] + rep]
                    break
    nouns_en = set(H.NOUNS.split())
    nouns_x = sorted(x for x, e in hx2e.items() if e in nouns_en and " " not in x)
    targets = set(v for v in list(he2x.values()) + list(e2x.values()) if " " not in v) | set(r[li][0] for r in parse_rows(H.NOUN_ROWS) if " " not in r[li][0])
    fem = sorted(w for w in targets if gender(w, lang) == "f")
    neut = sorted(w for w in targets if lang == "de" and gender(w, lang) == "n")
    hverb = {}
    for row in parse_rows(H.VERB_ROWS):
        hverb[row[0][0]] = row[li][0]
    hnoun = {}
    for row in parse_rows(H.NOUN_ROWS):
        hnoun[row[0][0]] = row[li][0]
    dun_out = []
    for row in DUNGEON_ROWS:                       # English dungeon name -> this language (with its article when we have one)
        alts = row[li]
        pick = next((a for a in alts if a.split()[0] in ("el", "la", "los", "las", "o", "a", "os", "as", "le", "la", "les", "l'", "der", "die", "das")), alts[0])
        small = {"de", "la", "las", "los", "el", "del", "do", "da", "dos", "das", "o", "a", "os", "as", "le", "les", "des", "du", "d'", "der", "die", "das", "des", "y", "e", "et", "und", "en", "em", "di", "della", "dei", "delle", "dello", "il", "lo", "i"}
        ws_ = pick.split()
        pick = " ".join(w if w in small else w[:1].upper() + w[1:] for w in ws_)
        he2x.setdefault(row[0][0], pick)
        dun_out.append(pick.lower())
    conj = {}
    for part in re.split(r";|\n", H.CONJ[lang]):
        if ":" in part:
            inf, fs = part.split(":", 1)
            fl = fs.split()
            if len(fl) == 6: conj[inf.strip()] = fl
    hand_verbs_en = set(r[0][0] for r in CORE_ROWS if len(r[0][0].split()) == 1) & (EN_VERBS | set("need want have go come can know see give make do buy sell pay trade invite play speak talk say understand think like love wait kill die pull run stop follow look find search take get use leave start finish heal repair summon learn fight".split()))
    verbx = set(conj) | set(v.split()[0] for v in hverb.values())
    vforms = set(k for k, _ in parse_forms(H.FORMS[lang])) | set(f for fl in conj.values() for f in fl)
    for e in EN_VERBS | hand_verbs_en:
        t = he2x.get(e) or e2x.get(e)
        if t and " " not in t and t.endswith(INF_END[lang]) and t not in NOT_VERB.get(lang, ()): verbx.add(t)
    words = [w for w in top(lang, N_WORDS) if "'" not in w or lang == "fr"]
    capn = []
    if lang == "de":
        handn = set()
        for row in CORE_ROWS:
            if row[0][0] in set(H.NOUNS.split()): handn.update(v for v in row[li] if " " not in v)
        handn.update(w for w in GEN_X.get("de", {}))
        handn.update(r[li][0] for r in parse_rows(H.NOUN_ROWS) if " " not in r[li][0])
        for row in CORE_ROWS + PHRASE_ROWS:
            for v in row[li]:
                if " " not in v and v in DE_GENDER and v not in DE_NONNOUN and row[0][0] not in EN_VERBS and row[0][0] in EN_NOUN_BIG and row[0][0] not in ADJ_EN: handn.add(v)
        vf_all = set(f for fl in conj.values() for f in fl) | set(hverb.values())
        capn = sorted((set(w for w in set(words) | targets if w in DE_GENDER and w not in DE_NONNOUN and w not in hx2e) | handn) - {"g", "s", "k", "m", "weg", "gleich", "bescheid", "ich", "es", "du", "er", "sie", "wir", "ihr", "man", "mir", "dir", "mich", "dich", "uns", "ja", "nein", "so"} - vf_all)
    dout = {}
    for en_det, spec in H.DETS_OUT[lang].items():
        sl = spec.split()
        if len(sl) == 5: sl = [sl[0], sl[1], sl[0], sl[3], sl[4], sl[3]]
        dout[en_det] = sl
    for w in en_words:                               # "needs" -> hand "need" (necesitar), not the dictionary noun
        if w in he2x: continue
        for lem in en_lemma_candidates(w):
            if lem in he2x:
                t = he2x[lem]
                if w.endswith("s") and not w.endswith("ss") and not t.endswith(INF_END[lang]):
                    p = x_plural(t, lang)
                    if p: t = p
                e2x[w] = t
                break
    # ---- adjectives (for the noun-adjective swap) and suggestions
    adj_x = set()
    if lang in ("es", "pt", "fr", "it", "id"):
        for w in forms[:12000]:
            g = hx2e.get(w) or x2e.get(w)
            if g and (g in ADJ_EN or (lang in ("it", "id") and g in ADJ_X and g not in H.NOUNS.split())): adj_x.add(w)
        adj_x -= set(PRE_X.get(lang, "").split())
        adj_x -= set(k for k, _ in parse_forms(H.FORMS[lang]))
    words = [w for w in top(lang, N_WORDS) if "'" not in w or lang == "fr"]
    stripmap = {}
    for w in words:
        s = strip(w)
        if s != w and s not in stripmap and zipf(s, lang) < zipf(w, lang): stripmap[s] = w
    for k in list(hx2e.keys()) + list(x2e.keys()):
        if " " in k: continue
        s = strip(k)
        if s != k and s not in hx2e and s not in x2e and s not in stripmap: stripmap[s] = k
    # ---- write the pack addon
    folder = f"{OUT}/{CORE}_{lang.upper()}"
    name, native = NAMES[lang]
    write(f"{folder}/{CORE}_{lang.upper()}.toc",
          "## Interface: 16001, 120007\n"
          f"## Title: |cff4fd1c5Lexicon|r - {name}\n"
          f"## Notes: {name} language pack for Lexicon (loaded only when you need it).\n"
          "## Author: Fatedfr\n## Version: 1.3.0\n## LoadOnDemand: 1\n"
          f"## Dependencies: {CORE}\n## OptionalDeps: {CORE}_EN\n## IconTexture: Interface\\AddOns\\{CORE}\\icon.tga\n\n"
          "Hand.lua\nX2E.lua\nE2X.lua\nWords.lua\n" + ("Morph.lua\nBidix.lua\n" if lang not in ("id", "zh") else ""))
    A = f'local P = LexiconChatAPI and LexiconChatAPI:Pack("{lang}")\nif not P then return end\n'
    write(f"{folder}/Hand.lua", HEAD + A +
          f'P.name, P.native = {q(name)}, {q(native)}\n'
          f"P.hx2e = {lua_map(hx2e)}\nP.he2x = {lua_map(he2x)}\n"
          f"P.dets = {lua_list(DETS[lang].split())}\nP.pre = {lua_list(PRE_X.get(lang, '').split())}\n"
          f"P.adj = {lua_list(sorted(adj_x))}\nP.nouns = {lua_list(nouns_x)}\n"
          f"P.fem = {lua_list(fem)}\nP.neut = {lua_list(neut)}\n"
          "P.dout = {\n" + "".join(f"[{q(k)}]={lua_list(v)}," for k, v in dout.items()) + "}\n"
          "P.conj = {\n" + "".join(f"[{q(k)}]={lua_list(v)},\n" for k, v in sorted(conj.items())) + "}\n"
          f"P.verbx = {lua_list(sorted(verbx))}\nP.capn = {lua_list(capn)}\n"
          f"P.hverb = {lua_map(hverb)}\nP.vforms = {lua_list(sorted(vforms))}\n"
          f"P.proper = {lua_list(sorted(set(r[li][0] for r in CORE_ROWS + PHRASE_ROWS if r[0][0] in PROPER_EN)))}\n"
          f"P.hnoun = {lua_map(hnoun)}\nP.dungeons = {lua_list(sorted(set(dun_out)))}\n"
          f"P.ser = {lua_list(H.SER_WAS.get(lang, '').split())}\nP.serit = {q(H.SER_IT.get(lang, ''))}\n"
          f"P.subj = {lua_map(SUBJ.get(lang, {}))}\nP.ger = {lua_map(GER.get(lang, {}))}\nP.comp = {lua_map(COMP.get(lang, {}))}\n"
          "P.past = {\n" + "".join(f"[{q(k)}]={lua_list(v)},\n" for k, v in sorted(past_tbl.items())) + "}\n"
          f"P.was = {lua_list(H.WAS[lang].split())}\n"
          f"P.part = {lua_map(part_tbl)}\n"
          f"P.aux2 = {lua_list((H.FR_ETRE if lang == 'fr' else H.DE_SEIN if lang == 'de' else '').split())}\n"
          f"P.ffem = {lua_map(dict(x.strip().split(':') for x in re.split(r';|\n', H.FR_FEM) if ':' in x) if lang == 'fr' else {})}\n"
          f"P.datv = {lua_list(H.DE_DATIVE_VERBS.split() if lang == 'de' else [])}\n"
          f"P.indir = {lua_list((H.ES_INDIRECT if lang == 'es' else H.FR_INDIRECT if lang == 'fr' else '').split())}\n"
          f"P.postdet = {lua_list(X.POSTDET.get(lang, '').split())}\n"
          + ("P.adjfirst = true\nP.nospace = true\n" if lang == "zh" else "")
          + (f"P.t2s = {lua_map(CED_T2S)}\n" if lang == "zh" else ""))
    write(f"{folder}/X2E.lua", HEAD + A + f"P.x2e = {lua_map({k: v for k, v in x2e.items() if k not in hx2e})}\n")
    write(f"{folder}/E2X.lua", HEAD + A + f"P.e2x = {lua_map({k: v for k, v in e2x.items() if k not in he2x})}\n")
    write(f"{folder}/Words.lua", HEAD + A + f"P.words = {lua_list(words)}\nP.strip = {lua_map(stripmap)}\n")
    write(f"{folder}/LICENSE.txt", LICENSE_X.get(lang, LICENSE))
    import shutil; shutil.copy(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "apx", "apertium-eng", "COPYING"), f"{folder}/COPYING")
    print(f"  forms {len(forms)} x2e {len(x2e)} hand {len(hx2e)}/{len(he2x)} e2x {len(e2x)} adj {len(adj_x)} words {len(words)} strip {len(stripmap)}")

def en_past_map():
    verbs = set(EN_VERBS) | set(EN_PAST_OF) | set("need want have go come can know see give make do buy sell pay trade invite play speak talk say understand think like love wait kill die pull run stop follow look find search take get use leave start finish heal repair summon learn fight help loot farm tank wipe".split())
    m = {}
    for v in verbs:
        if " " in v: continue
        for f in (en_past(v), en_pp(v)):
            if f != v and f not in ("can", "will"): m.setdefault(f, v)
    for f in ("could", "would"): m.pop(f, None)
    return m

def build_core():
    det = {}
    for lang in ("en", "es", "pt", "fr", "de", "it", "id"):
        lst = [w for w in top(lang, 1600) if w not in PASSTHRU]
        det[lang] = {w: round(zipf(w, lang), 1) for w in lst}
    txt = HEAD + "local API = LexiconChatAPI\nif not API then return end\nAPI.FREQ = {\n"
    for lang, d in det.items(): txt += f"{lang} = {lua_numset(d)},\n"
    txt += "}\n"
    entop = set(top("en", 6000)) | PASSTHRU
    txt += "API.SLANGFP = {\n"
    for lang in ("es", "pt", "fr", "de", "it", "id"):
        keys = set()
        for k, _ in parse_forms(H.SLANG[lang]) + parse_forms(H.FORMS[lang]):
            if " " not in k and k not in entop and len(k) >= 2: keys.add(k)
        txt += f"{lang} = {lua_list(sorted(keys))},\n"
    txt += "}\n"
    write(f"{OUT}/{CORE}/Data/Detect.lua", txt)
    extra = []
    for rows in (CORE_ROWS, PHRASE_ROWS):
        for row in rows:
            for e in row[0]:
                if " " not in e and e not in extra: extra.append(e)
    extra += [w for w in H.NOUNS.split() if w not in extra]
    extra += [w for w in H.WOW_WORDS.split() if w not in extra]
    enw = [w for w in top("en", 30000) if "'" not in w or w in ("don't", "can't", "i'm", "it's", "let's", "won't", "didn't", "isn't", "you're", "that's")]
    enw += [w for w in extra if w not in set(enw)]
    adj = sorted((ADJ_EN | set(H.PRENOMINAL.split())) - set(H.NOT_ADJ.split()))
    write(f"{OUT}/{CORE}/Data/English.lua", HEAD + "local API = LexiconChatAPI\nif not API then return end\n"
          f"API.EN_WORDS = {lua_list(enw)}\nAPI.EN_SHORT = {lua_map(EN_SHORT)}\n"
          f"API.PASSTHRU = {lua_list(sorted(PASSTHRU))}\nAPI.EN_ADJ = {lua_list(adj)}\n"
          f"API.EN_NOTPL = {lua_list(H.NOT_PLURAL.split())}\n"
          f"API.EN_NOUNS = {lua_list(H.NOUNS.split())}\n"
          f"API.EN_PAST = {lua_map(en_past_map())}\nAPI.EN_SPAST = {lua_map(EN_PAST_OF)}\nAPI.EN_PPOF = {lua_map(EN_PP_OF)}\n"
          f"API.EN_CITIES = {lua_list(['Stormwind', 'Ironforge', 'Orgrimmar', 'Darnassus', 'Undercity', 'Thunder Bluff', 'Silvermoon', 'Booty Bay', 'Exodar', 'Shattrath', 'Ratchet', 'Gadgetzan'])}\n"
          f"API.DUNGEON_EN = {lua_list(sorted(' '.join(w.capitalize() if w not in ('the', 'of') else w for w in r[0][0].split()) for r in DUNGEON_ROWS))}\n"
          f"API.EN_NOUNB = {lua_list(sorted(EN_NOUN_BIG - ADJ_EN - EN_VERBS))}\n"
          f"API.EN_PRE = {lua_list(H.PRENOMINAL.split())}\nAPI.EN_DETS = {lua_list(EN_DETS.split())}\n")

if __name__ == "__main__":
    ding_prepass(); fr_prepass()
    ADJ_EN.update(DING_ADJ - DING_NOT_ADJ - set(H.NOUNS.split()))
    ADJ_EN.update(H.EN_ADJ_EXTRA.split())
    print("ding adj", len(ADJ_EN), "de genders", len(DE_GENDER), "fr genders", len(FR_GENDER))
    only = sys.argv[2].split(",") if len(sys.argv) > 2 else ["pt", "es", "fr", "de", "it", "id", "zh"]
    for lang in ("pt", "es", "fr", "de", "it", "id", "zh"):   # pt first: it fills ADJ_EN from eng-por
        if lang in only or lang == "pt": build_lang(lang)
    build_core()
