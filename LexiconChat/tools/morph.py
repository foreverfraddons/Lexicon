#!/usr/bin/env python3
"""Lexicon r5: compile Apertium monolingual dictionaries (.dix / .metadix) into compact paradigm tables
for the Lua grammar engine (analysis: surface -> lemma + tags, generation: lemma + tags -> surface).

Data: Apertium (GNU GPL). Usage: from morph import compile_lang
"""
import re, sys
from lxml import etree

def text_of(el, keep_tags=True):
    """Serialize the inside of <l>/<r>/<i> to a string. Tags become <tag>. <b/> = space, <j/> = '+', <g> = '#' group."""
    out = [el.text or ""]
    for ch in el:
        tag = ch.tag if isinstance(ch.tag, str) else ""
        if tag == "s":
            if keep_tags: out.append("<" + ch.get("n") + ">")
        elif tag == "b":
            out.append(" ")
        elif tag == "j":
            out.append("+")
        elif tag == "g":
            out.append("#" + text_of(ch, keep_tags) + "#")
        elif tag == "a":
            out.append("~")
        out.append(ch.tail or "")
    return "".join(out)

class Dix:
    def __init__(self, path):
        parser = etree.XMLParser(remove_comments=True, huge_tree=True)
        self.root = etree.parse(path, parser).getroot()
        self.pardefs = {}
        for pd in self.root.iter("pardef"):
            self.pardefs[pd.get("n")] = pd
        self.cache = {}

    def parts(self, e):
        """List of alternatives for each child: [(l, r, dir)] lists."""
        seq = []
        for ch in e:
            tag = ch.tag if isinstance(ch.tag, str) else ""
            if tag == "i":
                t = text_of(ch)
                seq.append([(t, t, "")])
            elif tag == "p":
                l = ch.find("l"); r = ch.find("r")
                seq.append([(text_of(l, keep_tags=False) if l is not None else "", text_of(r) if r is not None else "", "")])
            elif tag == "par":
                seq.append(self.expand_par(ch.get("n")))
            elif tag == "re":
                return None
        return seq

    def expand_par(self, name):
        if name in self.cache: return self.cache[name]
        self.cache[name] = []                      # guard recursion
        pd = self.pardefs.get(name)
        res = []
        if pd is not None:
            for e in pd.findall("e"):
                d = e.get("r") or ""
                seq = self.parts(e)
                if seq is None: continue
                for l, r, dd in cross(seq):
                    dd2 = d or dd
                    if d and dd and d != dd: continue
                    res.append((l, r, dd2))
        self.cache[name] = res
        return res

def cross(seq):
    acc = [("", "", "")]
    for alts in seq:
        nxt = []
        for l, r, d in acc:
            for l2, r2, d2 in alts:
                if d and d2 and d != d2: continue
                nxt.append((l + l2, r + r2, d or d2))
        acc = nxt
        if len(acc) > 4000: acc = acc[:4000]
    return acc

TAG = re.compile(r"<([^>]+)>")
def split_analysis(r):
    """'cant<vblex><pri><p1><sg>' -> ('cant', 'vblex.pri.p1.sg')"""
    i = r.find("<")
    if i < 0: return r, ""
    return r[:i], ".".join(TAG.findall(r[i:]))

