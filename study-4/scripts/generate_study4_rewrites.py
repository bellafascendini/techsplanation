"""Generate the Study 4 LLM rewrites.

For each of the 56 written expert explanations from Study 3, asks Claude Opus 4.7
for one rewrite with fewer long words (--level -60) or more long words
(--level 20). Long words are words with seven or more letters (cf. LIWC-22
BigWords). The prompt, followed by "Text to rewrite:" and the original, is:

    About {current}% of the words in the text below are long words (words with
    seven or more letters). Please rewrite the following text, trying to
    {increase|decrease} the proportion of long words by {level}% (to about
    {target}%). However, you should NOT change the arguments, reasoning, or
    conclusions. Please keep the length of your rewritten text to within 5
    words of the original.

{current} is the original's share of long words and {target} = {current} x
(1 + level / 100), both rounded. Every request is independent and starts from the
original. A rewrite is accepted if it is within 5 words of the original (and
within 50-300 words); otherwise the request is repeated, up to 15 times, with a
note giving the previous length and the target range. It must also move the
share of long words in the requested direction; otherwise it is regenerated, up
to 5 times.

The stimulus files are not redistributed with this repository (see the README),
so this script is included as a record of how the rewrites were produced.

Requires: pip install anthropic, and the ANTHROPIC_API_KEY environment variable.
Usage:
  python generate_study4_rewrites.py --level -60
  python generate_study4_rewrites.py --level 20
Output: ../stimuli/study4_rewrites_{minus60,plus20}.csv
"""

import argparse
import csv
import re
import sys
import time
from pathlib import Path

import anthropic

MODEL = 'claude-opus-4-7'
MAX_TOKENS = 2048
TOLERANCE = 5
WC_MIN, WC_MAX = 50, 300
LENGTH_ATTEMPTS = 15
DIRECTION_ATTEMPTS = 5

STIM_DIR = (Path(__file__).resolve().parent / '..' / 'stimuli').resolve()
DEFAULT_STIMULI = STIM_DIR / 'exp3_verbal_written_rewrites.csv'

PROMPT = (
    "About {current}% of the words in the text below are long words "
    "(words with seven or more letters). Please rewrite the following "
    "text, trying to {direction} the proportion of long words by {level}% "
    "(to about {target}%). "
    "However, you should NOT change the arguments, reasoning, or conclusions. "
    "Please keep the length of your rewritten text to within 5 words of the original."
)

FIELDNAMES = ['item_id', 'domain', 'question', 'level', 'model', 'original_wc',
              'original_bigwords', 'target_bigwords', 'original', 'rewrite', 'rewrite_wc',
              'wc_diff', 'rewrite_bigwords', 'attempts', 'status']

WORD_RE = re.compile(r"[A-Za-z]+(?:['’][A-Za-z]+)*")


def count_words(text):
    return len(text.strip().split())


def bigwords_share(text):
    words = WORD_RE.findall(text)
    if not words:
        return 0.0
    n_long = sum(1 for w in words if len(w.replace("'", '').replace('’', '')) >= 7)
    return 100.0 * n_long / len(words)


def load_items(path):
    """The written expert explanations from Study 3."""
    with open(path, newline='', encoding='utf-8') as f:
        rows = [r for r in csv.DictReader(f) if r['explanation_type'] == 'written']
    rows.sort(key=lambda r: r['item_id'])
    return [{'item_id': r['item_id'], 'domain': r['domain'], 'question': r['question'],
             'original': r['original_response'].strip()} for r in rows]


def build_prompt(original, level, note=None):
    orig_bw = bigwords_share(original)
    msg = (PROMPT.format(current=round(orig_bw), level=abs(level),
                         direction='increase' if level > 0 else 'decrease',
                         target=round(orig_bw * (1 + level / 100)))
           + f'\n\nText to rewrite:\n{original}')
    if note:
        msg += f'\n\n({note})'
    return msg


def length_note(wc, orig_wc):
    direction = 'shorter' if wc > orig_wc else 'longer'
    return (f'Your previous rewrite was {wc} words; the original is {orig_wc} '
            f'words. Please try again and make your new rewrite {direction}. Target: '
            f'{orig_wc - TOLERANCE}-{orig_wc + TOLERANCE} words.')


