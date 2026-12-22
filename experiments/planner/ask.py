#!/usr/bin/env python3
"""Put the quiz to a language model in small batches, several times.

    ask.py QUIZ_DIR LANGUAGE OUT_DIR RUNS STYLE... [--model M] [--jobs N]

The model has no tools and sees one version of each rule. The key stays
with the scorer. A model stands in for a reader here. It is not a person.
"""
import argparse, re, subprocess, tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ASK = ('Answer each numbered question only from the rule and the facts given for it. '
       'Do not use outside knowledge of the law. If only an opening statement is given instead of a rule, guess. '
       'For each question write one short line of working, then a line "ANSWER n yes" or "ANSWER n no".\n\n')

def main():
    p = argparse.ArgumentParser(); p.add_argument('quiz', type=Path); p.add_argument('language'); p.add_argument('out', type=Path)
    p.add_argument('runs', type=int); p.add_argument('styles', nargs='+'); p.add_argument('--model', default='claude-haiku-5-5')
    p.add_argument('--jobs', type=int, default=6); p.add_argument('--size', type=int, default=9); a = p.parse_args()
    a.out.mkdir(parents=True, exist_ok=True)
    jobs = []
    for style in a.styles:
        for sheet in (0, 1):
            head, *items = re.split(r'(?m)^(?=## \d+$)', (a.quiz / f'{a.language}-{style}-{sheet}.md').read_text('utf-8'))
            for run in range(a.runs):
                for k in range(0, len(items), a.size): jobs.append((style, sheet, run, k, ASK + head + ''.join(items[k:k + a.size])))
    def ask(job):
        wanted = len(re.findall(r'(?m)^## \d+$', job[4]))
        for _ in range(3):  # an empty or cut reply is a failed call, not a wrong answer
            with tempfile.TemporaryDirectory() as empty:
                r = subprocess.run(['claude', '-p', '--model', a.model, '--tools', '', '--no-session-persistence', '--safe-mode'], input=job[4],
                                   capture_output=True, text=True, timeout=280, cwd=empty)
            found = re.findall(r'ANSWER\W+(\d+)\W+(yes|no)', r.stdout, re.I)
            if len(found) == wanted: break
        return found
    with ThreadPoolExecutor(a.jobs) as pool: answers = list(pool.map(ask, jobs))
    sheets = {}
    for (style, sheet, run, _, _), found in zip(jobs, answers): sheets.setdefault((style, sheet, run), []).extend(found)
    for (style, sheet, run), found in sheets.items():
        d = a.out / f'run{run}'; d.mkdir(exist_ok=True)
        (d / f'{a.language}-{style}-{sheet}.txt').write_text(''.join(f'{n} {x.lower()}\n' for n, x in found))
    print(len(jobs), 'calls', {k: len(v) for k, v in sheets.items()})
if __name__ == '__main__': main()
