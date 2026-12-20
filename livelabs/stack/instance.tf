data "oci_core_images" "ol8" {
  count                    = local.build_from_source ? 1 : 0
  compartment_id           = local.compartment_id
  operating_system         = "Oracle Linux"
  operating_system_version = "8"
  shape                    = var.instance_shape
  sort_by                  = "TIMECREATED"
  sort_order               = "DESC"

  # Plain platform images only (no GPU / Minimal variants).
  filter {
    name   = "display_name"
    values = ["^Oracle-Linux-8\\.\\d+-\\d{4}\\.\\d{2}\\.\\d{2}-\\d+$"]
    regex  = true
  }
}

resource "random_string" "vncpwd" {
  length  = 10
  upper   = true
  lower   = true
  numeric = true
  special = false
}

resource "oci_core_instance" "workshop" {
  availability_domain = coalesce(var.availability_domain_name, data.oci_identity_availability_domains.ads.availability_domains[0].name)
  compartment_id      = local.compartment_id
  display_name        = "ffa-workshop-${local.timestamp}"
  shape               = var.instance_shape

  shape_config {
    ocpus         = var.instance_ocpus
    memory_in_gbs = var.instance_memory_gbs
  }

  source_details {
    source_type             = "image"
    source_id               = local.image_id
    boot_volume_size_in_gbs = var.boot_volume_size_gbs
  }

  # IMDSv2 only. Required by tenancy policies that deny INSTANCE_CREATE unless
  # legacy (v1) metadata endpoints are disabled; every script here uses /opc/v2.
  instance_options {
    are_legacy_imds_endpoints_disabled = true
  }

  create_vnic_details {
    subnet_id        = local.subnet_id
    assign_public_ip = true
    hostname_label   = "ffaworkshop"
  }

  # vncpwd + desktop_*_url: LiveLabs noVNC contract. oci_genai_* (incl. the
  # fallback region) / llm_model / tavily_api_key: read by ffa-firstboot into
  # app/.env. Empty entries dropped.
  metadata = { for k, v in {
    vncpwd                      = random_string.vncpwd.result
    desktop_guide_url           = var.desktop_guide_url
    desktop_app1_url            = var.desktop_app1_url
    desktop_app2_url            = var.desktop_app2_url
    ssh_authorized_keys         = local.ssh_keys
    oci_genai_api_key           = var.oci_genai_api_key
    oci_genai_endpoint          = var.oci_genai_endpoint
    llm_model                   = var.llm_model
    tavily_api_key              = var.tavily_api_key
    oci_genai_fallback_endpoint = var.oci_genai_fallback_endpoint
    oci_genai_fallback_api_key  = var.oci_genai_fallback_api_key
    user_data = local.build_from_source ? base64encode(templatefile("${path.module}/cloud-init.sh.tftpl", {
      repo_url = var.source_repo_url
      repo_ref = var.source_repo_ref
    })) : ""
  } : k => v if v != "" }

  depends_on = [oci_core_app_catalog_subscription.mp_image_subscription]

  lifecycle {
    # display_name embeds timestamp(); the OL8 platform image id moves with new
    # releases. Neither should replace a running workshop instance.
    ignore_changes = [display_name, source_details[0].source_id, metadata["user_data"]]
  }
}

resource "time_sleep" "wait_for_desktop" {
  depends_on      = [oci_core_instance.workshop]
  create_duration = local.build_from_source ? "0s" : var.novnc_delay_sec
}
