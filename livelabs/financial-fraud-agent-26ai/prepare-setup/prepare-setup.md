# Prepare Setup

## Introduction

This lab is for the **run-on-your-own-tenancy** path. Before you create the OCI Resource Manager stack, confirm that your tenancy has room for the workshop VM and download the stack archive. If you are using a LiveLabs sandbox reservation, the compute instance is already provisioned for you; skip this lab and continue with **Initialize Environment**.

The `financial-fraud-agent-26ai-stack.zip` stack creates a new VCN and one compute instance running Oracle AI Database 26ai Free in Docker, the seeded `FINANCE` demo schema, the ONNX models, the skills, JupyterLab, the Flask backend, and the React chat UI. When the stack points at the workshop image, the instance is ready a few minutes after the apply job finishes. Without the image, the stack installs everything from source on Oracle Linux 8, which takes about 30 minutes.

Estimated Time: 10 minutes

### Objectives

In this lab, you will:

* Confirm the tenancy quotas needed by the stack
* Download `financial-fraud-agent-26ai-stack.zip`
* Prepare the OCI Generative AI API key and endpoint details

### Prerequisites

This lab assumes you have:

* An Oracle Cloud tenancy where you can create a Resource Manager stack, a VCN, and a compute instance
* Permission to view Service Limits and request a quota increase if needed
* A terminal or web browser for downloading the stack archive

## Task 1: Check tenancy quotas

The stack defaults to a `VM.Standard.E5.Flex` instance with 4 OCPUs, 32 GB memory, and a 100 GB boot volume in a new VCN. It opens ingress on ports 22 (SSH), 80, and 6080 (noVNC) and assigns a public IP; the stack outputs `instance_public_ip`.

1. Confirm that your tenancy has capacity in your home region for the compute shape, boot volume, VCN, and public IP.

    In the OCI Console, open **Governance & Administration > Tenancy Management > Limits, Quotas and Usage** (or **Service Limits**). Check the limits and availability for:

    * `VM.Standard.E5.Flex` — 4 OCPUs and 32 GB memory
    * Block Volume — 100 GB boot volume
    * VCN, public subnet, internet gateway, and an ephemeral or reserved public IP
    * Ingress on ports 22, 80, and 6080

2. Request a quota increase if any of these limits is below the stack defaults. You can also lower the OCPU and memory values when you create the stack, but the workshop is sized for 4 OCPUs and 32 GB memory.

## Task 2: Download the stack archive

1. Download the Resource Manager stack archive from the workshop release.

    ```
    <copy>
    curl -L -o financial-fraud-agent-26ai-stack.zip https://github.com/jasperan-org/financial-fraud-agent-harness-workshop-lightweight/releases/latest/download/financial-fraud-agent-26ai-stack.zip
    </copy>
    ```

    You can also open the download URL in a browser:

    ```
    <copy>
    https://github.com/jasperan-org/financial-fraud-agent-harness-workshop-lightweight/releases/latest/download/financial-fraud-agent-26ai-stack.zip
    </copy>
    ```

2. Confirm that the archive is present and not empty.

    ```
    <copy>
    ls -lh financial-fraud-agent-26ai-stack.zip
    </copy>
    ```

    Keep `financial-fraud-agent-26ai-stack.zip` where you can select it in the next lab.

## Task 3: Prepare the OCI Generative AI API key

The stack can configure the chat LLM during creation, or you can set it after deployment on the VM. The chat model is served through OCI Generative AI's OpenAI-compatible endpoint. Defaults are model `xai.grok-4.3` and endpoint `https://inference.generativeai.us-phoenix-1.oci.oraclecloud.com`.

1. Obtain an OCI Generative AI API key with access to the model in your chosen region. The notebook needs it from TODO 1 on (its checkpoint calls the model, and OAMP uses the model to extract memories), and so does every chat turn in the app.

2. If your key works in another region, note that region's endpoint, for example `https://inference.generativeai.us-chicago-1.oci.oraclecloud.com`. You can paste the key during stack creation or leave it blank and run `ffa-set-llm-key` on the VM after deployment.

3. Optionally note a second region's endpoint and key. The workshop's model router switches to that region when the first one rate-limits, which helps during Part 6, where every alert takes several model calls.

4. Optionally note a Tavily API key if you want the app's live news search tool. Leave it blank to keep the tool disabled.

## Learn More

* [Resource Manager documentation](https://docs.oracle.com/en-us/iaas/Content/ResourceManager/home.htm)
* [OCI Service Limits](https://docs.oracle.com/en-us/iaas/Content/General/Concepts/servicelimits.htm)
* [Oracle AI Database 26ai documentation](https://docs.oracle.com/en/database/oracle/oracle-database/26/)

## Acknowledgements

* **Author** - Ignacio Martinez, Principal Advocate, Oracle AI Developer Experience
* **Last Updated By/Date** - Ignacio Martinez, December 2026
