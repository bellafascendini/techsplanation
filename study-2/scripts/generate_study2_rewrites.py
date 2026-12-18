"""Generate the Study 2 LLM rewrites.

For each of the 48 original explanations, calls Claude Opus 4.7, GPT-5.5, and
Gemini 3.1 Pro Preview with the study's rewrite prompt and writes one
long-format row per (explanation, model): 48 x 3 = 144 rows.

Each rewrite must fall within TOLERANCE words of its original and within
WC_MIN-WC_MAX words overall. A rewrite that fails either check is requested
again, up to MAX_ATTEMPTS times; each retry states the previous word count and
the target range, which takes fewer attempts than repeating the same prompt.
Completed rewrites are skipped, so an interrupted run can be resumed.

The stimulus file is not redistributed with this repository (see the README),
so this script is included as a record of how the rewrites were produced.

Requires: pip install anthropic openai google-genai
Reads API keys from the ANTHROPIC_API_KEY, OPENAI_API_KEY,
and GEMINI_API_KEY environment variables.
"""

import csv
import os
import sys
import time

MODELS = {
    'claude': 'claude-opus-4-7',
    'gemini': 'gemini-3.1-pro-preview',
    'openai': 'gpt-5.5',
}

REWRITE_PROMPT = (
    "Please rewrite the following text in your own words, the way you would "
    "write it, without preserving the original author's voice. However, you "
    "should NOT change the arguments, reasoning, or conclusions. Please keep "
    "the length of your rewritten text to within 5 words of the original."
)

MAX_ATTEMPTS = 15
TOLERANCE = 5
WC_MIN, WC_MAX = 50, 300

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
INPUT_CSV = os.path.normpath(os.path.join(SCRIPT_DIR, '..', 'stimuli',
                                          'exp2_stimuli_original_cleaned.csv'))
OUTPUT_CSV = os.path.normpath(os.path.join(SCRIPT_DIR, '..', 'stimuli',
                                           'exp2_stimuli_rewrites.csv'))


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
            f"{direction}. Target: {orig_wc - TOLERANCE}–{orig_wc + TOLERANCE} words.)"
        )
    return msg


def call_claude(client, user_msg):
    resp = client.messages.create(
        model=MODELS['claude'],
        max_tokens=2048,
        messages=[{'role': 'user', 'content': user_msg}],
    )
    return resp.content[0].text.strip()


def call_openai(client, user_msg):
    resp = client.chat.completions.create(
        model=MODELS['openai'],
        messages=[{'role': 'user', 'content': user_msg}],
    )
    return resp.choices[0].message.content.strip()


def call_gemini(client, user_msg):
    resp = client.models.generate_content(
        model=MODELS['gemini'],
        contents=user_msg,
    )
    return resp.text.strip()


CALLERS = {
    'claude': call_claude,
    'openai': call_openai,
    'gemini': call_gemini,
}


def rewrite_with_retries(model_key, client, original_text):
    orig_wc = count_words(original_text)
    last_text, last_wc = '', 0
    for attempt in range(1, MAX_ATTEMPTS + 1):
        user_msg = build_user_message(
            original_text,
            prev_wc=last_wc if attempt > 1 else None,
            orig_wc=orig_wc if attempt > 1 else None,
        )
        try:
            text = CALLERS[model_key](client, user_msg)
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


def make_clients():
    from anthropic import Anthropic
    from openai import OpenAI
    from google import genai

    # 5-minute per-request timeout so a stalled connection cannot hang the run.
    return {
        'claude': Anthropic(api_key=os.environ['ANTHROPIC_API_KEY'],
                            timeout=300.0),
        'openai': OpenAI(api_key=os.environ['OPENAI_API_KEY'],
                         timeout=300.0),
        'gemini': genai.Client(api_key=os.environ['GEMINI_API_KEY'],
                               http_options={'timeout': 300_000}),  # milliseconds
    }


def main():
    required = ['ANTHROPIC_API_KEY',
                'OPENAI_API_KEY',
                'GEMINI_API_KEY']
    missing = [v for v in required if not os.getenv(v)]
    if missing:
        sys.exit(f'Missing environment variables: {", ".join(missing)}')

    clients = make_clients()

    with open(INPUT_CSV, newline='', encoding='utf-8') as f:
        rows = list(csv.DictReader(f))

    fieldnames = ['domain', 'post_id', 'question', 'model_alias', 'model',
                  'original_response', 'original_wc',
                  'rewrite', 'rewrite_wc', 'wc_diff',
                  'attempts', 'status']

    # Skip rewrites that are already in the output file.
    out_rows = []
    done = set()
    if os.path.exists(OUTPUT_CSV):
        with open(OUTPUT_CSV, newline='', encoding='utf-8') as f:
            for r in csv.DictReader(f):
                out_rows.append(r)
                done.add((r['post_id'], r['model_alias']))
        print(f'Resuming: {len(done)} cell(s) already done\n')

    total_cells = len(rows) * 3
    print(f'Rewriting {len(rows)} explanations × 3 models = {total_cells} cells '
          f'(remaining: {total_cells - len(done)})')
    print(f'Models: {MODELS}\n')

    def write_csv():
        with open(OUTPUT_CSV, 'w', newline='', encoding='utf-8') as f:
            writer = csv.DictWriter(f, fieldnames=fieldnames)
            writer.writeheader()
            writer.writerows(out_rows)

    for r in rows:
        post_id = r['post_id']
        original = r['original_response']
        orig_wc = count_words(original)

        for model_key in ['claude', 'openai', 'gemini']:
            if (post_id, model_key) in done:
                print(f'[{post_id}] {model_key}: skip (already done)')
                continue
            print(f'[{post_id}] {model_key} (orig={orig_wc}w)')
            text, wc, attempts, status = rewrite_with_retries(
                model_key, clients[model_key], original,
            )
            print(f'  -> {status} after {attempts} attempt(s); '
                  f'rewrite_wc={wc} diff={wc - orig_wc:+d}\n')

            out_rows.append({
                'domain': r['domain'],
                'post_id': post_id,
                'question': r['question'],
                'model_alias': model_key,
                'model': MODELS[model_key],
                'original_response': original,
                'original_wc': orig_wc,
                'rewrite': text,
                'rewrite_wc': wc,
                'wc_diff': wc - orig_wc,
                'attempts': attempts,
                'status': status,
            })
            done.add((post_id, model_key))
            write_csv()  # save after every rewrite

    write_csv()

    n_ok = sum(1 for r in out_rows if r['status'] == 'ok')
    print(f'Wrote {len(out_rows)} rows to {OUTPUT_CSV}')
    print(f'  in-range:    {n_ok}')
    print(f'  out-of-range after {MAX_ATTEMPTS} retries: {len(out_rows) - n_ok}')


if __name__ == '__main__':
    main()
