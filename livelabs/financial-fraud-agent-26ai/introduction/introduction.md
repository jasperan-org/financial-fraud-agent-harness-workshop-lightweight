# Introduction

## About this Workshop

In this workshop you build a memory-aware AML (anti-money-laundering) agent for Meridian Bank's financial-crime analysts on Oracle AI Database 26ai, then run it as an autonomous triage desk that works the bank's alert queue. You build the agent harness from database primitives in `notebook_student.ipynb`, then open the Flask + React app that runs the same harness against the same Oracle database.

The central idea is:

```
Agent = Model + Harness
```

The model emits tokens. Everything else — durable memory, retrieval, tool dispatch, identity, budgets, retry logic, and logging — is harness code. The notebook builds that harness in six parts with eight hands-on TODOs. Each TODO has one checkpoint cell that prints a single ✅ or ❌ line, and **Run All** stops at the first unfinished TODO. The answer key, with its outputs saved, is `notebook_complete.ipynb`.

### What you build

| Notebook part | What you add | TODO |
| --- | --- | --- |
| Part 1: Setup | Credentials, an `AGENT` connection with a preflight check, and the chat client; ask the bare model a question it cannot answer | **TODO 1** — `QUESTION` |
| Part 2: Long-Term Memory with OAMP | The Oracle AI Agent Memory Package client, recall by meaning, and a scanner that turns Oracle catalog views into memories | **TODO 2** — `recall_memories`; **TODO 3** — `_scan_tables` |
| Part 3: Finding the right information | An AML knowledge store built with `langchain-oracledb`, vector search with an in-database cross-encoder rerank, and hybrid search fused with Reciprocal Rank Fusion | **TODO 4** — `retrieve_knowledge` |
| Part 4: The Toolbox and Skillbox Patterns | A vector-indexed toolbox (`@register`), the read-only SQL tool, the core toolset, and skill discovery over `oracle/skills` | **TODO 5** — `retrieve_tools`; **TODO 6** — `tool_run_sql`; **TODO 7** — `tool_list_skills` |
| Part 5: Context Engineering and the Agent Loop | The system prompt, `build_context` with the OAMP context card, the `agent_turn` loop, and tool-output offload | **TODO 8** — `agent_turn` |
| Part 6: Autonomous AML Triage | The capstone: the harness works the alert queue, decides `ESCALATE` / `KYC_REVIEW` / `DISMISS` with a reason and a confidence, and records every decision | none: you run it |

The Meridian Bank data lives in the `FINANCE` schema: 15 tables, including about 2,000 customers, 2,650 accounts, 23,600 transactions with five seeded AML typologies (`STRUCTURING`, `GEO_VELOCITY`, `HIGH_RISK_COUNTRY`, `RAPID_CASH_OUT`, `LARGE_CASH_DEPOSIT`), 117 Suspicious Activity Reports, sanctions screenings, beneficial owners, wire messages and login events. Branches, merchants and logins carry `SDO_GEOMETRY` locations. Two duality views — `account_dv` and `customer_dv` — expose the same rows as nested JSON documents.

After the notebook you open the app on `http://localhost:3000`. It runs the same harness against the same database, the same OAMP store and the same `toolbox` and `skillbox`. It adds a globe the agent can fly, a live memory pane, persona switching with identity rules enforced inside the database, and an **Autonomous** tab that replays a captured triage run.

### Architecture

![Meridian Bank AML agent: notebook, app and Oracle AI Database 26ai](images/architecture.png " ")

The workshop runs on an Oracle Linux desktop reached through noVNC. The repository is at `/home/oracle/financial-fraud-agent` and its Python virtual environment is `/home/oracle/financial-fraud-agent/.venv`.

| Component | What runs | Where |
| --- | --- | --- |
| Oracle AI Database 26ai Free | Docker container `oracle-free`, listener `localhost:1521/FREEPDB1` | systemd service `ffa-oracle` |
| Chat LLM | OCI Generative AI OpenAI-compatible endpoint, default model `xai.grok-4.3` | configured in `app/.env` |
| Agent API | Flask + Socket.IO backend | `http://localhost:8000`, service `ffa-backend` |
| App | React + Vite frontend | `http://localhost:3000`, service `ffa-frontend` |
| Notebooks | JupyterLab with the repository as its root | `http://localhost:8888/lab`, service `ffa-jupyter` |
| First-boot configuration | One-shot metadata reader that writes `app/.env` | service `ffa-firstboot` |

