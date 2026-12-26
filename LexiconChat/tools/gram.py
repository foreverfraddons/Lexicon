#!/usr/bin/env python3
"""Lexicon r5: build the grammar-engine data.
  - LexiconChat_EN/Morph.lua      English morphology (Apertium apertium-eng)
  - LexiconChat_XX/Morph.lua      es / pt / fr / de morphology (Apertium apertium-spa/-por/-fra/-deu)
  - LexiconChat_XX/Bidix.lua      lemma + part-of-speech pairs: Apertium bilingual dictionaries (eng-spa, fra-eng, eng-deu),
                                  our hand tables (they win), and FreeDict / Ding glosses (fill the gaps; all of pt)
Usage: python3 gram.py OUTDIR  (needs the Apertium repos in ../apx and the classic packs already built in OUTDIR)
"""
import os, re, sys
from collections import defaultdict
from lxml import etree
from wordfreq import zipf_frequency as zf
from morph import compile_lang, to_lua, text_of, split_analysis, lua_str
import handdata as H
import handdata_x as X
LANGS = H.LANGS + X.XLANGS
def _merged(name):
    a = getattr(H, name).strip().splitlines(); b = getattr(X, name).strip().splitlines()
    return "\n".join(la.rstrip() + " |" + lb.split("|", 1)[1] for la, lb in zip(a, b))

APX = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "apx")
OUT = sys.argv[1] if len(sys.argv) > 1 else "/home/claude/out"
MONO = {"en": "apertium-eng/apertium-eng.eng.dix", "es": "apertium-spa/apertium-spa.spa.metadix",
        "pt": "apertium-por/apertium-por.por.dix", "fr": "apertium-fra/apertium-fra.fra.metadix",
        "de": "apertium-deu/apertium-deu.deu.dix", "it": "apertium-ita/apertium-ita.ita.dix"}
BIDIX = {"es": ("apertium-eng-spa/apertium-eng-spa.eng-spa.dix", "en"),
         "fr": ("apertium-fra-eng/apertium-fra-eng.fra-eng.dix", "fr"),
         "de": ("apertium-eng-deu/apertium-eng-deu.eng-deu.dix", "en"),
         "it": ("apertium-eng-ita/apertium-eng-ita.eng-ita.dix", "en")}
CLOSED = {"prn", "det", "pr", "cnjcoo", "cnjsub", "cnjadv", "vbser", "vbhaver", "vbmod", "vaux", "num", "preadv", "rel", "ij", "predet", "itg"}
LIMIT = {"en": 2.6, "es": 2.3, "pt": 2.3, "fr": 2.3, "de": 2.4, "it": 2.3}

def pgroup(pos):
    if pos in ("vblex", "vbmod", "vbser", "vbhaver", "vaux"): return "v"
    if pos in ("preadv",): return "adv"
    if pos in ("predet",): return "det"
    if pos in ("cnjcoo", "cnjsub", "cnjadv"): return "cnj"
    return pos

def rows_of(block):
    if block in BLOCKS: block = _merged(BLOCKS[block])
    return [[[v.strip().lower() for v in c.split("/") if v.strip() and v.strip() != "~"] for c in line.split("|")]
            for line in block.strip().splitlines() if line.count("|") == len(LANGS)]
BLOCKS = {}
for _n in ("CORE", "PHRASES", "PHRASES_MORE", "VERB_ROWS", "NOUN_ROWS"): BLOCKS[getattr(H, _n)] = _n

def hand_words(li):
    s = set()
    for block in (H.CORE, H.PHRASES, H.PHRASES_MORE, H.VERB_ROWS, H.NOUN_ROWS):
        for r in rows_of(block):
            for v in r[li]:
                for w in v.split(): s.add(w)
    return s

