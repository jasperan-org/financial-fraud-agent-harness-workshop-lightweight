# Financial Fraud Agent workshop - Oracle Resource Manager stack.
# One VM.Standard.E5.Flex instance (4 OCPUs / 32 GB / 100 GB by default) with the
# noVNC remote desktop, Oracle AI Database 26ai Free, the agent app and JupyterLab.
#
# Two modes:
#   * instance_image_id set     -> boots the LiveLabs custom image (ready in ~5 min).
#   * instance_image_id empty   -> boots the latest Oracle Linux 8 platform image and
#                                  cloud-init builds everything from source_repo_url
#                                  (~30 min). This is also the image-builder instance.

terraform {
  required_version = ">= 1.2.0"
  required_providers {
    oci = {
      source  = "oracle/oci"
      version = ">= 5.0.0"
    }
    random = {
      source  = "hashicorp/random"
      version = ">= 3.3.2"
    }
    time = {
      source  = "hashicorp/time"
      version = ">= 0.9.0"
    }
  }
}

provider "oci" {
  tenancy_ocid = local.tenancy_ocid
  region       = local.region
}

locals {
  # Resource Manager injects tenancy_ocid/region/compartment_ocid; LiveLabs
  # sandbox provisioning injects the oci* names. Either works.
  tenancy_ocid   = coalesce(var.ociTenancyOcid, var.tenancy_ocid)
  region         = coalesce(var.ociRegionIdentifier, var.region)
  compartment_id = coalesce(var.ociCompartmentOcid, var.compartment_ocid)
  ssh_keys       = var.resUserPublicKey != "" ? var.resUserPublicKey : var.ssh_public_key

  existing_subnet_id = coalesce(var.ociPublicSubnetOcid, var.existing_subnet_id, "none")
  create_network     = local.existing_subnet_id == "none"
  subnet_id          = local.create_network ? oci_core_subnet.workshop[0].id : local.existing_subnet_id

  build_from_source = var.instance_image_id == ""
  image_id          = local.build_from_source ? data.oci_core_images.ol8[0].images[0].id : var.instance_image_id

  timestamp = formatdate("YYYYMMDDhhmm", timestamp())
}

data "oci_identity_availability_domains" "ads" {
  compartment_id = local.tenancy_ocid
}
