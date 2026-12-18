"""
Text features of the Study 4 explanations: word count, Flesch reading ease,
Flesch-Kincaid grade, GPT-2 perplexity (first 1024 tokens), and BERTScore
(roberta-large, layer 17) of each rewrite against its original. Optionally
strips the text columns from the LIWC-22 output.
Requires the explanation texts, which are not included in this repository.
Inputs: REWRITES_MINUS60, REWRITES_PLUS20 (output of generate_study4_rewrites.py;
columns item_id, domain, model, original, rewrite, original_wc, rewrite_wc,
wc_diff, attempts, status) and, optionally, LIWC_RESULTS (LIWC-22 output with
item_id, domain, ColumnID, Text and the LIWC columns).
Outputs: study4_readability.csv, study4_bertscore.csv, study4_liwc.csv in OUT_DIR.
Computed with Python 3.11.13, textstat 0.7.13, bert-score 0.3.12,
transformers 4.29.2, torch 2.6.0.
"""
import os
from pathlib import Path

import pandas as pd
import textstat
import torch
from bert_score import score
from transformers import GPT2LMHeadModel, GPT2TokenizerFast

M60 = os.environ.get("REWRITES_MINUS60", "study4_rewrites_minus60.csv")
P20 = os.environ.get("REWRITES_PLUS20", "study4_rewrites_plus20.csv")
LIWC = os.environ.get("LIWC_RESULTS")
OUT = Path(os.environ.get("OUT_DIR", "../text_features"))


def read_rewrites(f):
    df = pd.read_csv(f).sort_values("item_id").reset_index(drop=True)
    for c in ("original", "rewrite"):  # line breaks as "\n"
        df[c] = df[c].str.replace("\r\n", "\n").str.replace("\r", "\n")
    return df


rw = {v: read_rewrites(f) for v, f in [("minus60", M60), ("plus20", P20)]}
assert (rw["minus60"]["item_id"] == rw["plus20"]["item_id"]).all()
assert (rw["minus60"]["original"] == rw["plus20"]["original"]).all()
texts = rw["minus60"][["item_id", "domain", "original"]].assign(
    minus60=rw["minus60"]["rewrite"], plus20=rw["plus20"]["rewrite"])

tok = GPT2TokenizerFast.from_pretrained("gpt2")
gpt2 = GPT2LMHeadModel.from_pretrained("gpt2").eval()


def perplexity(text):
    ids = tok(text, return_tensors="pt")["input_ids"][:, :1024]
    with torch.no_grad():
        return torch.exp(gpt2(ids, labels=ids).loss).item()


rows = []
for r in texts.itertuples():
    for v in ["original", "minus60", "plus20"]:
        t = getattr(r, v).strip()
        rows.append({"stimulus_id": r.item_id, "domain": r.domain, "version": v,
                     "wc": len(t.split()), "fk_ease": textstat.flesch_reading_ease(t),
                     "fk_grade": textstat.flesch_kincaid_grade(t), "perplexity": perplexity(t)})
pd.DataFrame(rows).to_csv(OUT / "study4_readability.csv", index=False)

bert = []
for v, df in rw.items():
    P, R, F1 = score(cands=df["rewrite"].astype(str).tolist(),
                     refs=df["original"].astype(str).tolist(),
                     model_type="roberta-large", num_layers=17, verbose=False)
    bert.append(df[["item_id", "domain", "model", "original_wc", "rewrite_wc", "wc_diff",
                    "attempts", "status"]]
                .rename(columns={"item_id": "stimulus_id"})
                .assign(version=v, bertscore_P=P.tolist(), bertscore_R=R.tolist(),
                        bertscore_F1=F1.tolist()))
bert = pd.concat(bert)
cols = ["stimulus_id", "domain", "version"] + [c for c in bert.columns
                                               if c not in ("stimulus_id", "domain", "version")]
bert[cols].sort_values(["stimulus_id", "version"]).to_csv(OUT / "study4_bertscore.csv", index=False)
print(bert.groupby("version")["bertscore_F1"].mean().round(3))

if LIWC:
    liwc = pd.read_csv(LIWC)
    first = liwc.columns.get_loc("Segment")
    keep = ["item_id", "domain", "ColumnID"] + list(liwc.columns[first:])
    liwc = (liwc.loc[liwc["ColumnID"].isin(["original", "minus60", "plus20"]), keep]
            .rename(columns={"item_id": "stimulus_id"})
            .sort_values(["stimulus_id", "ColumnID"]))
    assert not any(c in liwc.columns for c in ("Text", "question", "original", "rewrite"))
    liwc.to_csv(OUT / "study4_liwc.csv", index=False)
    print(liwc.groupby("ColumnID")["BigWords"].mean().round(1))
