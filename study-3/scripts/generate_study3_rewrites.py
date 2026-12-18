"""Generate the Study 3 LLM rewrites.

For each expert explanation, verbal or written, calls Claude Opus 4.7 with the
same rewrite prompt used in Study 2 and writes one combined long-format CSV
with an explanation_type column and one row per original.

Each rewrite must fall within TOLERANCE words of its original and within
WC_MIN-WC_MAX words overall. A rewrite that fails either check is requested
again, up to MAX_ATTEMPTS times; each retry states the previous word count and
the target range, which takes fewer attempts than repeating the same prompt. All
Study 3 originals already fall inside 50-300 words (verbal 57-295, written
51-283), so the 50-300 limit applies only to the rewrites. Completed items are
skipped, so an interrupted run can be resumed.

The stimulus files are not redistributed with this repository (see the README),
so this script is included as a record of how the rewrites were produced.

Requires: pip install anthropic
Reads the API key from the ANTHROPIC_API_KEY environment variable.
"""

import csv
import os
import time
from pathlib import Path

MODEL = 'claude-opus-4-7'

REWRITE_PROMPT = (
    "Please rewrite the following text in your own words, the way you would "
    "write it, without preserving the original author's voice. However, you "
    "should NOT change the arguments, reasoning, or conclusions. Please keep "
    "the length of your rewritten text to within 5 words of the original."
)

MAX_ATTEMPTS = 15
TOLERANCE = 5
WC_MIN, WC_MAX = 50, 300

SCRIPT_DIR = Path(__file__).resolve().parent
STIM_DIR = (SCRIPT_DIR / '..' / 'stimuli').resolve()

INPUTS = {
    'verbal': STIM_DIR / 'exp3_stimuli_verbal_explanations.csv',
    'written': STIM_DIR / 'exp3_stimuli_written_explanations.csv',
}
OUTPUT_CSV = STIM_DIR / 'exp3_verbal_written_rewrites.csv'

FIELDNAMES = ['item_id', 'explanation_type', 'link', 'domain', 'question',
              'model', 'original_response', 'original_wc',
              'rewrite', 'rewrite_wc', 'wc_diff', 'attempts', 'status']


def count_words(text):
    return len(text.strip().split())


def build_user_message(original_text, prev_wc=None, orig_wc=None):
    """The prompt plus the text; retries add a word-count feedback line."""
    msg = REWRITE_PROMPT + f"\n\nText to rewrite:\n{original_text}"
    if prev_wc is not None and orig_wc is not None:
        direction = 'shorter' if prev_wc - orig_wc > 0 else 'longer'
        msg += (
            f"\n\n(Your previous rewrite was {prev_wc} words; the original is "
            f"{orig_wc} words. Please try again and make your new rewrite "
            f"{direction}. Target: {orig_wc - TOLERANCE}-{orig_wc + TOLERANCE} words.)"
        )
    return msg


def call_claude(client, user_msg):
    resp = client.messages.create(
        model=MODEL,
        max_tokens=2048,
        messages=[{'role': 'user', 'content': user_msg}],
    )
    return resp.content[0].text.strip()


def rewrite_with_retries(client, original_text):
    orig_wc = count_words(original_text)
    last_text, last_wc = '', 0
    for attempt in range(1, MAX_ATTEMPTS + 1):
        user_msg = build_user_message(
            original_text,
            prev_wc=last_wc if attempt > 1 else None,
            orig_wc=orig_wc if attempt > 1 else None,
        )
        try:
            text = call_claude(client, user_msg)
        except Exception as e:
            print(f'    attempt {attempt}: API error {e!r}')
            time.sleep(2)
            continue
        wc = count_words(text)
        in_tol = abs(wc - orig_wc) <= TOLERANCE
        in_abs = WC_MIN <= wc <= WC_MAX
        print(f'    attempt {attempt}: wc={wc} diff={wc - orig_wc:+d}'
              f' tol_ok={in_tol} abs_ok={in_abs}')
        last_text, last_wc = text, wc
        if in_tol and in_abs:
            return text, wc, attempt, 'ok'
    return last_text, last_wc, MAX_ATTEMPTS, 'out_of_range'


def load_stimuli():
    items = []
    for explanation_type, path in INPUTS.items():
        with open(path, newline='', encoding='utf-8') as f:
            rows = list(csv.DictReader(f))
        for i, r in enumerate(rows):
            original = (r.get('original') or '').strip()
            if not original:
                continue
            items.append({
                'item_id': f'{explanation_type}_{i:03d}',
                'explanation_type': explanation_type,
                'link': r.get('link', ''),
                'domain': r.get('domain', ''),
                'question': r.get('question', ''),
                'original_response': original,
                'original_wc': count_words(original),
            })
    return items


def main():
    key = 'ANTHROPIC_API_KEY'
    if not os.getenv(key):
        raise SystemExit(f'{key} environment variable not set.')

    from anthropic import Anthropic
    client = Anthropic(api_key=os.environ[key], timeout=300.0)

    items = load_stimuli()
    print(f'Loaded {len(items)} originals')
    for et in INPUTS:
        n = sum(1 for it in items if it['explanation_type'] == et)
        print(f'  {et:8s}: {n}')

    # Skip rewrites that are already in the output file.
    out_rows = []
    done = set()
    if OUTPUT_CSV.exists():
        with open(OUTPUT_CSV, newline='', encoding='utf-8') as f:
            for r in csv.DictReader(f):
                out_rows.append(r)
                done.add(r['item_id'])
        print(f'Resuming: {len(done)} item(s) already done\n')

    def write_csv():
        with open(OUTPUT_CSV, 'w', newline='', encoding='utf-8') as f:
            w = csv.DictWriter(f, fieldnames=FIELDNAMES)
            w.writeheader()
            w.writerows(out_rows)

    print(f'Rewriting {len(items)} originals (remaining: {len(items) - len(done)})\n')

    for it in items:
        if it['item_id'] in done:
            print(f"[{it['item_id']}] skip (already done)")
            continue
        print(f"[{it['item_id']}] {it['domain']} (orig={it['original_wc']}w)")
        text, wc, attempts, status = rewrite_with_retries(client, it['original_response'])
        print(f"  -> {status} after {attempts} attempt(s);"
              f" rewrite_wc={wc} diff={wc - it['original_wc']:+d}\n")

        out_rows.append({
            'item_id': it['item_id'],
            'explanation_type': it['explanation_type'],
            'link': it['link'],
            'domain': it['domain'],
            'question': it['question'],
            'model': MODEL,
            'original_response': it['original_response'],
            'original_wc': it['original_wc'],
            'rewrite': text,
            'rewrite_wc': wc,
            'wc_diff': wc - it['original_wc'],
            'attempts': attempts,
            'status': status,
        })
        done.add(it['item_id'])
        write_csv()  # save after every rewrite

    write_csv()

    n_ok = sum(1 for r in out_rows if r['status'] == 'ok')
    print(f'\nWrote {len(out_rows)} rows to {OUTPUT_CSV}')
    print(f'  in-range:    {n_ok}')
    print(f'  out-of-range after {MAX_ATTEMPTS} retries: {len(out_rows) - n_ok}')


if __name__ == '__main__':
    main()
