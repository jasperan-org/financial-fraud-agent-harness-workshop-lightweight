# Autonomous AML Triage

## Introduction

Parts 1–5 built a harness that answers when asked. In Part 6 the same harness works Meridian Bank's AML alert queue on its own: it reads the alerts from `FINANCE`, decides what the bank should do with a reason and a confidence, records each decision where a human can replay it, and reports what the run was worth. There is no TODO in this part; it runs what you built.

Autonomy here is four properties, each one visible in the notebook:

| Property | Where it lives |
| --- | --- |
| A trigger, not a prompt | 6.1 builds the alert queue from `FINANCE` |
| A decision with a stated reason | 6.2 policy and validator, 6.3 `triage_alert` |
| A durable record a human can replay | `AGENT.AML_TRIAGE` rows and OAMP `case_decision` memories |
| A budget and a boundary | at most 6 steps and 120 seconds per alert; `ESCALATE` recommends a filing, it never files |

Estimated Time: 20 minutes

### Objectives

In this lab, you will:

* Build the alert queue and the triage ledger
* Read an evidence pack, the decision policy and the validator
* Run the triage desk and read its decisions
* Read the impact board and ask the agent about its own decisions

### Prerequisites

This lab assumes you have:

* Completed **Context Engineering and the Agent Loop**, with all eight TODOs passing

## Task 1: Alerts and the queue

An alert is not a transaction. A row says "this deposit was $9,983"; an alert says "this customer made seven deposits just under $10,000 in two weeks and already has a SAR on file". The notebook groups the flagged and blocked transactions by customer and typology in one SQL statement.

1. Run **6.1 Alerts and the queue**. It first checks that the TODO functions exist, then creates the ledger table `AGENT.AML_TRIAGE` (one row per customer and typology) and prints the queue:

    ```text
    decision vocabulary: ESCALATE · KYC_REVIEW · DISMISS · REVIEW_REQUIRED (set by the harness, never by the model)
    154 alert(s) in the 30-day window, $7,088,514.15 of flagged activity, showing the top 3
      [risk  85] Marta Lee          GEO_VELOCITY       txns=14  exposure=    $11,975.66  blocked=8  prior SARs=1
    ```

    Three settings control the run: `ALERT_LOOKBACK_DAYS` (30), `TRIAGE_LIMIT` (3 alerts per run) and `IGNORE_WATERMARK` (`True`). The seed plants the AML patterns, so most alerts are true positives and an `ESCALATE`-heavy run is expected.

## Task 2: Evidence pack and decision validator

1. Run **6.2 Evidence pack and decision validator**. It prints the evidence pack for the first alert: the customer and risk rating, the rule that fired, the flagged transactions in the alert's window, recent activity of any status, accounts and balances, money in and out, and prior SARs with their narrative. This pack, assembled in SQL, is all the model is given. It may look up more within its budget, starting with its own memory, but the harness decides the evidence, which makes the decision reproducible.

2. Read the policy and the validator in the cell's output. The model returns JSON with one of three decisions:

    | Decision | Means |
    | --- | --- |
    | `ESCALATE` | Recommend a SAR, new or an update to an open one |
    | `KYC_REVIEW` | Investigate before filing: source of funds, KYC refresh |
    | `DISMISS` | Close the alert, with a written reason an examiner would accept |

    A decision outside this list becomes `REVIEW_REQUIRED`, and a human works it. The model owns the reasoning; the harness owns the list.

## Task 3: Triage the queue

1. Run the cells of **6.3 Triage the queue**. `triage_alert` sends the evidence pack to `agent_turn`, the loop from TODO 8, unchanged, with a budget of 6 steps and 120 seconds. Then it validates the reply and writes the decision twice: a row in `AGENT.AML_TRIAGE` for the examiner, and an OAMP memory for the agent's next run. From this point every model call is metered.

2. Read the output for each alert: the tool calls, then the decision, its confidence, the rationale and the next action, for example:

    ```text
    [1/3] customer 1051 · GEO_VELOCITY · $11,975.66 flagged exposure
       -> ESCALATE         confidence 0.92
    ```

    Decisions and wording vary between runs. If one alert fails, the run records the failure and moves on.

3. Because the thread keeps its memories, the third alert is decided by an agent that remembers the first two.

## Task 4: Impact board and recall

1. Run **6.4 Impact board and recall**. The board is computed from the ledger, `FINANCE` and the meter: alerts decided, the split of decisions, exposure escalated, average confidence, model calls, tokens and seconds, and the equivalent manual effort. One input is an assumption and is labelled as one: `MANUAL_MINUTES_PER_ALERT = 45.0`. Change it and re-run the cell.

2. Run the last cell. It asks the agent which customers it escalated, the total exposure now under review, and which case a human should pick up first. The agent answers from the decisions it wrote minutes earlier.

3. Optional: set `IGNORE_WATERMARK = False` and run 6.1 again. Only alerts newer than the last run are queued, so a second run in the same window reports no new alerts — what a scheduled job should do.

4. Optional: raise `TRIAGE_LIMIT` to work more of the queue. Each alert takes several model calls.

You can query the ledger directly:

```sql
<copy>
SELECT customer_name, typology, decision, confidence,
       ROUND(exposure_cents / 100, 2) AS exposure_usd, rationale, next_action
  FROM agent.aml_triage
 ORDER BY decided_at DESC;
</copy>
```

## Learn More

* [Part 6 guide](https://github.com/jasperan-org/financial-fraud-agent-harness-workshop-lightweight/blob/main/docs/part-6-autonomous-aml-triage.md), including the five AML typologies and how to run the desk on a schedule

## Acknowledgements

* **Author** - Ignacio Martinez, Principal Advocate, Oracle AI Developer Experience
* **Last Updated By/Date** - Ignacio Martinez, December 2026
