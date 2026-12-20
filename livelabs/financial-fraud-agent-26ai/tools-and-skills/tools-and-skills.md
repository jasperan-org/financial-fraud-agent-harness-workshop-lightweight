# The Toolbox and Skillbox Patterns

## Introduction

The agent needs a way to do things: run SQL, write a memory, read a playbook. In Part 4 of the notebook you build two registries in the database, both searched by meaning:

| | `toolbox` | `skillbox` |
| --- | --- | --- |
| Holds | Callable functions with their schemas | Prose playbooks from [`oracle/skills`](https://github.com/oracle/skills) |
| The model gets | The schemas of the closest tools, as function definitions | The names and one-line descriptions of the closest skills |
| Full content | n/a: the loop runs the function | `load_skill(name)` returns the body |

With six tools it is harmless to send all of them on every call. With thirty, the model starts confusing them and every call pays for the whole registry. Searching the registry by meaning sends only the tools that fit the question, plus a small always-on set.

![Toolbox flow: registration and per-turn retrieval](images/cover-toolbox-flow.png " ")

Estimated Time: 20 minutes

### Objectives

In this lab, you will:

* Complete TODO 5 (`retrieve_tools`): find the right tools by meaning
* Complete TODO 6 (`tool_run_sql`): the agent's read-only window onto live data
* Register the core toolset and watch `retrieve_tools` pick tools per question
* Complete TODO 7 (`tool_list_skills`): discover playbooks in the skillbox

### Prerequisites

This lab assumes you have:

* Completed **Finding the Right Information** (Part 3), so `rerank` is defined

## Task 1: TODO 5 — `retrieve_tools`

**4.1 Implement `retrieve_tools`**. `make_registry` returns `TOOLS` (name → callable and schema), `ALWAYS_ON_TOOLS`, and the `@register` decorator. `@register` reads a function's name, docstring and type hints, builds its schema, and writes a `toolbox` row whose embedding the database computes from the name, description and argument names. Every tool needs a docstring: it is both the embedded text and the description the model sees.

1. The cell gives you `_TOOL_SQL` (closest tools first, by `VECTOR_DISTANCE` against the embedding the database makes of `:q`; first `:n` rows), the rerank call and the final return, which adds the always-on tools. Write the one missing line:

    ```python
    <copy>
    cur.execute(_TOOL_SQL, q=query, n=k * 4)
    </copy>
    ```

    `k * 4` fetches extra candidates for the reranker, as in TODO 4.

2. Run the checkpoint:

    ```text
    ✅ TODO 5 passed: retrieve_tools returns the closest tools plus the always-on ones.
    ```

## Task 2: TODO 6 — `tool_run_sql`

**4.2 Implement a new tool to run SQL**. `run_sql` is how the agent reads live data, and it must be read-only. `_READ_ONLY` only lets statements starting with `SELECT` or `WITH` through; the check, the error handling and the cursor are given.

1. Inside the `with` block, write the two lines:

    ```python
    <copy>
    cur.execute(sql)
    return wt.rows_json(cur, max_rows)
    </copy>
    ```

    `rows_json` returns `{"columns": [...], "rows": [...], "row_count": N}`. Any database error goes back to the agent as `{"error": "..."}`, which it can read and correct.

2. Run the checkpoint:

    ```text
    ✅ TODO 6 passed: tool_run_sql is registered, read-only and returns JSON.
    ```

    The `AGENT` user only has `SELECT` on `FINANCE`, so the read-only rule holds in the database too, not only in Python.

## Task 3: The core toolset

1. Run the two cells of **4.3 The core toolset**. They register `scan_database`, `search_knowledge`, `remember` (with `supersedes`, which retires the fact it corrects), `link_memories`, `load_skill` and `fetch_tool_output`.

2. Run the demo cell. For each question it prints the tools the agent would be offered on that turn: the closest ones first, then the always-on set (`run_sql`, `search_knowledge`, `remember`, `load_skill`):

    ```text
    scan the CRM schema, I have never seen it before
       -> scan_database, load_skill (always on), remember (always on), run_sql (always on), search_knowledge (always on)
    the last tool result was cut off, show me all of it
       -> fetch_tool_output, load_skill (always on), remember (always on), run_sql (always on), search_knowledge (always on)
    ```

## Task 4: TODO 7 — `tool_list_skills`

![Skillbox flow: the manifest every turn, the body on demand](images/cover-skillbox-flow.png " ")

Skills are procedural memory: how to do something, written as prose with SQL examples. The image loaded more than a hundred of them from `oracle/skills` into `skillbox`. Sending every skill body on every turn would cost far too many tokens, so each turn gets a short manifest of the closest skills, and `load_skill(name)` reads one in full. `tool_list_skills` is the discovery half.

1. In **4.4 Implement `tool_list_skills`**, write the one missing line, the same pattern as TODO 5:

    ```python
    <copy>
    cur.execute(_SKILL_SQL, q=query, k=k)
    </copy>
    ```

2. Run the checkpoint:

    ```text
    ✅ TODO 7 passed: tool_list_skills returns ranked skills.
    ```

3. Run **See it in practice**. It asks how to find the real table and column names when the agent keeps querying a column that does not exist, and `agent/schema-discovery` comes back first.

## Learn More

* [Part 4 guide](https://github.com/jasperan-org/financial-fraud-agent-harness-workshop-lightweight/blob/main/docs/part-4-tools-and-skills.md), including the app's extra tools (`focus_world`, `exec_js`, `merchants_near`, `account_document`, the DBFS scratchpad)
* [Oracle Skills repository](https://github.com/oracle/skills)

## Acknowledgements

* **Author** - Ignacio Martinez, Principal Advocate, Oracle AI Developer Experience
* **Last Updated By/Date** - Ignacio Martinez, December 2026