class Analyzer:
    def __init__(self, P, E, F):
        self.P = P
        self.stem = defaultdict(list)
        self.full = defaultdict(list)
        for sp, lp, pid, d, lem in E: self.stem[sp].append((lp, pid, d))
        for l, lem, tg, d in F: self.full[l].append((lem, tg))
    def an(self, w):
        res = []
        for k in range(len(w) + 1):
            s, suf = w[:k], w[k:]
            for lp, pid, d in self.stem.get(s, ()):
                if d == "RL": continue
                for l, ls, tg, dd in self.P[pid - 1]:
                    if l == suf and dd != "RL": res.append((lp + ls, tg))
        res += self.full.get(w, [])
        return res
    def lemmas(self, w, group=None):
        """readings where w is the lemma form itself"""
        out = []
        for cand in (w, w[:1].upper() + w[1:]):
            for lem, tg in self.an(cand):
                pos = tg.split(".")[0]
                if lem.lower() == w.lower() and (group is None or pgroup(pos) == group): out.append((lem, tg))
        out.sort(key=lambda r: (("compound" in r[1]) or ("lower" in r[1]), r[0] != r[0][:1].upper() + r[0][1:] if LANG_CAP[0] else 0, len(r[1])))
        return out

LANG_CAP = [False]
KEEP_T = {"m", "f", "nt", "mf", "mfn", "sep", "sint", "ND", "GD"}
def lex(val):
    lem, tg = val.split("|", 1)
    parts = tg.split(".")
    if "compound-R" in parts or "compound-only-L" in parts: pass
    return lem + "|" + ".".join([parts[0]] + [p for p in parts[1:] if p in KEEP_T])

def lua_tbl(m):
    out = ["{\n"]
    buf = []
    for k in sorted(m):
        buf.append(f"[{lua_str(k)}]={lua_str(m[k])}")
        if len(buf) >= 20: out.append(",".join(buf) + ",\n"); buf = []
    if buf: out.append(",".join(buf) + ",\n")
    out.append("}")
    return "".join(out)

def read_lua_map(path, name):
    src = open(path, encoding="utf8").read()
    i = src.find(f"P.{name} = {{")
    if i < 0: return {}
    j = src.find("\n}", i)
    m = {}
    for k, v in re.findall(r'\["((?:[^"\\]|\\.)*)"\]="((?:[^"\\]|\\.)*)"', src[i:j]):
        m[k.replace('\\"', '"')] = v.replace('\\"', '"')
    return m

def gender_of(tags):
    for g in ("m", "f", "nt", "mf", "mfn"):
        if g in tags.split("."): return g
    return ""

def parse_bidix(path, left):
    parser = etree.XMLParser(remove_comments=True, huge_tree=True)
    root = etree.parse(path, parser).getroot()
    out = []
    for sec in root.iter("section"):
        for i, e in enumerate(sec.findall("e")):
            p = e.find("p"); ii = e.find("i")
            if p is not None:
                l = text_of(p.find("l")); r = text_of(p.find("r"))
            elif ii is not None:
                l = r = text_of(ii)
            else:
                continue
            if "#" in l or "#" in r or "+" in l or "+" in r: continue
            ll, lt = split_analysis(l); rl, rt = split_analysis(r)
            if not lt or not rt: continue
            out.append((ll, lt, rl, rt, e.get("r") or "", (e.get("slr") or "") + " " + (e.get("srl") or "")))
    return out

