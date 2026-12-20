# Finding the Right Information

## Introduction

Stored knowledge helps only if the agent can find it again. In Part 3 of the notebook you build the read path in three steps: a knowledge store over the AML policy notes and the OAMP memories (3.1), vector search with an in-database cross-encoder rerank (3.2), and hybrid search that fuses vector and keyword results (3.3). Everything runs inside Oracle: no separate vector database and no Python embedder.

| Layer | Strong on | Example |
| --- | --- | --- |
| Vector search + rerank | meaning | "Where do we store transaction amounts?" |
| Hybrid (vector + Oracle Text, fused with Reciprocal Rank Fusion) | meaning and exact tokens | "which column holds RATE_BP" |

Estimated Time: 15 minutes

### Objectives

In this lab, you will:

* Build the `AML_KNOWLEDGE_VS` knowledge store with `langchain-oracledb`
* Complete TODO 4 (`retrieve_knowledge`): oversample, then rerank in the database
* Run hybrid search and see the keyword leg find an exact column name

### Prerequisites

This lab assumes you have:

* Completed **Setup and Long-Term Memory with OAMP**, including the schema scan in 2.3

## Task 1: The AML knowledge store

1. Run the first cell of **3.1 The AML knowledge store**. It creates `knowledge_vs`, an `OracleVS` vector store over the table `AML_KNOWLEDGE_VS`. `OracleEmbeddings` calls the same in-database model as OAMP (`ALL_MINILM_L12_V2`, 384 dimensions), so both share one vector space. `sync_knowledge` loads the AML policy notes and mirrors the OAMP facts into the table, and the cell prints the counts:

    ```text
    AML_KNOWLEDGE_VS: 20 AML notes + 381 OAMP memories
    ```

    Your memory count depends on what is in OAMP. OAMP stays the source of truth: each row reuses its OAMP record id, and stale rows are removed.

2. Run the remaining cells of 3.1. `prepare_search` creates a vector index and an Oracle Text index (`AML_KNOWLEDGE_TEXT_IDX`) on the table, makes every later fact write also update the table, and returns `rerank(...)`, the cross-encoder that runs in the database with `PREDICTION(RERANKER_ONNX ...)`.

## Task 2: TODO 4 — `retrieve_knowledge`

**3.2 Implement `retrieve_knowledge`**. A reranker needs candidates to reorder, so the function fetches four times as many hits as it returns, then reranks down to `k`.

1. The function already splits a `"a,b"` string of kinds into a list, builds the filter `flt` (`{"kind": {"$in": kinds}}`, or `None` for every kind), turns each result into a hit, and reranks. Write the one missing line, the search itself:

    ```python
    <copy>
    hits = knowledge_vs.similarity_search_with_score(query, k=k * 4, filter=flt)
    </copy>
    ```

    It returns `(Document, distance)` pairs.

2. Run the cell and its checkpoint:

    ```text
    ✅ TODO 4 passed: retrieve_knowledge filters by kind and returns at most k hits.
    ```

    The checkpoint fails on the stub, on an empty result, on missing keys, when the `kinds` filter is ignored, and when more than `k` hits come back. An empty result usually means the scan in 2.3 or the cells in 3.1 have not run.

## Task 3: Hybrid search

Vector search misses exact identifiers such as `AMOUNT_CENTS`; keyword search misses paraphrases. **3.3 Hybrid search** runs both over the same table and fuses them with Reciprocal Rank Fusion (RRF): each result scores `1 / (60 + rank)` in each search that found it, and the scores add up. RRF uses ranks, not raw scores, so cosine distances and Oracle Text scores need no calibration. There is no TODO here.

1. Read and run the `hybrid_search_knowledge` cell. `keyword_terms` turns the question into search words: it lowercases, drops stop words and splits identifiers at `_`, because the Oracle Text index splits them there.

2. Run the demo cell, which asks for `RATE_BP` by name:

    ```text
    0.0328  vector #1  keyword #1  FINANCE.LOANS.RATE_BP
    0.0318  vector #2  keyword #4  FINANCE.FX_RATES.USD_RATE
    0.0317  vector #3  keyword #3  FINANCE.FX_RATES.RATE_DATE
    ```

    `FINANCE.LOANS.RATE_BP` ranks first in both searches, so it comes first after fusion. Try your own questions: an exact column name, then a paraphrase, and compare which search found each result.

## Learn More

* [langchain-oracledb](https://pypi.org/project/langchain-oracledb/)
* [Part 3 guide](https://github.com/jasperan-org/financial-fraud-agent-harness-workshop-lightweight/blob/main/docs/part-3-retrieval.md), including the full `FINANCE` table list

## Acknowledgements

* **Author** - Ignacio Martinez, Principal Advocate, Oracle AI Developer Experience
* **Last Updated By/Date** - Ignacio Martinez, December 2026
