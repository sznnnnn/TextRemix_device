"""Local three-line remix. Standard library only; no network calls."""
import argparse
import json
import random
from pathlib import Path

ROOT = Path(__file__).resolve().parent

def mood_from_score(score):
    score = max(0, min(100, float(score)))
    return "quiet" if score < 34 else "gentle" if score < 67 else "bright"

def rule_remix(mood, bank, seed=None):
    rng = random.Random(seed)
    pool = bank[mood]["words"]
    preferred = bank[mood].get("mood_specific_words", {})
    def options(part):
        return preferred.get(part) or pool.get(part, [])
    def choose(part, default=""):
        available = options(part)
        return rng.choice(available) if available else default
    nouns = options("nouns")
    if not nouns:
        return []  # Do not invent a noun absent from the source.
    subject = rng.choice(nouns)
    others = [item for item in pool["nouns"] if item != subject]
    other = rng.choice(others) if others else subject
    subject_number = rng.choice(["singular", "plural"])
    noun, other_noun = subject[subject_number], other["singular"]
    adjective, other_adjective = choose("adjectives"), choose("adjectives")
    adverb, verb = choose("adverbs"), choose("verbs", None)
    subject_phrase = " ".join(filter(None, (adjective, noun)))
    other_phrase = " ".join(filter(None, (other_adjective, other_noun)))
    if not verb:
        return [f"The {subject_phrase}", f"beside the {other_phrase},", f"the {noun}."]
    finite = verb["third"] if subject_number == "singular" else verb["base"]
    be = "is" if subject_number == "singular" else "are"
    template = rng.randrange(3)
    if template == 0:
        lines = [f"The {subject_phrase}", f"{adverb} {finite}", f"beside the {other_phrase}."]
    elif template == 1:
        lines = [f"The {subject_phrase}", f"can {adverb} {verb['base']}", f"beneath the {other_phrase}."]
    else:
        lines = [f"Beside the {other_phrase},", f"the {subject_phrase}", f"{be} {adverb} {verb['ing']}."]
    return [" ".join(line.split()) for line in lines]

def generate(score, method="rules", seed=None):
    rng = random.Random(seed)
    mood = mood_from_score(score)
    if method == "rules":
        bank = json.loads((ROOT / "shared_material_bank.json").read_text(encoding="utf-8"))
        lines = rule_remix(mood, bank, seed)
    else:
        bank = json.loads((ROOT / "llm_poem_bank.json").read_text(encoding="utf-8"))
        if not bank.get(mood):
            return {"method": method, "mood": mood, "lines": [],
                    "message": "No pre-generated poems for this mood. Prepare the LLM bank first."}
        lines = rng.choice(bank[mood])
    return {"method": method, "mood": mood, "lines": lines}

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--score", type=float, default=50)
    parser.add_argument("--method", choices=["rules", "llm_bank"], default="rules")
    parser.add_argument("--seed", type=int, default=None)
    args = parser.parse_args()
    print(json.dumps(generate(args.score, args.method, args.seed), ensure_ascii=False, indent=2))