def compile_lang(path, keep_lemma, keep_pos=None, max_forms_entry=400):
    """keep_lemma(lemma, pos) -> bool. Returns (paradigms, entries, forms)."""
    dix = Dix(path)
    main = [s for s in dix.root.iter("section")]
    par_ids, paradigms = {}, []
    entries, forms = [], []
    seen = set()
    for sec in main:
        for e in sec.findall("e"):
            if e.get("v") and e.get("v") not in ("", "eng", "us", "spa", "por", "br", "fra", "deu"): pass
            d = e.get("r") or ""
            children = [c for c in e if isinstance(c.tag, str)]
            if not children: continue
            tags = [c.tag for c in children]
            if "re" in tags: continue
            lm = e.get("lm")
            # simple shape: (i|p)* par  -> paradigm entry
            if tags[-1] == "par" and tags.count("par") == 1:
                sp, lp, ok = "", "", True
                for c in children[:-1]:
                    if c.tag == "i":
                        t = text_of(c)
                        if "<" in t: ok = False
                        sp += t; lp += t
                    elif c.tag == "p":
                        l = c.find("l"); r = c.find("r")
                        lt = text_of(l, False) if l is not None else ""
                        rt = text_of(r) if r is not None else ""
                        if "<" in rt: ok = False
                        sp += lt; lp += rt
                if ok:
                    pname = children[-1].get("n")
                    rows = dix.expand_par(pname)
                    if not rows: continue
                    pos = None
                    for l, r, dd in rows:
                        lsuf, tg = split_analysis(r)
                        pos = tg.split(".")[0] if tg else ""
                        break
                    lemma = lm or (lp + split_analysis(rows[0][1])[0])
                    if not keep_lemma(lemma, pos): continue
                    if pname not in par_ids:
                        par_ids[pname] = len(paradigms) + 1
                        prow = []
                        for l, r, dd in rows:
                            if "+" in r or "#" in r or "+" in l: continue
                            lsuf, tg = split_analysis(r)
                            if not tg: continue
                            prow.append((l, lsuf, tg, dd))
                        paradigms.append(prow)
                    key = (sp, lp, par_ids[pname], d)
                    if key in seen: continue
                    seen.add(key)
                    entries.append((sp, lp, par_ids[pname], d, lemma))
                    continue
            # anything else: full forms
            seq = dix.parts(e)
            if seq is None: continue
            rows = cross(seq)
            if not rows or len(rows) > max_forms_entry: continue
            lemma0 = lm or split_analysis(rows[0][1])[0]
            pos0 = split_analysis(rows[0][1])[1].split(".")[0]
            if not keep_lemma(lemma0, pos0): continue
            for l, r, dd in rows:
                if "+" in r or "#" in r: continue
                lem, tg = split_analysis(r)
                if not tg: continue
                dd2 = d or dd
                forms.append((l, lem, tg, dd2))
    return paradigms, entries, forms

def lua_str(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'

def to_lua(name, paradigms, entries, forms, extra=""):
    """Compact encoding. M.tags = list of tag strings; each paradigm is one string 'surfSuffix|lemmaSuffix|tagId|dir;...';
    M.ent = 'surfPrefix|lemmaPrefix|pid|dir|lemma'; M.full = 'surface|lemma|tagId|dir'."""
    tagid = {}
    tags = []
    def tid(t):
        if t not in tagid:
            tags.append(t); tagid[t] = len(tags)
        return tagid[t]
    pars = [";".join(f"{l}|{ls}|{tid(tg)}|{d}" for l, ls, tg, d in p) for p in paradigms]
    fulls = [f"{l}|{lem}|{tid(tg)}|{d}" for l, lem, tg, d in forms if " " not in l]
    out = ["-- Lexicon grammar engine morphology (generated by tools/morph.py from Apertium data, GNU GPL - do not edit)\n",
           "local API = LexiconChatAPI\nif not API then return end\n",
           f"local M = {{}}\nAPI.Morph = API.Morph or {{}}\nAPI.Morph[{lua_str(name)}] = M\n"]
    def block(label, items, per=40):
        out.append(label + " = {\n")
        buf = []
        for it in items:
            buf.append(lua_str(it))
            if len(buf) >= per: out.append(",".join(buf) + ",\n"); buf = []
        if buf: out.append(",".join(buf) + ",\n")
        out.append("}\n")
    block("M.tags", tags)
    block("M.par", pars, 1)
    block("M.ent", [f"{sp}|{lp}|{pid}|{d}|{lemma}" for sp, lp, pid, d, lemma in entries])
    block("M.full", fulls)
    out.append(extra)
    return "".join(out)

if __name__ == "__main__":
    p, e, f = compile_lang(sys.argv[1], lambda l, pos: True)
    print(len(p), len(e), len(f))
