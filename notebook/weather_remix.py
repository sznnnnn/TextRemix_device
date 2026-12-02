"""Prepare source phrases in the notebook and remix them in the local preview."""

import argparse
from functools import lru_cache
from itertools import product
import json
import math
from pathlib import Path
import random
import re


MIN_LINES, MAX_LINES = 2, 5
MAX_LINE_CHARS = 38
MOOD_CUES = {
    "quiet": set("quiet still sleep sleeps slept sleeping sleepy asleep rest rested wait waited waiting dark night alone nap naps silent".split()),
    "gentle": set("soft warm kind careful carefully gentle gently safe nest moss grateful cosy cozy".split()),
    "bright": set("joy joys cheerful cheery beautiful shine shining sun light lights laugh laughed flower flowers flutter fluttered".split()),
}
ANIMATE = set("fox coon raccoon bird bear chipmunk rabbit mouse dog cat man woman boy girl child hunter chief father mother animal porcupine turkey buzzard people person son wife friend".split())
ACTIONS = set("sleep dream wait ask wonder think say cry laugh sing whisper smile watch listen remember forget call answer shout paint hide run dance wake speak hope know see close open".split())
WORD = re.compile(r"[A-Za-z]+(?:['’-][A-Za-z]+)*")
LINE = re.compile(rf"{WORD.pattern}(?:\s+{WORD.pattern})+")
PREPOSITIONS = set("above across after against along among around at before behind below beneath beside between beyond by down during for from in inside into near of off on onto outside over past through to under until up upon with within without".split())
GRAMMAR = r"""
    NP: {<DT|PRP\$>?<JJ.*>*<NN.*>+}
    PP: {<IN|TO><NP>}
    VP: {<MD>?<RB.*>*<VB.*><VB.*|RB.*|RP>*<NP|PP|PRP|JJ.*>?<PP>?}
    CLAUSE: {<NP|PRP><VP>}
"""


def temperature_profile(temperature_c, baseline_c):
    temperature_c, baseline_c = float(temperature_c), float(baseline_c)
    if not math.isfinite(temperature_c) or not math.isfinite(baseline_c):
        raise ValueError("Temperature and room baseline must be finite.")
    delta = round(temperature_c - baseline_c, 6)
    mood = "quiet" if delta < 1 else "gentle" if delta < 2 else "bright"
    pace = 6 + 14 * min(1, max(0, delta - 1))
    return {"baselineC": baseline_c, "deltaC": delta, "mood": mood,
            "typingCharsPerSecond": round(pace, 2)}


def mood_from_score(score):
    return "quiet" if score < 34 else "gentle" if score < 67 else "bright"


def build_phrase_bank(fragments):
    """Extract connected chunks with word offsets into each original sentence."""
    import nltk
    from lemminflect import getInflection, getLemma
    from nltk.tokenize import TreebankWordTokenizer

    sentences = list(dict.fromkeys((row["line_number"], row["parent_sentence"]) for row in fragments))
    tokenizer = TreebankWordTokenizer()
    spans = [list(tokenizer.span_tokenize(sentence)) for _, sentence in sentences]
    tagged_sentences = nltk.pos_tag_sents(
        [[sentence[a:b] for a, b in offsets] for (_, sentence), offsets in zip(sentences, spans)]
    )
    names = {word.casefold(): word for tagged in tagged_sentences for word, tag in tagged
             if tag in {"NNP", "NNPS"} and word[:1].isupper()}
    names["i"] = "I"
    parser = nltk.RegexpParser(GRAMMAR)
    intact, transfer = {}, {}
    subjects, actions = [], []

    def display(raw):
        line = WORD.sub(lambda word: names.get(word[0].casefold(), word[0].lower()), raw)
        return re.sub(r"\bi(?=['’][a-z])", "I", line)

    @lru_cache(maxsize=None)
    def verb_lemma(word):
        forms = getLemma(word.lower(), upos="VERB")
        return forms[0] if forms else word.lower()

    def action_form(tagged, plural):
        words = [word for word, tag in tagged]
        index = next(i for i, (_, tag) in enumerate(tagged) if tag == "MD" or tag.startswith("VB"))
        word, tag = tagged[index]
        if word.lower() in {"am", "is", "are"}:
            words[index] = "are" if plural else "is"
        elif word.lower() in {"was", "were"}:
            words[index] = "were" if plural else "was"
        elif tag in {"VBP", "VBZ"}:
            forms = getInflection(verb_lemma(word), tag="VBP" if plural else "VBZ")
            if forms:
                words[index] = forms[0]
        for i, (word, tag) in enumerate(tagged):
            if tag == "PRP$":
                words[i] = "their" if plural else "its"
        return " ".join(words)

    def add(pool, raw, origin, pieces, sources, motifs):
        line = display(raw)
        if len(line) > MAX_LINE_CHARS or not LINE.fullmatch(line):
            return
        tokens = {word.casefold() for word in WORD.findall(raw)}
        moods = [mood for mood, cues in MOOD_CUES.items() if tokens & cues]
        pool.setdefault(line.casefold(), {"text": line, "origin": origin, "pieces": pieces,
            "sources": sources, "motifs": motifs, "moods": moods})

    for (number, sentence), offsets, tagged in zip(sentences, spans, tagged_sentences):
        source = {"line": number, "sentence": sentence}
        # Use token positions as the chunk leaves, so repeated words retain their offsets.
        tree = parser.parse([(i, tag) for i, (_, tag) in enumerate(tagged)])
        for chunk in tree.subtrees(lambda node: node.label() != "S"):
            first, last = chunk.leaves()[0][0], chunk.leaves()[-1][0]
            parts = tagged[first:last + 1]
            raw = sentence[offsets[first][0]:offsets[last][1]]
            motifs = sorted({word.casefold() for word, tag in parts if tag.startswith("NN")})
            head, head_tag = parts[-1]
            if (chunk.label() == "PP" and parts[0][0].casefold() not in PREPOSITIONS
                    or head_tag == "PRP" and head.casefold() in {"he", "she", "they", "we", "i"}):
                continue
            add(intact, raw, "source_cut_up", [raw], [source], motifs)
            if (chunk.label() == "NP" and head_tag in {"NN", "NNS"}
                    and head.casefold() not in ANIMATE and len(raw) <= 24):
                subjects.append((raw, head_tag == "NNS", source, motifs))
            if (chunk.label() == "VP" and 2 <= len(parts) <= 6
                    and all(WORD.fullmatch(word) and word.lower() != "n't" for word, _ in parts)
                    and any(tag.startswith("VB") and verb_lemma(word) in ACTIONS for word, tag in parts)):
                actions.append((raw, action_form(parts, False), action_form(parts, True), source))

    # Limit the stored combinations, whilst sampling across the whole source.
    rng = random.Random(2026)
    rng.shuffle(subjects)
    rng.shuffle(actions)
    pairs = list(product(subjects[:64], actions[:80]))
    rng.shuffle(pairs)
    for (subject, plural, source, motifs), (action, singular, plural_form, other_source) in pairs:
        if source != other_source:
            add(transfer, f"{subject} {plural_form if plural else singular}", "action_transfer",
                [subject, action], [source, other_source], motifs)
        if len(transfer) >= 240:
            break
    return {"source_cut_up": list(intact.values()), "action_transfer": list(transfer.values())}


