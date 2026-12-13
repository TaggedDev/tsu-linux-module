#!/usr/bin/env python3
import argparse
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
    args = parser.parse_args()
    with open(args.path, encoding='utf-8') as stream:
        text = stream.read()
    words = [w for token in text.split() if (w := normalize(token))]
    if len(words) < args.min_words:
        return
    counts = Counter(words)
    row = [os.path.basename(args.path), str(os.path.getsize(args.path)),
           str(len(text.splitlines())), str(len(words)), str(len(counts)),
           f'{sum(map(len, words))/len(words) if words else 0:.2f}',
           ';'.join(f'{w}:{n}' for w, n in counts.most_common(5))]
    print(','.join('"' + field.replace('"', '""') + '"' for field in row))

if __name__ == '__main__':
    main()
