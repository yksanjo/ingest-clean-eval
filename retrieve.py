"""Naive keyword retrieval: turn questions + cleaned chunks into tally cases.

Stand-in for your real retriever (BM25, embeddings, ...). Standard library only.
usage: python retrieve.py CHUNKS.jsonl QUESTIONS.jsonl OUT.jsonl [K]
"""
import json
import re
import sys

STOP = set("a an and are as at be before by can do does for from how i in is it of on or should the to what where with my k2 kestrel".split())


def stem(word):
    """Crude suffix stripping so "patches", "patched" and "patch" match."""
    for suffix in ("ing", "es", "ed", "s"):
        if len(word) > len(suffix) + 3 and word.endswith(suffix):
            return word[: -len(suffix)]
    return word


def words(text):
    return {stem(w) for w in re.findall(r"[a-z0-9]+", text.lower()) if w not in STOP}


def main(chunks_path, questions_path, out_path, k=2):
    chunks = [json.loads(line) for line in open(chunks_path, encoding="utf-8")]
    with open(questions_path, encoding="utf-8") as qs, open(out_path, "w", encoding="utf-8") as out:
        for line in qs:
            q = json.loads(line)
            qw = words(q["question"])
            ranked = sorted(chunks, key=lambda c: len(qw & words(c["text"])), reverse=True)[:k]
            context = "\n---\n".join(c["text"] for c in ranked)
            case = {"id": q["id"], "input": q["question"], "expected": q["answer"], "vars": {"context": context}}
            out.write(json.dumps(case, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4]) if len(sys.argv) > 4 else 2)
