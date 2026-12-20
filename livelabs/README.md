# LiveLabs package: Financial Fraud Agent on Oracle AI Database 26ai

This folder turns the workshop into a LiveLabs workshop that runs on a **LiveLabs custom compute image**: Oracle Linux 8 with the noVNC remote desktop, Oracle AI Database 26ai Free, the agent backend, the chat UI and JupyterLab. All of it runs on one `VM.Standard.E5.Flex` instance.

```
livelabs/
├── README.md                     this runbook
├── make-stack-zip.sh             builds dist/financial-fraud-agent-26ai-stack.zip
├── image/                        runs on the image-builder VM
│   ├── setup-desktop.sh          official LiveLabs noVNC setup, non-interactive
│   ├── install-workshop.sh       installs and seeds the workshop, idempotent
│   ├── prepare-capture.sh        scrubs secrets, then runs the LiveLabs image cleanup
│   ├── docker-compose.yml        Oracle AI Database 26ai Free, loopback only
│   ├── systemd/                  ffa-oracle, ffa-backend, ffa-frontend, ffa-jupyter, ffa-firstboot
│   └── bin/                      ffa-status, ffa-set-llm-key, ffa-restart, ffa-firstboot, ffa-wait-http
├── stack/                        Resource Manager stack (custom image or build from source)
└── financial-fraud-agent-26ai/    LiveLabs markdown (goes to oracle-livelabs/analytics-ai)
```

## Sizing

| Resource | Value | Why |
|---|---|---|
| Shape | `VM.Standard.E5.Flex` | AMD x86_64, available to LiveLabs and most tenancies |
| OCPUs | 4 (8 vCPUs) | Database (Free uses up to 2 CPUs), Flask + OAMP, Vite, Jupyter kernel, GNOME + Chrome |
| Memory | 32 GB | Database Free caps itself at 2 GB; the desktop, Chrome and the kernel take most of the rest |
| Boot volume | 100 GB | The database container image is about 10 GB, plus Docker layers, venv and node_modules |
| OS | Oracle Linux 8 | LiveLabs asks authors to avoid OL9 for noVNC images (open issue with their scripts) |

The stack defaults to these values. Its schema rejects fewer than 2 OCPUs or less than 16 GB.

## How LiveLabs custom images work

