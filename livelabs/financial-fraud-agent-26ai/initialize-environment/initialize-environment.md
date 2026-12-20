# Initialize Environment

## Introduction

The workshop image already ran the one-time Oracle setup, with the same four scripts the workshop's GitHub Codespace runs: `bootstrap.py` created the `AGENT` user and loaded the `ALL_MINILM_L12_V2` embedder, `seed.py` built the Meridian Bank `FINANCE` schema with its duality views and filled the skillbox from `oracle/skills`, `setup_advanced.py` created the Oracle Text index and the scheduler job, and `setup_deep_security.py` installed the identity rules behind the app's personas. systemd services start everything at boot.

In this lab you check the services, set an OCI Generative AI API key if none is configured, open JupyterLab, and confirm the app is reachable.

Estimated Time: 10 minutes

### Objectives

In this lab, you will:

* Check Oracle, the backend, the app and JupyterLab with `ffa-status`
* Configure an OCI Generative AI API key with `ffa-set-llm-key` when needed
* Open `notebook_student.ipynb` in JupyterLab with the workshop kernel
* Confirm the app at `http://localhost:3000` is available

### Prerequisites

This lab assumes you have:

* Access to the noVNC remote desktop, from a LiveLabs sandbox or from the deployed stack (`remote_desktop` output)
* An OCI Generative AI API key, unless one is already configured

## Task 1: Check the workshop services

The image provides five systemd services and three helper commands:

| Service | What it runs |
| --- | --- |
| `ffa-oracle` | Oracle AI Database 26ai Free container `oracle-free` on `localhost:1521/FREEPDB1` |
| `ffa-backend` | Flask + Socket.IO agent API on `http://localhost:8000` |
| `ffa-frontend` | The Meridian Bank app on `http://localhost:3000` |
| `ffa-jupyter` | JupyterLab on `http://localhost:8888/lab`, rooted at `/home/oracle/financial-fraud-agent` |
| `ffa-firstboot` | One-shot first-boot reader that copies instance metadata into `/home/oracle/financial-fraud-agent/app/.env` |

The helper commands are `ffa-status`, `ffa-set-llm-key` and `ffa-restart`.

1. Open a terminal on the desktop and run `ffa-status`.

    ```
    <copy>
    ffa-status
    </copy>
    ```

    It prints the state of each service, the database health, the backend, the app and JupyterLab, and whether an LLM key is configured. Every component row should say `OK` or `healthy`.

2. Check the backend health endpoint.

    ```
    <copy>
    curl -s http://localhost:8000/api/health
    </copy>
    ```

3. If a component is down, see **Troubleshooting** below.

## Task 2: Configure the OCI Generative AI key

On first boot `ffa-firstboot` copies the instance metadata keys `oci_genai_api_key`, `oci_genai_endpoint`, `llm_model`, `tavily_api_key`, `oci_genai_fallback_endpoint` and `oci_genai_fallback_api_key` into `app/.env`. In a LiveLabs sandbox the key may already be injected this way.

1. If `ffa-status` reports the key as `configured`, skip to Task 3.

2. Otherwise run `ffa-set-llm-key`.

    ```
    <copy>
    ffa-set-llm-key
    </copy>
    ```

    It prompts for the key (input is hidden) and an endpoint. Press Enter to keep the default endpoint `https://inference.generativeai.us-phoenix-1.oci.oraclecloud.com`, or enter your region's endpoint. It writes `app/.env`, restarts `ffa-backend` and `ffa-jupyter`, and prints `ffa-status` again.

3. Confirm the key row now says `configured`. If JupyterLab was already open, reload its tab.

The notebook needs the key from TODO 1 on: its checkpoint calls the model, and Part 2 uses the model to extract memories. The app's chat needs it for every turn.

## Task 3: Open JupyterLab

JupyterLab runs without a token, with the repository as its root. The two notebooks sit at the top level:

| Notebook | When to open it |
| --- | --- |
| `notebook_student.ipynb` | Your working notebook: eight TODOs, one checkpoint after each |
| `notebook_complete.ipynb` | The answer key, with its outputs saved |

1. Switch to the Chrome tab already open on `notebook_student.ipynb`. To open it again, browse to:

    ```
    <copy>
    http://localhost:8888/lab/tree/notebook_student.ipynb
    </copy>
    ```

2. The kernel is **Python 3 (ipykernel)**, backed by `/home/oracle/financial-fraud-agent/.venv` (Python 3.11). It is the only kernel in this JupyterLab. If JupyterLab asks you to select a kernel, choose it.

3. The notebook imports helpers from the `workshop/` folder and from `oci_key_rotation.py` next to it, so keep it at the repository root; do not move or copy the notebook elsewhere.

## Task 4: Confirm the app is available

1. Switch to the second Chrome tab, already open on `http://localhost:3000`. To open it again, browse to:

    ```
    <copy>
    http://localhost:3000
    </copy>
    ```

2. Confirm the page shows **Meridian Bank Data Agent** with the persona selector set to **Analyst (default)**, a welcome mat of starter questions, and the globe on the right.

3. Leave the tab open. You come back to it in **Run the Meridian Bank App**.

## Troubleshooting

1. Check all workshop services.

    ```
    <copy>
    systemctl status ffa-oracle ffa-backend ffa-frontend ffa-jupyter ffa-firstboot --no-pager
    </copy>
    ```

    `ffa-oracle` and `ffa-firstboot` are one-shot services and show **active (exited)**. The other three show **active (running)**.

2. Read the backend log.

    ```
    <copy>
    journalctl -u ffa-backend -n 100 --no-pager
    </copy>
    ```

3. Restart everything in dependency order and wait until it answers.

    ```
    <copy>
    ffa-restart
    </copy>
    ```

    Then reload the JupyterLab and app tabs. If the notebook kernel stopped, use **Kernel > Restart Kernel** and re-run from Part 1.

4. The database itself is provisioned and checked by the repository's provisioner. To print what it finds without changing anything:

    ```
    <copy>
    cd ~/financial-fraud-agent && WORKSPACE=$PWD PYTHON=.venv/bin/python bash .devcontainer/provision.sh --probe-only
    </copy>
    ```

    All four layers (`BOOTSTRAP`, `SEED`, `ADVANCED`, `IDENTITY`) should report `ok`. If one does not, run the same command without `--probe-only`: it rebuilds only the missing layers.

## Learn More

* [Oracle AI Database 26ai documentation](https://docs.oracle.com/en/database/oracle/oracle-database/26/)
* [Workshop troubleshooting guide](https://github.com/jasperan-org/financial-fraud-agent-harness-workshop-lightweight/blob/main/docs/troubleshooting.md)

## Acknowledgements

* **Author** - Ignacio Martinez, Principal Advocate, Oracle AI Developer Experience
* **Last Updated By/Date** - Ignacio Martinez, December 2026
