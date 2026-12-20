# Setup and Long-Term Memory with OAMP

## Introduction

In this lab you work through Parts 1 and 2 of `notebook_student.ipynb`. Part 1 connects to Oracle, checks that the environment is ready, and asks the bare model a question about Meridian Bank that it cannot answer. Part 2 gives the agent long-term memory through the Oracle AI Agent Memory Package (OAMP) and a schema scanner that turns Oracle catalog views into memories.

Each TODO is followed by a checkpoint cell that prints one ✅ or ❌ line. Fix the TODO before you move on; **Run All** stops at the first unfinished one. The answers are in `notebook_complete.ipynb`.

Estimated Time: 20 minutes

### Objectives

In this lab, you will:

* Connect as `AGENT` and read the preflight report
* Complete TODO 1 (`QUESTION`): ask the bare model a question about the bank's data
* Build the OAMP memory client and complete TODO 2 (`recall_memories`)
* Complete TODO 3 (`_scan_tables`) and scan the `FINANCE` schema into memory

### Prerequisites

This lab assumes you have:

* Completed **Initialize Environment**, with `notebook_student.ipynb` open in JupyterLab
* An OCI Generative AI API key configured (`ffa-status` shows `configured`)

## Task 1: Part 1 — Setup

1. Run **1.1 Credentials**. It reads the LLM settings from the environment and prints the provider and model, for example `LLM: oci/xai.grok-4.3`.

2. Run **1.2 Connect to the `AGENT` user**. It connects as `AGENT` to `localhost:1521/FREEPDB1` and runs a preflight: fast checks of the Python packages, the `AGENT` schema, the `FINANCE` tables and AML rows, the in-database models, the Oracle Text index, `toolbox` / `skillbox`, and the API keys.

    Every row should start with ✅. A ❌ row prints the command that fixes it. Only a missing `FINANCE` schema or a missing embedder stops the notebook, because everything from Part 2 on depends on them.

    The workshop uses two database users, and the split is the trust boundary: `AGENT` owns the harness state and is granted `SELECT` on `FINANCE`; it cannot write the bank's data.

3. Run the first cell of **1.3 Ask the bare model**. It creates the `chat()` helper used by every later part.

## Task 2: TODO 1 — ask the bare model

The TODO 1 cell sends one question to the model with no memory, no retrieval and no tools. This is the baseline the rest of the workshop improves on.

1. Set `QUESTION` to something only the bank's data can answer, for example:

    ```python
    <copy>
    QUESTION = "Which Meridian Bank customers have the most flagged transactions this month?"
    </copy>
    ```

2. Run the cell. The model answers that it has no access to the bank's records, and the checkpoint prints:

    ```text
    ✅ TODO 1 passed: the bare model answered, with no access to the bank data.
    ```

    If it fails with an authentication error, the LLM key is missing or wrong: run `ffa-set-llm-key` in a terminal, then **Kernel > Restart Kernel** and run Part 1 again.

## Task 3: The OAMP memory client

1. Run the two cells of **2.1 The memory client**.

    The first builds `memory_client = OracleAgentMemory(...)` on `agent_conn`. Embeddings come from the in-database ONNX model `ALL_MINILM_L12_V2` through `OracleDBEmbedder`, so no embedding leaves the database. OAMP creates and owns its tables (`EDA_ONNX_MEMORY`, `EDA_ONNX_THREAD` and the rest) in the `AGENT` schema. The chat model is used to extract durable memories from conversations.

    The second registers the user `enterprise-operator` and the agent `enterprise-data-agent`, the IDs every memory is tagged with, and prints `OAMP ready (oci extraction LLM); user and agent registered.`

## Task 4: TODO 2 — `recall_memories`

**2.2 Remember and recall**: OAMP stores a fact with `add_memory` and finds it by meaning with `search`. You wrap `search` so the later parts call one function.

1. In the TODO 2 cell, fill in the two marked lines:

    * `flt` is the metadata filter: `{"kind": kind}` when `kind` is given, otherwise `None`.
    * `hits = memory_client.search(query, ...)` with `user_id=USER_ID`, `agent_id=AGENT_ID`, `record_types=["memory"]`, `metadata_filter=flt` and `max_results=k`.

    The loop that turns hits into dicts is already written.

2. Run the cell, then the checkpoint below it. The checkpoint stores one AML fact (`AMOUNT_CENTS` is in USD cents) and recalls it with a question that shares no words with it:

    ```text
    ✅ TODO 2 passed: recalled the stored memory by meaning.
    ```

    It fails if the stub is unimplemented, if nothing comes back, or if `user_id` / `agent_id` are missing.

## Task 5: TODO 3 — `_scan_tables`

**2.3 Scan the schema into memory**: the agent learns the bank's schema from Oracle's catalog views. Each view becomes facts the embedder can index:

* Structural — `ALL_TABLES`, `ALL_TAB_COLUMNS`
* Annotation — `ALL_TAB_COMMENTS`, `ALL_COL_COMMENTS`
* Relational — `ALL_CONSTRAINTS`, `ALL_CONS_COLUMNS`
* Workload — `V$SQL`

`_scan_tables` is the simplest scanner. The query is provided as `TABLES_SQL` (`ALL_TABLES` left-joined to `ALL_TAB_COMMENTS`), and the loop already builds the first sentence, the documented purpose and the statistics sentence.

1. In the TODO 3 cell, write the two marked spots (about three lines):

    * When `num_rows` is not `None`, append `f"Approximate row count: {num_rows:,}."` to `parts`.
    * Append `Fact("table", f"{owner}.{table}", body, {"owner": owner, "table": table, "num_rows": num_rows, "has_comment": bool(comment)})` to `facts`.

2. Run the checkpoint:

    ```text
    ✅ TODO 3 passed: one table Fact per table in FINANCE.
    ```

    If it reports no facts, check that the owner is bound in uppercase (`owner.upper()`).

3. Run the scan cell that follows. It runs all four scanners, writes the facts to OAMP, links every column and relationship fact to its table fact with a `supports` relation, and records the run in `scan_history`. The first scan reports its facts as `new` and its links as `created`; it embeds every fact and takes a few minutes.

4. Run the cell again. Every fact's body hash matches, so nothing is embedded again and the re-scan takes seconds:

    ```text
    scan: 172 facts (0 new, 0 updated, 172 unchanged); 0 links created, 148 already present
    ```

Two columns in `FINANCE` are surprising on purpose, and the scanner picks both up from their column comments: `transactions.amount_cents` is in USD **cents**, and `customers.risk_rating` is a 1–100 score where higher is riskier. These are the facts a senior analyst remembers and a model invents.

## Learn More

* [Oracle AI Agent Memory Package](https://www.oracle.com/database/ai-agent-memory/)
* [Part 1 guide](https://github.com/jasperan-org/financial-fraud-agent-harness-workshop-lightweight/blob/main/docs/part-1-setup.md) and [Part 2 guide](https://github.com/jasperan-org/financial-fraud-agent-harness-workshop-lightweight/blob/main/docs/part-2-oamp-memory.md), including OAMP relations and links

## Acknowledgements

* **Author** - Ignacio Martinez, Principal Advocate, Oracle AI Developer Experience
* **Last Updated By/Date** - Ignacio Martinez, December 2026