def call_claude(client, user_msg):
    for wait in (5, 15, 45, 90):
        try:
            resp = client.messages.create(model=MODEL, max_tokens=MAX_TOKENS,
                                          messages=[{'role': 'user', 'content': user_msg}])
            text = ''.join(b.text for b in resp.content if b.type == 'text').strip()
            return text, resp.stop_reason
        except (anthropic.RateLimitError, anthropic.APIConnectionError):
            pass
        except anthropic.APIStatusError as e:
            if e.status_code < 500:
                raise
        time.sleep(wait)
    raise RuntimeError('API request failed after repeated retries')


def generate_one(client, item, level):
    """Repeat with length feedback until the length rule is met."""
    orig_wc = count_words(item['original'])
    note, first = None, None
    for attempt in range(1, LENGTH_ATTEMPTS + 1):
        text, stop_reason = call_claude(client, build_prompt(item['original'], level, note))
        wc, bw = count_words(text), bigwords_share(text)
        result = dict(text=text, wc=wc, bw=bw, attempts=attempt)
        if stop_reason == 'refusal' or not text:
            return {**result, 'status': 'refused_or_empty'}
        if abs(wc - orig_wc) <= TOLERANCE and WC_MIN <= wc <= WC_MAX:
            return {**result, 'status': 'ok'}
        first = first or result
        note = length_note(wc, orig_wc)
    return {**first, 'attempts': LENGTH_ATTEMPTS, 'status': 'length_out_of_range'}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--level', type=int, required=True, help='e.g. -60 or 20')
    ap.add_argument('--stimuli', type=Path, default=DEFAULT_STIMULI)
    args = ap.parse_args()
    level = args.level
    tag = f'plus{level}' if level > 0 else f'minus{-level}'
    out_csv = STIM_DIR / f'study4_rewrites_{tag}.csv'

    items = load_items(args.stimuli)
    rows = []
    if out_csv.exists():
        with open(out_csv, newline='', encoding='utf-8') as f:
            rows = list(csv.DictReader(f))
    done = {r['item_id'] for r in rows}

    def save():
        rows.sort(key=lambda r: r['item_id'])
        with open(out_csv, 'w', newline='', encoding='utf-8') as f:
            w = csv.DictWriter(f, fieldnames=FIELDNAMES)
            w.writeheader()
            w.writerows(rows)

    client = anthropic.Anthropic(timeout=300.0, max_retries=3)
    for it in items:
        if it['item_id'] in done:
            continue
        orig_wc, orig_bw = count_words(it['original']), bigwords_share(it['original'])
        for k in range(1, DIRECTION_ATTEMPTS + 1):
            res = generate_one(client, it, level)
            if res['status'] != 'ok':
                status = res['status']
                continue
            if (res['bw'] > orig_bw) if level > 0 else (res['bw'] < orig_bw):
                status = 'ok' if k == 1 else f'ok_after_{k}_tries'
                break
            status = 'wrong_direction'
        rows.append({
            'item_id': it['item_id'], 'domain': it['domain'], 'question': it['question'],
            'level': level, 'model': MODEL, 'original_wc': orig_wc,
            'original_bigwords': round(orig_bw, 2),
            'target_bigwords': round(orig_bw * (1 + level / 100), 2),
            'original': it['original'], 'rewrite': res['text'], 'rewrite_wc': res['wc'],
            'wc_diff': res['wc'] - orig_wc, 'rewrite_bigwords': round(res['bw'], 2),
            'attempts': res['attempts'], 'status': status,
        })
        save()
        print(f"[{it['item_id']}] {status}: {res['bw']:.1f}% long words, "
              f"{res['wc'] - orig_wc:+d} words")
    n_ok = sum(1 for r in rows if r['status'].startswith('ok'))
    print(f'Wrote {len(rows)} rewrites to {out_csv} ({n_ok} passed both rules).')


if __name__ == '__main__':
    sys.exit(main())
