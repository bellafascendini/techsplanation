"""Generate the Study 1 LLM rewrites.

Reads the 96 original explanations and writes one Claude Opus 4.6 rewrite of
each into the LLM_rewrite column of the same file. Rows that already hold a
rewrite are skipped, so an interrupted run can be resumed.

Unlike Studies 2 and 3, this script applies no automated word-count check: the
length constraint is stated in the prompt only, and the retry loop covers API
errors alone (up to RETRY_LIMIT attempts).

The stimulus file is not redistributed with this repository (see the README),
so this script is included as a record of how the rewrites were produced.

Requires: pip install anthropic
Reads the API key from the ANTHROPIC_API_KEY environment variable.
"""

import csv
import os
import time

import anthropic

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
STIMULI_FILE = os.path.join(SCRIPT_DIR, '..', 'stimuli', 'exp1_stimuli.csv')

MODEL = 'claude-opus-4-6'
RETRY_LIMIT = 5
RETRY_DELAY = 10  # seconds between retries

REWRITE_PROMPT = (
    "Please rewrite the following text in your own words, the way you would write it, "
    "without preserving the original author's voice. However, you should NOT change the "
    "arguments, reasoning, or conclusions. Please keep the length of your rewritten text "
    "to within 5 words of the original.\n\n"
    "{text}"
)


def count_words(text):
    return len(text.strip().split())


def rewrite(client, text):
    """Return one rewrite of `text`, retrying only on API errors."""
    prompt = REWRITE_PROMPT.format(text=text)
    for attempt in range(1, RETRY_LIMIT + 1):
        try:
            message = client.messages.create(
                model=MODEL,
                max_tokens=1024,
                messages=[{'role': 'user', 'content': prompt}],
            )
            return message.content[0].text.strip()
        except Exception as e:
            print(f"  Attempt {attempt} failed: {e}")
            if attempt < RETRY_LIMIT:
                time.sleep(RETRY_DELAY)
    return None


def main():
    api_key = os.environ.get('ANTHROPIC_API_KEY')
    if not api_key:
        raise SystemExit('ANTHROPIC_API_KEY environment variable not set.')

    client = anthropic.Anthropic(api_key=api_key)

    with open(STIMULI_FILE, newline='', encoding='utf-8') as f:
        rows = list(csv.DictReader(f))
    fieldnames = list(rows[0].keys()) if rows else []

    total = len(rows)
    rewrote = failed = 0

    for i, row in enumerate(rows):
        post_id = row['post_id']
        original = row['original_response'].strip()

        if row.get('LLM_rewrite', '').strip():
            print(f"[{i + 1}/{total}] {post_id} — skipped (already rewritten)")
            continue

        print(f"[{i + 1}/{total}] {post_id} ({count_words(original)} words) ...",
              end=' ', flush=True)
        result = rewrite(client, original)

        if result:
            row['LLM_rewrite'] = result
            rewrote += 1
            print(f"done ({count_words(result)} words)")
        else:
            failed += 1
            print("FAILED — leaving blank")

        # Save after every rewrite, so an interrupted run loses at most one.
        with open(STIMULI_FILE, 'w', newline='', encoding='utf-8') as f:
            writer = csv.DictWriter(f, fieldnames=fieldnames)
            writer.writeheader()
            writer.writerows(rows)

        time.sleep(0.5)  # stay within rate limits

    print(f"\nRewrote {rewrote} of {total} explanations; {failed} failed.")


if __name__ == '__main__':
    main()