def remix(mood, bank, rng):
    phrases = bank["source_cut_up"]
    if len(phrases) < MIN_LINES:
        return []
    count = rng.randint(MIN_LINES, min(MAX_LINES, len(phrases)))
    preferred = [phrase for phrase in phrases if mood in phrase["moods"]]
    shared = [phrase for phrase in phrases if not phrase["moods"]]
    chosen = [rng.choice(preferred or shared or phrases)]
    transfer_at = rng.randrange(1, count - 1) if count > 2 and rng.random() < 0.7 else -1

    for position in range(1, count):
        used = {item["text"].casefold() for item in chosen}
        options = []
        if position == transfer_at:
            options = [item for item in bank["action_transfer"] if item["text"].casefold() not in used]
        if not options:
            options = [item for item in phrases if item["text"].casefold() not in used]
        first = chosen[0]
        motifs = set(first["motifs"])
        last_line = position == count - 1
        weights = []
        for item in options:
            same_image = bool(motifs.intersection(item["motifs"]))
            other_source = item["sources"][0] != first["sources"][0]
            mood_weight = 9 if mood in item["moods"] else 3 if not item["moods"] else 1
            weights.append(mood_weight * (1 + int(other_source) + 2 * int(same_image != last_line)))
        chosen.append(rng.choices(options, weights=weights, k=1)[0])
    return chosen


def clean_poem_lines(lines):
    """Remove display punctuation while retaining words and line breaks."""
    cleaned = []
    for line in lines:
        line = re.sub(r"[-–—/]", " ", line)
        line = re.sub(r"[^\w\s]", "", line)
        cleaned.append(" ".join(line.split()))
    return cleaned


def choose_poem(mood, phrase_bank, llm_bank, method="rules", seed=None, avoid_lines=()):
    rng = random.Random(seed)
    result = {"method": method, "mood": mood, "lines": [], "materials": [], "message": ""}
    if method == "llm_bank":
        poems = [poem for poem in llm_bank.get(mood, []) if isinstance(poem, list)
                 and MIN_LINES <= len(poem) <= MAX_LINES
                 and all(isinstance(line, str) and line.strip() for line in poem)]
        if poems:
            result["lines"] = clean_poem_lines(rng.choice(poems))
        else:
            result["message"] = "Save a 2–5 line poem for this mood in section 10 first."
        return result
    if method != "rules":
        raise ValueError("Choose 'rules' or 'llm_bank'.")

    previous_words = tuple(clean_poem_lines(avoid_lines))
    for _ in range(5):
        materials = remix(mood, phrase_bank, rng)
        lines = clean_poem_lines([item["text"] for item in materials])
        if tuple(lines) != previous_words:
            break
    if not lines:
        result["message"] = "The source has too few short phrases. Add some more English text in section 2."
    elif tuple(lines) == previous_words:
        result["message"] = "The source bank did not produce another combination. Try again."
    else:
        marked = lines
        result.update(lines=marked, materials=[{**item, "text": line} for item, line in zip(materials, marked)])
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--score", type=float, required=True)
    parser.add_argument("--method", choices=("rules", "llm_bank"), default="rules")
    parser.add_argument("--seed", type=int)
    parser.add_argument("--avoid-line", action="append", default=[])
    args = parser.parse_args()
    folder = Path(__file__).resolve().parent
    phrases = json.loads((folder / "source_phrase_bank.json").read_text(encoding="utf-8"))
    llm = json.loads((folder / "llm_poem_bank.json").read_text(encoding="utf-8"))
    poem = choose_poem(mood_from_score(args.score), phrases, llm, args.method, args.seed,
                       avoid_lines=args.avoid_line)
    poem["sourceKey"] = folder.name
    # Retain the source lines for each phrase without sending whole source passages.
    poem["materials"] = [
        {"origin": entry["origin"], "pieces": entry["pieces"],
         "sources": [{"line": source["line"]} for source in entry["sources"]]}
        for entry in poem["materials"]
    ]
    print(json.dumps(poem, ensure_ascii=False))


if __name__ == "__main__":
    main()
