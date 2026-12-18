"""
Study 1 human rewrites: writes the LIWC-22 input file and computes BERTScore F1
between each original explanation and its human rewrite.
Requires the explanation texts, which are not included in this repository.
Input (STIMULI) columns: domain, post_id, question, original_response, human_rewrite.
Computed with Python 3.11.13, bert-score 0.3.13, transformers 5.3.0, torch 2.10.0.
"""
import os
import pandas as pd
from bert_score import score

IN       = os.environ.get("STIMULI", "exp1_stimuli.csv")
LIWC_OUT = os.environ.get("LIWC_INPUT_OUT", "exp1_human_rewrite_LIWC_input.csv")
BS_OUT   = os.environ.get("BERTSCORE_OUT", "exp1_bertscore_human.csv")

df = pd.read_csv(IN)
print(f"Loaded {len(df)} stimuli from {IN}")

# LIWC-22 input
liwc_in = pd.DataFrame({
    "domain": df["domain"],
    "post_id": df["post_id"],
    "question": df["question"],
    "ColumnID": "human_rewrite",
    "Text": df["human_rewrite"],
})
liwc_in.to_csv(LIWC_OUT, index=False)
print(f"Wrote LIWC input for {len(liwc_in)} human rewrites to {LIWC_OUT}")

# BERTScore
P, R, F1 = score(
    cands=df["human_rewrite"].tolist(),
    refs=df["original_response"].tolist(),
    model_type="roberta-large",
    num_layers=17,
    verbose=True,
)
out = df[["domain", "post_id", "question"]].copy()
out["bertscore_P"] = P.tolist()
out["bertscore_R"] = R.tolist()
out["bertscore_F1"] = F1.tolist()
out.to_csv(BS_OUT, index=False)
print(f"\nWrote {len(out)} rows to {BS_OUT}")
print("\n=== original vs human-rewrite BERTScore F1 ===")
print(out["bertscore_F1"].agg(["mean", "std", "min", "max"]).round(3).to_string())
