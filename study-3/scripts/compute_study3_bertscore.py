"""
BERTScore F1 between each Study 3 original explanation and its LLM rewrite.
Requires the explanation texts, which are not included in this repository.
Input (STIMULI) columns: item_id, explanation_type, domain, question,
original_wc, rewrite_wc, original_response, rewrite.
Computed with Python 3.11.13, bert-score 0.3.13, transformers 5.3.0, torch 2.10.0.
"""
import os
import pandas as pd
from bert_score import score

IN  = os.environ.get("STIMULI", "exp3_verbal_written_rewrites.csv")
OUT = os.environ.get("BERTSCORE_OUT", "exp3_bertscore.csv")

df = pd.read_csv(IN)
print(f"Loaded {len(df)} items from {IN}")

P, R, F1 = score(
    cands=df["rewrite"].tolist(),
    refs=df["original_response"].tolist(),
    model_type="roberta-large",
    num_layers=17,
    verbose=True,
)
df["bertscore_P"]  = P.tolist()
df["bertscore_R"]  = R.tolist()
df["bertscore_F1"] = F1.tolist()

cols = ["item_id","explanation_type","domain","question","original_wc","rewrite_wc",
        "bertscore_P","bertscore_R","bertscore_F1"]
df[cols].to_csv(OUT, index=False)
print(f"\nWrote {len(df)} rows to {OUT}\n")

print("=== BERTScore F1 by explanation_type ===")
print(df.groupby("explanation_type")["bertscore_F1"]
        .agg(["mean","std","min","max"]).round(3).to_string())
print("\n=== overall ===")
print(df["bertscore_F1"].agg(["mean","std","min","max"]).round(3).to_string())
print("\n=== by explanation_type x domain (mean F1) ===")
print(df.groupby(["explanation_type","domain"])["bertscore_F1"]
        .mean().round(3).to_string())
