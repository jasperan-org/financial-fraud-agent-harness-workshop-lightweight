# Deploy the Stack

## Introduction

In this lab you create an OCI Resource Manager stack from `financial-fraud-agent-26ai-stack.zip`, apply it with the default settings, and open the noVNC desktop from the stack outputs.

The stack provisions a new VCN and a `VM.Standard.E5.Flex` compute instance with 4 OCPUs, 32 GB memory, and a 100 GB boot volume. It opens ingress on ports 22 (SSH), 80, and 6080 (noVNC). On first boot the image starts Oracle AI Database 26ai Free, the `FINANCE` seed, the ONNX embedder, the skillbox, JupyterLab, the Flask backend, and the React chat UI.

Estimated Time: 20 minutes

### Objectives

In this lab, you will:

* Create a Resource Manager stack from the workshop archive
* Apply the stack with the default compute and networking values
* Open the `remote_desktop` output URL and note the `instance_public_ip` output

### Prerequisites

This lab assumes you have:

* Completed **Lab 1: Prepare Setup**
* `financial-fraud-agent-26ai-stack.zip` downloaded locally
* Quota for `VM.Standard.E5.Flex` (4 OCPUs, 32 GB memory), a 100 GB boot volume, and a VCN in your home region
* An OCI Generative AI API key (you can also add it after deployment)

## Task 1: Create the Resource Manager stack

1. Open the OCI Console in your home region and go to **Developer Services > Resource Manager > Stacks**.

2. Click **Create stack**.

3. Select the option to upload a Terraform configuration archive, choose `financial-fraud-agent-26ai-stack.zip`, and click **Next**.

4. Enter a stack name and description (for example `financial-fraud-agent-26ai`), confirm the compartment, and click **Next**.

## Task 2: Configure and apply the stack

1. Keep the default values for the compute instance and network:

    * Shape: `VM.Standard.E5.Flex`
    * OCPUs: 4
    * Memory: 32 GB
    * Boot volume: 100 GB
    * Network: new VCN

2. Paste your key into **OCI Generative AI API key**. To use a different region or model, change **OCI Generative AI endpoint** and **Model**; otherwise keep the defaults (`https://inference.generativeai.us-phoenix-1.oci.oraclecloud.com` and `xai.grok-4.3`). If you have a key for a second region, fill in **Fallback endpoint** and **Fallback API key**.

    When **Custom image OCID** (under **Advanced**) is empty, the stack builds the workshop from source and the key is required: the database seed calls the model. When it points at the workshop image, you can leave the key blank and set it on the VM later with `ffa-set-llm-key`.

3. Review the variables and create the stack. On the stack details page, click **Apply** (or select **Run apply** during creation if the option is shown).

4. Wait for the apply job to finish with state **Succeeded**. Then read the `workshop_notes` output. If it says the instance is building from source, the desktop is ready after about 30 minutes. With SSH access you can follow the build with `ssh opc@<instance_public_ip> sudo tail -f /var/log/ffa-build.log`.

## Task 3: Open the noVNC desktop

1. On the stack details page, open **Outputs**.

2. Find the `remote_desktop` output. Copy its URL and open it in a web browser. The URL already contains the generated desktop password and opens the noVNC session.

    The stack also outputs `instance_public_ip` for SSH access on port 22. Ports 22, 80, and 6080 are open in the stack's security list.

3. The noVNC desktop opens the workshop guide on the left and two Chrome tabs on the right: JupyterLab with `notebook_student.ipynb` and the chat UI at `http://localhost:3000`. Wait a moment if a service is still starting, then continue with **Initialize Environment**.

4. When you finish the workshop, destroy the stack from **Resource Manager > Stacks** to release the compute instance, VCN, and other resources. The common **Environment Cleanup** lab at the end of the tenancy workshop links to the cleanup steps.

## Learn More

* [Managing Resource Manager stacks and jobs](https://docs.oracle.com/en-us/iaas/Content/ResourceManager/Tasks/managingstacksandjobs.htm)
* [Resource Manager documentation](https://docs.oracle.com/en-us/iaas/Content/ResourceManager/home.htm)

## Acknowledgements

* **Author** - Ignacio Martinez, Principal Advocate, Oracle AI Developer Experience
* **Last Updated By/Date** - Ignacio Martinez, December 2026