Sources: the LiveLabs author guides in [oracle-livelabs/common](https://github.com/oracle-livelabs/common/tree/main/sample-livelabs-templates/create-labs/labs):
[Setup Graphical Remote Desktop](https://oracle-livelabs.github.io/common/sample-livelabs-templates/create-labs/labs/workshops/livelabs/?lab=6-labs-setup-graphical-remote-desktop),
[Create Custom Image for Marketplace](https://oracle-livelabs.github.io/common/sample-livelabs-templates/create-labs/labs/workshops/livelabs/?lab=7-labs-create-custom-image-for-marketplace),
[Publish Image to Marketplace](https://oracle-livelabs.github.io/common/sample-livelabs-templates/create-labs/labs/workshops/livelabs/?lab=8-labs-publish-custom-image-to-marketplace),
[Update the Image on Your Sandbox](https://oracle-livelabs.github.io/common/sample-livelabs-templates/create-labs/labs/workshops/livelabs/?lab=12-add-custom-image-to-workshop),
[Publish Your Workshop / Request the Green Button](https://oracle-livelabs.github.io/common/sample-livelabs-templates/create-labs/labs/workshops/livelabs/?lab=6-labs-publish).

1. Build an OL8 instance with the noVNC desktop and the workshop software.
2. Run the LiveLabs cleanup script and create a custom image.
3. Publish the image to Oracle Marketplace as a **private** listing (OCI Console > Marketplace > Publisher).
4. Register the listing and image in WMS (Self Service > Custom Images).
5. Merge the workshop markdown into an `oracle-livelabs` repo (PR titled with the WMS ID).
6. Request the green button in WMS (Publishing > Sandbox Environment > Run on LiveLabs Sandbox > Open Jira ticket). The LiveLabs team builds the sandbox stack around the image.

At provisioning LiveLabs injects instance metadata: `vncpwd` (random VNC password) and `desktop_guide_url`, `desktop_app1_url`, `desktop_app2_url`. When the desktop starts, Chrome opens the guide on the left and the two apps on the right.

## 1. Build the image

### Option A: one stack does the build (recommended)

```bash
bash livelabs/make-stack-zip.sh
```

In the OCI Console go to Developer Services > Resource Manager > Stacks > Create stack and upload `livelabs/dist/financial-fraud-agent-26ai-stack.zip`. Leave **Custom image OCID** empty and keep the instance defaults. Add an SSH key (you need SSH for the capture step) and an **OCI Generative AI API key**: the build needs it, because `seed.py`'s schema scan has OAMP extract memories with the model (without a key the install stops before provisioning instead of retrying for hours). Then apply. `prepare-capture.sh` removes the key from the image.

cloud-init clones `source_repo_url@source_repo_ref` to `/opt/ffa-src` and runs `setup-desktop.sh` and then `install-workshop.sh`. It takes about 30 minutes. To follow it:

```bash
ssh opc@<instance_public_ip> sudo tail -f /var/log/ffa-build.log
```

The build is done when the log ends with `ffa build finished`, followed by the `ffa-status` table.

### Option B: by hand on any OL8 instance

Launch an Oracle Linux 8 instance on `VM.Standard.E5.Flex` with 4 OCPUs, 32 GB and a 100 GB boot volume. The subnet needs ingress on 22, 80 and 6080. Then:

```bash
ssh opc@<ip>
sudo dnf -y install git
git clone https://github.com/jasperan-org/financial-fraud-agent-harness-workshop-lightweight.git
cd financial-fraud-agent-harness-workshop-lightweight
sudo bash livelabs/image/setup-desktop.sh      # LiveLabs noVNC, static hostname holserv1, user oracle
sudo OCI_GENAI_API_KEY=... bash livelabs/image/install-workshop.sh   # about 20 minutes
```

`install-workshop.sh` is safe to re-run after `git pull`. Provisioning goes through `.devcontainer/provision.sh`, the same idempotent provisioner the Codespace runs: it builds only the missing layers, and the install fails unless `provision.sh --probe-only` then reports all four layers `ok`. To seed with OAMP memory extraction, export `OCI_GENAI_API_KEY` (and optionally `OCI_GENAI_ENDPOINT`, `OCI_GENAI_FALLBACK_*`, `TAVILY_API_KEY`) for the run. `provision.sh` copies them into `app/.env`; `prepare-capture.sh` removes them before capture.

### What install-workshop.sh leaves on the instance

| Item | Value |
|---|---|
| Workshop copy | `/home/oracle/financial-fraud-agent` (owner `oracle`; venv in `.venv`) |
| Database | container `oracle-free`, `gvenzl/oracle-free:23-faststart`, `127.0.0.1:1521/FREEPDB1`, data in Docker volume `ffa_oracle-data` |
| Seeded state | `bootstrap.py`, `seed.py`, `setup_advanced.py` and `setup_deep_security.py` already run, as in the Codespace |
| `ffa-oracle.service` | `docker compose up -d --wait` (healthy before dependents start) |
| `ffa-backend.service` | Flask + Socket.IO on `:8000`, health at `/api/health` |
| `ffa-frontend.service` | `vite preview` of the production build on `127.0.0.1:3000`, proxying `/api` and `/socket.io` |
| `ffa-jupyter.service` | JupyterLab on `127.0.0.1:8888`, no token, root = the repository root (where both notebooks live), environment from `app/.env` |
| `ffa-firstboot.service` | runs once per instance, before the backend and Jupyter: new Flask secret; copies metadata `oci_genai_api_key`, `oci_genai_endpoint`, `llm_model`, `tavily_api_key`, `oci_genai_fallback_endpoint`, `oci_genai_fallback_api_key` into `app/.env`; re-seeds `FINANCE` and re-runs `setup_deep_security.py`, because the seed dates its AML patterns relative to when it runs and the Part 6 queue only looks 30 days back |
| Commands | `ffa-status [--wait N]`, `ffa-set-llm-key [KEY [ENDPOINT]]`, `ffa-restart` |
| sudoers | `/etc/sudoers.d/ffa` lets `oracle` restart exactly these units |
| noVNC wiring | `vncserver_oracle@:1.service` starts after `ffa-frontend` and `ffa-jupyter`; `init_ll_windows.sh` URLs set |

Only 22, 80 and 6080 are reachable from outside. The database, the API, the UI and Jupyter listen on loopback.

## 2. Check the desktop (no manual steps)

`setup-desktop.sh` already does the LiveLabs guide's manual desktop steps (Task 3). It marks GNOME initial setup done, pre-creates Chrome's first-run sentinels in both LiveLabs profiles, and installs a Chrome policy that turns off the default-browser, metrics and sign-in prompts. It also repairs two problems in the LiveLabs bundle:

- **Expired download URL.** The bundle fetches `livelabs-get_started.zip` (the window launcher) and `livelabs.ico` from an expired pre-authenticated URL that returns 404. The script rewrites it to the URL the other LiveLabs bundles use.
- **Root-owned `~/.config`.** The bundle leaves `~/.config` owned by root, which stops the desktop windows from opening. The script hands it back to `oracle`.

Open the `remote_desktop` stack output (Option B: the URL printed by `setup-desktop.sh`). The guide should open on the left, with JupyterLab (`notebook_student.ipynb`) and the chat UI as tabs on the right. The guide shows GitHub's 404 page until the markdown is live on `oracle-livelabs.github.io`.

## 3. Validate

On the builder, in a desktop terminal (user `oracle`):

```bash
ffa-status                     # every row OK; the key row says NOT SET
```

Keep LLM tests (chat, notebook, Part 6 triage) for the instance you launch from the captured image in step 4. Chat threads, OAMP memories and the `AGENT.AML_TRIAGE` ledger live in the database, and `prepare-capture.sh` does not reset it, so anything you run on the builder ships in the image.

## 4. Capture the image

```bash
sudo bash /home/oracle/financial-fraud-agent/livelabs/image/prepare-capture.sh
```

The script stops the services and shuts the database down cleanly. It removes the LLM keys, the Flask secret and the per-instance marker, restores pristine notebooks, and clears caches, logs and shell histories. Last, it runs the official `livelabs-image-cleanup.sh`, which locks passwords and removes SSH keys, so your session ends there. Use `SKIP_LIVELABS_CLEANUP=1` for a dry run that keeps the instance usable (`ffa-restart` brings it back).

In the OCI Console go to the instance > More actions > **Create custom image**. Then go to Edit image details and select every compatible shape except `BM.Standard.A1.160` and `VM.Standard.A1.Flex`.

Test it: create a new stack from the same zip with **Custom image OCID** set to the new image. The `remote_desktop` output appears after `novnc_delay_sec` (300 s). Check the desktop, run `ffa-status`, then `ffa-set-llm-key`, a few cells of `notebook_complete.ipynb`, and one starter prompt in the chat UI.

## 5. Marketplace listing

Follow [lab 8](https://oracle-livelabs.github.io/common/sample-livelabs-templates/create-labs/labs/workshops/livelabs/?lab=8-labs-publish-custom-image-to-marketplace) in your Marketplace Publisher tenancy:

1. Terms of use: one per tenancy, using the Oracle Standard Terms PDF linked in the lab.
2. Artifact: type Compute Image, this image, the same compatible shapes.
3. OCI application listing: package type Compute Image, price Free, the LiveLabs icon, support link livelabs.oracle.com.
4. Submit the revision. After approval, choose **Publish as Private** with Allowed tenancies left blank.

## 6. Register the image in WMS

In [WMS](https://livelabs.oracle.com/wms), go to Self Service > Custom Images > **Register Listing**. Enter the listing name exactly as in OMP, the Listing OCID and the App Catalog OCID. Add co-authors as support contacts. Then use **+** on the listing to add the image OCID and a version. Set Database = Oracle AI Database 26ai Free and tick **NoVNC**.

## 7. Workshop markdown

`financial-fraud-agent-26ai/` has `workshops/sandbox`, `workshops/desktop` (the guide that opens inside noVNC) and `workshops/tenancy`. Publish it the same way as `object-detection-yolo26-26ai` and `league-of-legends-ml-26ai`:

```bash
git clone git@github.com:jasperan/analytics-ai.git && cd analytics-ai
git remote add upstream https://github.com/oracle-livelabs/analytics-ai.git
git fetch upstream && git checkout -b financial-fraud-agent-26ai upstream/main
cp -r ../financial-fraud-agent-harness-workshop-lightweight/livelabs/financial-fraud-agent-26ai .
git add financial-fraud-agent-26ai && git commit -m "Add financial-fraud-agent-26ai LiveLabs workshop"
git push -u origin financial-fraud-agent-26ai
```

Open the PR against `oracle-livelabs/analytics-ai:main` with the WMS ID in the title. The repo's markdown and image-size checks run on the PR.

Dev preview from the fork's GitHub Pages: `https://jasperan.github.io/analytics-ai/financial-fraud-agent-26ai/workshops/sandbox/`.

## 8. Tenancy users: stack zip download

The tenancy labs link to the latest release asset of this repo:

```bash
bash livelabs/make-stack-zip.sh
gh release create livelabs-v1 livelabs/dist/financial-fraud-agent-26ai-stack.zip \
  --title "LiveLabs stack" --notes "Resource Manager stack for the financial-fraud-agent-26ai LiveLabs workshop"
```

Once the Marketplace listing is live, set `instance_image_id` (plus `use_marketplace_image=true`, `mp_listing_id` and `mp_listing_resource_version`) as defaults in `stack/variables.tf`, then cut a new release. Until then the stack builds from source on stock OL8 (about 30 minutes).

## 9. Green button (Jira) request

In WMS go to Publishing > Edit > Sandbox Environment > **Run on LiveLabs Sandbox** > Open Jira ticket. Use the summary `[Sandbox] WMS ID: <id> LL ID: <id> Build an Autonomous AML Agent with Oracle AI Database 26ai`, paste the WMS block into the description, and add:

```
Image: <OMP listing name>, image OCID <ocid> (registered in WMS, NoVNC enabled, OL8)
Shape: VM.Standard.E5.Flex, 4 OCPUs, 32 GB memory, 100 GB boot volume, 1 instance per user
Ingress: 22, 80, 6080 (noVNC). Everything else listens on loopback.
Metadata: vncpwd, desktop_guide_url=https://oracle-livelabs.github.io/analytics-ai/financial-fraud-agent-26ai/workshops/desktop/
          desktop_app1_url=http://localhost:8888/lab/tree/notebook_student.ipynb
          desktop_app2_url=http://localhost:3000
Optional metadata read at first boot: oci_genai_api_key, oci_genai_endpoint, llm_model, tavily_api_key,
          oci_genai_fallback_endpoint, oci_genai_fallback_api_key
          (OCI Generative AI OpenAI-compatible endpoint; without a key, learners run ffa-set-llm-key)
novnc_delay_sec: 300s (LiveLabs template default; vncserver also waits for ffa-frontend and ffa-jupyter)
Reference stack: livelabs/stack in jasperan-org/financial-fraud-agent-harness-workshop-lightweight
Sandbox guide: https://oracle-livelabs.github.io/analytics-ai/financial-fraud-agent-26ai/workshops/sandbox/
```

## Open decisions

- **LLM access in the sandbox.** The chat loop and the LLM notebook cells need an OCI Generative AI key. Ask the LiveLabs team whether the sandbox stack can inject a shared key as the `oci_genai_api_key` metadata. If not, learners bring their own key through `ffa-set-llm-key`. Everything else works without a key.
- **Database image source.** The image uses `gvenzl/oracle-free:23-faststart` from Docker Hub, the same image the Codespace is tested on. If Marketplace review objects to a non-Oracle registry, switch `image/docker-compose.yml` to `container-registry.oracle.com/database/free` and re-test `bootstrap.py`. Its ONNX staging uses `docker exec`/`docker cp` into `/opt/oracle/onnx_models`.