Database users and passwords used by the image:

| User | Password | What it owns or reads |
| --- | --- | --- |
| `AGENT` | `AgentPwd_2025` | Harness state: OAMP memory tables, `toolbox`, `skillbox`, the DBFS scratchpad, the `AML_TRIAGE` ledger, ONNX models |
| `FINANCE` | `FinancePwd_2025` | Meridian Bank business data and the `account_dv` / `customer_dv` views |
| `sys` | `OraclePwd_2025` | One-time administration only (already done) |

The one-time database setup already ran before you open the notebook, using the same four scripts the GitHub Codespace runs: `bootstrap.py` (the `AGENT` user, `vector_memory_size`, the `ALL_MINILM_L12_V2` embedder, DBFS), `seed.py` (the `FINANCE` schema, the AML seed data, the duality views, the skillbox from `oracle/skills`), `setup_advanced.py` (the Oracle Text index and the scheduler job) and `setup_deep_security.py` (the identity rules behind the app's personas).

The harness uses these Oracle primitives:

| Harness function | Oracle primitive |
| --- | --- |
| Long-term memory | Oracle AI Agent Memory Package (OAMP) — memories, threads, context cards, relations between memories |
| Embeddings and reranking | In-database ONNX models, called with `VECTOR_EMBEDDING` and `PREDICTION` |
| Knowledge store | `langchain-oracledb` `OracleVS` over the table `AML_KNOWLEDGE_VS` |
| Hybrid retrieval | Vector search plus Oracle Text keyword search, fused with Reciprocal Rank Fusion |
| Semantic tool and skill lookup | Vector search over the `toolbox` and `skillbox` tables |
| Decision record | The `AGENT.AML_TRIAGE` table plus OAMP `case_decision` memories |
| Identity | Row and column rules enforced by the database kernel for each app persona |

### Workshop paths

* **LiveLabs sandbox** — the compute instance, database, services and notebooks are already provisioned. Start with the environment-setup lab, then **Initialize Environment**.
* **Run on your own tenancy** — **Prepare Setup** and **Deploy the Stack** download and apply the Resource Manager stack `financial-fraud-agent-26ai-stack.zip`, then open its `remote_desktop` output. Then continue with the same labs.

The noVNC desktop opens this guide on the left and two Chrome tabs on the right: JupyterLab with `notebook_student.ipynb`, and the app.

The notebook and the app's chat need an OCI Generative AI API key: the TODO 1 checkpoint calls the model, OAMP uses it to extract memories, and every agent turn calls it. In a LiveLabs sandbox the key may already be injected through instance metadata. If `ffa-status` reports no key, set one with `ffa-set-llm-key`.

Estimated Workshop Time: 2 hours (2 hours 30 minutes on the tenancy path, including stack provisioning)

### Objectives

By the end of this workshop, you will:

* Build the Meridian Bank AML agent harness in `notebook_student.ipynb`
* Store, recall and link memories with OAMP, and scan the `FINANCE` schema into memory
* Retrieve knowledge with vector search, an in-database reranker, and hybrid search with Reciprocal Rank Fusion
* Retrieve tools and skills by meaning, and register a read-only SQL tool
* Write the agent loop and see large tool outputs offloaded to memory
* Run an autonomous AML triage desk that decides, records and reports with a budget
* Use the app to see identity enforced by the database: the same question returns different rows for different personas

### Prerequisites

This workshop assumes you have:

* A LiveLabs sandbox reservation for this workshop, or an Oracle Cloud tenancy where you can create the Resource Manager stack
* An OCI Generative AI API key (in a LiveLabs sandbox it may already be configured)
* Basic familiarity with Python and SQL

## Learn More

* [Oracle AI Agent Memory Package](https://www.oracle.com/database/ai-agent-memory/)
* [Oracle AI Database 26ai documentation](https://docs.oracle.com/en/database/oracle/oracle-database/26/)
* [langchain-oracledb](https://pypi.org/project/langchain-oracledb/)
* [Oracle Skills repository](https://github.com/oracle/skills)
* [Workshop source repository](https://github.com/jasperan-org/financial-fraud-agent-harness-workshop-lightweight)

## Acknowledgements

* **Author** - Ignacio Martinez, Principal Advocate, Oracle AI Developer Experience
* **Last Updated By/Date** - Ignacio Martinez, December 2026
