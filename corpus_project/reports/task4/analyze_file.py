#!/usr/bin/env python3
import argparse
import csv
import os
import sys
from collections import Counter

def normalize(word):
    word = word.lower()
    while word and not word[0].isalpha() and word[0] != '-':
        word = word[1:]
    while word and not word[-1].isalpha() and word[-1] != '-':
        word = word[:-1]
    return word

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('path')
    parser.add_argument('--min-words', type=int, default=0)
    parser.add_argument('--top', type=int, default=5)
    parser.add_argument('--stopwords')
    args = parser.parse_args()
    if args.top < 0 or args.min_words < 0:
        parser.error('Counts must be nonnegative')
    with open(args.path, encoding='utf-8') as stream:
        text = stream.read()
    words = [w for token in text.split() if (w := normalize(token))]
    if len(words) < args.min_words:
        return
    stopset = set()
    if args.stopwords:
        with open(args.stopwords, encoding='utf-8') as stream:
            stopset = {normalize(line.strip()) for line in stream if line.strip()}
    filtered = [word for word in words if word not in stopset]
    counts = Counter(filtered)
    row = [os.path.basename(args.path), str(os.path.getsize(args.path)),
           str(len(text.splitlines())), str(len(words)), str(len(counts)),
           f'{sum(map(len, words))/len(words) if words else 0:.2f}',
           ';'.join(f'{w}:{n}' for w, n in counts.most_common(args.top))]
    row.extend([str(len(filtered)), str(sum(n == 1 for n in counts.values()))])
    csv.writer(sys.stdout, quoting=csv.QUOTE_ALL).writerow(row)

if __name__ == '__main__':
    main()
