"""
BERTScore F1 between each Study 1 original explanation and its LLM rewrite.
Requires the explanation texts, which are not included in this repository.
Input (STIMULI) columns: domain, post_id, question, original_response, LLM_rewrite.
Computed with Python 3.11.13, bert-score 0.3.13, transformers 5.3.0, torch 2.10.0.
"""
import os
import pandas as pd
from bert_score import score

IN  = os.environ.get("STIMULI", "exp1_stimuli.csv")
OUT = os.environ.get("BERTSCORE_OUT", "exp1_bertscore.csv")

df = pd.read_csv(IN)
print(f"Loaded {len(df)} items from {IN}")

P, R, F1 = score(
    cands=df["LLM_rewrite"].astype(str).tolist(),
    refs=df["original_response"].astype(str).tolist(),
    model_type="roberta-large",
    num_layers=17,
    verbose=True,
)
df["bertscore_P"]  = P.tolist()
df["bertscore_R"]  = R.tolist()
df["bertscore_F1"] = F1.tolist()

cols = ["post_id", "domain", "question", "bertscore_P", "bertscore_R", "bertscore_F1"]
df[cols].to_csv(OUT, index=False)
print(f"\nWrote {len(df)} rows to {OUT}\n")

print("=== BERTScore F1 overall ===")
print(df["bertscore_F1"].agg(["mean", "std", "min", "max"]).round(3).to_string())
print("\n=== by domain (mean F1) ===")
print(df.groupby("domain")["bertscore_F1"].mean().round(3).to_string())
