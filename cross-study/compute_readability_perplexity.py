"""
Word count, Flesch reading ease, Flesch-Kincaid grade, and GPT-2 perplexity
(first 1024 tokens) for every Study 1 and Study 3 explanation.
Requires the explanation texts, which are not included in this repository.
Inputs and outputs are set by STUDY1_STIMULI, STUDY3_STIMULI, STUDY1_OUT, STUDY3_OUT.
Computed with Python 3.11.13, textstat 0.7.13, transformers 5.3.0, torch 2.10.0.
"""

import csv
from pathlib import Path

import textstat
import torch
from transformers import GPT2LMHeadModel, GPT2TokenizerFast

import os

EXP1_STIM = Path(os.environ.get("STUDY1_STIMULI", "exp1_stimuli.csv"))
EXP3_STIM = Path(os.environ.get("STUDY3_STIMULI", "exp3_verbal_written_rewrites.csv"))
EXP1_OUT  = Path(os.environ.get("STUDY1_OUT", "study1_readability.csv"))
EXP3_OUT  = Path(os.environ.get("STUDY3_OUT", "study3_readability.csv"))


def load_gpt2():
    print("  Loading GPT-2 (first run downloads ~500 MB) ...", flush=True)
    tok = GPT2TokenizerFast.from_pretrained("gpt2")
    model = GPT2LMHeadModel.from_pretrained("gpt2")
    model.eval()
    return tok, model


def perplexity(text, tok, model):
    text = (text or "").strip()
    if not text:
        return float("nan")
    ids = tok(text, return_tensors="pt")["input_ids"][:, :1024]
    if ids.shape[1] < 2:
        return float("nan")
    with torch.no_grad():
        loss = model(ids, labels=ids).loss
    return torch.exp(loss).item()


def features(text, tok, model):
    text = (text or "").strip()
    return {
        "wc": len(text.split()),
        "fk_ease": textstat.flesch_reading_ease(text) if text else float("nan"),
        "fk_grade": textstat.flesch_kincaid_grade(text) if text else float("nan"),
        "perplexity": perplexity(text, tok, model),
    }


def build_exp1(tok, model):
    rows = list(csv.DictReader(open(EXP1_STIM)))
    versions = [
        ("original",      "original_response"),
        ("LLM_rewrite",   "LLM_rewrite"),
        ("human_rewrite", "human_rewrite"),
    ]
    out = []
    for i, r in enumerate(rows):
        for version, col in versions:
            f = features(r[col], tok, model)
            out.append({
                "stimulus_id": r["post_id"],
                "domain": r["domain"],
                "version": version,
                **f,
            })
        if (i + 1) % 20 == 0:
            print(f"    exp1 {i + 1}/{len(rows)} items", flush=True)
    return out


def build_exp3(tok, model):
    rows = list(csv.DictReader(open(EXP3_STIM)))
    versions = [
        ("original", "original_response"),
        ("rewrite",  "rewrite"),
    ]
    out = []
    for i, r in enumerate(rows):
        for version, col in versions:
            f = features(r[col], tok, model)
            out.append({
                "stimulus_id": r["item_id"],
                "explanation_type": r["explanation_type"],
                "domain": r["domain"],
                "version": version,
                **f,
            })
        if (i + 1) % 20 == 0:
            print(f"    exp3 {i + 1}/{len(rows)} items", flush=True)
    return out


def write_csv(rows, path):
    fields = list(rows[0].keys())
    with open(path, "w", newline="") as fh:
        w = csv.DictWriter(fh, fieldnames=fields)
        w.writeheader()
        w.writerows(rows)
    print(f"  wrote {len(rows)} rows -> {path}", flush=True)


def main():
    tok, model = load_gpt2()
    print("Exp 1 ...", flush=True)
    write_csv(build_exp1(tok, model), EXP1_OUT)
    print("Exp 3 ...", flush=True)
    write_csv(build_exp3(tok, model), EXP3_OUT)
    print("DONE", flush=True)


if __name__ == "__main__":
    main()