def build(lang):
    li = LANGS.index(lang) + 1
    LANG_CAP[0] = (lang == "de")
    print("==", lang)
    need_x = hand_words(li)
    need_en = hand_words(0)
    def keep_fn(code, need):
        lim = LIMIT[code]
        return lambda lem, pos: pos not in ("np",) and (pos in CLOSED or zf(lem.lower(), code) >= lim or lem.lower() in need)
    # morphology
    Px, Ex, Fx = compile_lang(os.path.join(APX, MONO[lang]), keep_fn(lang, need_x))
    folder = f"{OUT}/LexiconChat_{lang.upper()}"
    os.makedirs(folder, exist_ok=True)
    with open(f"{folder}/Morph.lua", "w", encoding="utf8", newline="\n") as f: f.write(to_lua(lang, Px, Ex, Fx))
    ax = Analyzer(Px, Ex, Fx)
    en = ANALYZER_EN
    # bilingual
    e2x, x2e = {}, {}
    e2x_rank, x2e_rank = {}, {}
    def put(m, rank, key, val, r):
        if key not in m or r < rank[key]: m[key] = val; rank[key] = r
    if lang in BIDIX:
        path, left = BIDIX[lang]
        for n, (ll, lt, rl, rt, d, sl) in enumerate(parse_bidix(os.path.join(APX, path), left)):
            if left == "en":
                enl, ent, xl, xt = ll, lt, rl, rt
                en_to_x = d != "RL"; x_to_en = d != "LR"
                dflt_ex = "D" in sl.split()[0:1] or not sl.strip(); dflt_xe = True
            else:
                xl, xt, enl, ent = ll, lt, rl, rt
                x_to_en = d != "RL"; en_to_x = d != "LR"
                dflt_ex = dflt_xe = True
            pe, px = ent.split(".")[0], xt.split(".")[0]
            if en_to_x:
                put(e2x, e2x_rank, enl.lower() + "|" + pgroup(pe), xl + "|" + xt, (0 if dflt_ex else 1, n))
            if x_to_en:
                put(x2e, x2e_rank, xl.lower() + "|" + pgroup(px), enl + "|" + ent, (0 if dflt_xe else 1, n))
    # FreeDict / Ding glosses (the classic packs) fill the gaps
    hx2e = read_lua_map(f"{folder}/Hand.lua", "hx2e"); he2x = read_lua_map(f"{folder}/Hand.lua", "he2x")
    dx2e = read_lua_map(f"{folder}/X2E.lua", "x2e"); de2x = read_lua_map(f"{folder}/E2X.lua", "e2x")
    filled = 0
    for (sp, lp, pid, d, lem) in EN_ENTRIES:
        pos = None
        for l, ls, tg, dd in EN_PARS[pid - 1]:
            pos = tg.split(".")[0]; break
        if not pos: continue
        g = pgroup(pos)
        key = lem.lower() + "|" + g
        if key in e2x: continue
        t = he2x.get(lem.lower()) or de2x.get(lem.lower())
        if not t or " " in t: continue
        rd = ax.lemmas(t, g)
        if rd:
            e2x[key] = rd[0][0] + "|" + rd[0][1]; e2x_rank[key] = (2, 0); filled += 1
    for (sp, lp, pid, d, lem) in Ex:
        pos = None
        for l, ls, tg, dd in Px[pid - 1]:
            pos = tg.split(".")[0]; break
        if not pos: continue
        g = pgroup(pos)
        key = lem.lower() + "|" + g
        if key in x2e: continue
        t = hx2e.get(lem.lower()) or dx2e.get(lem.lower())
        if not t: continue
        t = t.split("/")[0]
        if " " in t:
            if g == "v" and t.startswith("to "): t = t[3:]
            if " " in t: continue
        rd = en.lemmas(t, g)
        if rd:
            x2e[key] = rd[0][0] + "|" + rd[0][1]; filled += 1
    # hand tables win (WoW words: quest -> misión, boss -> jefe, run -> hacer ...)
    hand = 0
    for block, force in ((H.CORE, None), (H.NOUN_ROWS, "n"), (H.VERB_ROWS, "v")):
        for r in rows_of(block):
            enw = r[0][0]
            if " " in enw or not r[li]: continue
            xw = r[li][0]
            if " " in xw: continue
            groups = [force] if force else sorted(set(pgroup(tg.split(".")[0]) for lem, tg in en.lemmas(enw)))
            for g in groups:
                xr = ax.lemmas(xw, g)
                if xr:
                    e2x[enw + "|" + g] = xr[0][0] + "|" + xr[0][1]; hand += 1
                    for alt in r[li]:
                        if " " in alt: continue
                        for lem, tg in ax.lemmas(alt, g):
                            x2e[lem.lower() + "|" + g] = enw + "|" + (en.lemmas(enw, g) or [(enw, g)])[0][1]
    xlem = set(e[4].lower() for e in Ex) | set(f[1].lower() for f in Fx)
    enlem = set(e[4].lower() for e in EN_ENTRIES) | set(f[1].lower() for f in EN_FULL)
    e2x = {k: v for k, v in e2x.items() if k.split("|")[0] in enlem and v.split("|")[0].lower() in xlem}
    x2e = {k: v for k, v in x2e.items() if k.split("|")[0] in xlem and v.split("|")[0].lower() in enlem}
    print(f"  morph: {len(Px)} paradigms {len(Ex)} entries {len(Fx)} forms; bidix e2x {len(e2x)} x2e {len(x2e)} (filled {filled}, hand {hand})")
    e2x = {k: lex(v) for k, v in e2x.items()}
    x2e = {k: lex(v) for k, v in x2e.items()}
    head = "-- Lexicon grammar engine bilingual dictionary (generated by tools/gram.py; Apertium + FreeDict/Ding + hand tables, GNU GPL)\n"
    head += "local P = LexiconChatAPI and LexiconChatAPI:Pack(" + lua_str(lang) + ")\nif not P then return end\n"
    with open(f"{folder}/Bidix.lua", "w", encoding="utf8", newline="\n") as f:
        f.write(head + "P.bi_e2x = " + lua_tbl(e2x) + "\nP.bi_x2e = " + lua_tbl(x2e) + "\n")

