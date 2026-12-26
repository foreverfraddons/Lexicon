"""Extract a compact lexicon from a kaikki.org Wiktionary JSONL dump: glosses, gender, form-of links, inflected forms."""
import json, sys, pickle, re
src, dst = sys.argv[1], sys.argv[2]
KEEP_POS = {"noun","verb","adj","adv","pron","prep","conj","intj","det","num","particle","phrase","name","article","contraction","prep_phrase","postp","classifier"}
out = []
with open(src, encoding="utf8") as f:
    for line in f:
        e = json.loads(line)
        pos = e.get("pos")
        if pos not in KEEP_POS: continue
        w = e.get("word", "")
        glosses, formof = [], []
        for s in e.get("senses", []):
            tags = s.get("tags", [])
            if s.get("form_of") or "form-of" in tags:
                for fo in s.get("form_of", []):
                    formof.append((fo.get("word", ""), tuple(t for t in tags if t != "form-of")))
                continue
            if any(t in tags for t in ("obsolete", "archaic", "rare", "dated", "historical")): continue
            for g in s.get("glosses", [])[:1]:
                glosses.append(g)
        gender = ""
        for h in e.get("head_templates", []):
            ex = h.get("expansion", "")
            m = re.match(r"^\S+ (m|f|n|m or f|f or m|m pl|f pl|mf|m or f by sense)\b", ex)
            if m: gender = m.group(1)[0] if m.group(1) in ("m", "f", "n", "m pl", "f pl") else "c"
        forms = []
        for fm in e.get("forms", []):
            tags = tuple(fm.get("tags", []))
            if "table-tags" in tags or "inflection-template" in tags: continue
            form = fm.get("form", "")
            for ln in fm.get("links", []) or []:
                if len(ln) > 1 and "#" in ln[1]:
                    form = ln[1].split("#")[0]
            forms.append((form, tags))
        out.append((w, pos, glosses[:6], formof, gender, forms))
pickle.dump(out, open(dst, "wb"))
print(len(out))
