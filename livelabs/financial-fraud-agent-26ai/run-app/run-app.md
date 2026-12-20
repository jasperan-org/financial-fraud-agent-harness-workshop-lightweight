# Run the Meridian Bank App

## Introduction

The notebook built the harness; the app runs the same harness as a product. The Flask + Socket.IO backend (`http://localhost:8000`) and the React frontend (`http://localhost:3000`) use the same Oracle database, the same OAMP memory store, and the same `toolbox` and `skillbox` as the notebook. They run as the `ffa-backend` and `ffa-frontend` services.

The app adds what a product needs around the harness: a live memory pane on every turn, a World Explorer globe the agent can fly, persona switching with identity rules enforced inside the database, Oracle Spatial, duality-view, MLE and DBFS tools, and an **Autonomous** tab for the triage desk from Part 6.

![The chat driving the globe, with the step trace expanded](images/chat-globe-control.png " ")

Estimated Time: 15 minutes

### Objectives

In this lab, you will:

* Ask questions that exercise the harness you built in the notebook
* See the database return different rows for different personas
* Read the memory pane and map it back to the notebook
* Watch the Autonomous tab work the alert queue

### Prerequisites

This lab assumes you have:

* Completed **Initialize Environment** and confirmed the app is reachable
* Completed the notebook labs (recommended; Task 2's last prompt needs Part 6)
* An OCI Generative AI API key configured

## Task 1: Open the app

1. Switch to the Chrome tab on `http://localhost:3000`, or open it:

    ```
    <copy>
    http://localhost:3000
    </copy>
    ```

2. The layout:

    * **Header** — the persona selector (**Analyst (default)** to start), the thread id and the connection status
    * **Center** — the chat, with a welcome mat of starter questions for the active persona
    * **Right** — the instrument panel with the **World**, **Context**, **Data** and **Autonomous** tabs

3. If the connection shows as disconnected or a turn fails with an authentication error, run `ffa-status` in a terminal. Set a key with `ffa-set-llm-key` or restart with `ffa-restart`, then reload the page.

## Task 2: Ask the agent

Type these prompts into the chat. Tool calls appear as bubbles while the turn runs; click the step-trace link under an answer to expand every call.

| Prompt | What it exercises |
| --- | --- |
| `Which branch regions have the most FLAGGED or BLOCKED transactions?` | `run_sql` and the agent loop (TODOs 6 and 8) |
| `Which merchants are within 1500 km of Dubai right now?` | Oracle Spatial `SDO_WITHIN_DISTANCE`; the globe flies there |
| `Give me the complete document for account 7 — customer, branch, cards, transactions.` | A JSON Relational Duality View: one nested document instead of a multi-table join |
| `How do I diagnose ORA-00904? Consult any guide you have.` | `list_skills` and `load_skill` over the skillbox (TODO 7) |
| `What did the AML triage desk decide, and what is under review?` | `run_sql` over `AGENT.AML_TRIAGE`, the ledger Part 6 wrote |

## Task 3: The same question, different personas

![Persona selector: clearance, regions, masked columns, forbidden tables](images/personas.png " ")

Identity is enforced in the database, not in the UI. Each persona maps to rules that Oracle applies to every query: which regions' rows it sees, which columns are masked, which tables it may not read.

1. As **Analyst (default)**, ask `List the Suspicious Activity Reports.` No rows come back: SARs are compliance-only.

2. Switch the persona to **Compliance Officer** and ask again. All 117 reports come back. The SQL did not change; the database answered differently.

3. Switch to **Analyst — Europe & Middle East** and ask `Which branch regions have the most FLAGGED or BLOCKED transactions?` Only the authorized regions appear.

4. Read the welcome mat after each switch: it lists the persona's clearance, regions, masked columns and forbidden tables, with starter questions that work for it.

## Task 4: The memory pane

The **Context** tab answers "why did the model say that?" It shows what entered the model's context on the last turn:

| Section | Notebook source |
| --- | --- |
| Token counts (prompt, completion, total) | The loop's budgets and tool-output offload (Part 5) |
| System prompt (live), Skill manifest | `SYSTEM_PROMPT`, `build_context` (Part 5), the skillbox (Part 4) |
| Recent thread messages, Episodic memories | OAMP threads and the exchanges `end_turn` stores (Parts 2 and 5) |
| Top semantic memories, with their relations | OAMP memories and links (Part 2), retrieval (Part 3) |
| Recent tool outputs | Tool-output offload and `fetch_tool_output` (Part 5) |
| DBFS scratchpad | The app's scratchpad tools ([DBFS reference](https://github.com/jasperan-org/financial-fraud-agent-harness-workshop-lightweight/blob/main/docs/reference/dbfs.md)) |
| Tool manifest | `retrieve_tools`: the closest tools plus the always-on set (Part 4) |

1. After a turn, open **Context** and compare **Top semantic memories** with the scanned `FINANCE` facts from Part 2.

2. Ask for a large result, such as `Show me the 40 most recent FLAGGED transactions.`, and find the offloaded output and its preview under **Recent tool outputs**.

3. Open **Data** to browse the `FINANCE` tables and the `AGENT` tables the harness writes (`toolbox`, `skillbox`, the OAMP memory tables, `AML_TRIAGE`). Tabs pulse when the agent reads a table.

## Task 5: The Autonomous tab

1. Open **Autonomous** and click **Work the queue**. The tab works the three newest alerts the way Part 6 does, streaming each evidence pack, tool call, decision and ledger row as it happens, while the world feed keeps adding new transactions.

    The tab replays a captured triage run (recorded decisions and step timings), so it spends no model tokens. Alerts without a captured decision fall through to `REVIEW_REQUIRED`, the same fallback as the notebook's validator.

2. For the full application architecture, read `app/README.md` in `/home/oracle/financial-fraud-agent` or in the repository.

## Learn More

* [Application README](https://github.com/jasperan-org/financial-fraud-agent-harness-workshop-lightweight/blob/main/app/README.md)
* [Deep Data Security reference](https://github.com/jasperan-org/financial-fraud-agent-harness-workshop-lightweight/blob/main/docs/reference/deep-data-security.md)
* [Duality views reference](https://github.com/jasperan-org/financial-fraud-agent-harness-workshop-lightweight/blob/main/docs/reference/duality-views.md)

## Acknowledgements

* **Author** - Ignacio Martinez, Principal Advocate, Oracle AI Developer Experience
* **Last Updated By/Date** - Ignacio Martinez, December 2026