if __name__ == "__main__":
    print("== en")
    need = hand_words(0)
    EN_PARS, EN_ENTRIES, EN_FULL = compile_lang(os.path.join(APX, MONO["en"]),
        lambda lem, pos: pos not in ("np",) and (pos in CLOSED or zf(lem.lower(), "en") >= LIMIT["en"] or lem.lower() in need))
    os.makedirs(f"{OUT}/LexiconChat_EN", exist_ok=True)
    with open(f"{OUT}/LexiconChat_EN/Morph.lua", "w", encoding="utf8", newline="\n") as f:
        f.write(to_lua("en", EN_PARS, EN_ENTRIES, EN_FULL))
    print(f"  morph: {len(EN_PARS)} paradigms {len(EN_ENTRIES)} entries {len(EN_FULL)} forms")
    with open(f"{OUT}/LexiconChat_EN/LexiconChat_EN.toc", "w", encoding="utf8", newline="\n") as f:
        f.write("## Interface: 16001, 120007\n## Title: |cff4fd1c5Lexicon|r - English grammar\n"
                "## Notes: English word forms for Lexicon's grammar engine (loaded with the first language pack).\n"
                "## Author: Fatedfr\n## Version: 1.0.0\n## LoadOnDemand: 1\n## Dependencies: LexiconChat\n"
                "## IconTexture: Interface\\AddOns\\LexiconChat\\icon.tga\n\nMorph.lua\n")
    with open(f"{OUT}/LexiconChat_EN/LICENSE.txt", "w", encoding="utf8", newline="\n") as f:
        f.write("Lexicon - English grammar data for the grammar engine.\nBuilt from the Apertium project's apertium-eng dictionary "
                "(https://apertium.org), GNU GPL version 3 - see COPYING.\n")
    import shutil; shutil.copy(os.path.join(APX, "apertium-eng", "COPYING"), f"{OUT}/LexiconChat_EN/COPYING")
    ANALYZER_EN = Analyzer(EN_PARS, EN_ENTRIES, EN_FULL)
    for lang in (sys.argv[2:] or ["es", "pt", "fr", "de"]):
        build(lang)
