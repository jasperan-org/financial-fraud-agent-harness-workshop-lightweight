# Created only when no existing public subnet is supplied.

resource "oci_core_vcn" "workshop" {
  count          = local.create_network ? 1 : 0
  compartment_id = local.compartment_id
  cidr_blocks    = ["10.0.0.0/16"]
  display_name   = "ffa-workshop-vcn"
  dns_label      = "ffavcn"
}

resource "oci_core_internet_gateway" "workshop" {
  count          = local.create_network ? 1 : 0
  compartment_id = local.compartment_id
  vcn_id         = oci_core_vcn.workshop[0].id
  display_name   = "ffa-workshop-igw"
}

resource "oci_core_route_table" "workshop" {
  count          = local.create_network ? 1 : 0
  compartment_id = local.compartment_id
  vcn_id         = oci_core_vcn.workshop[0].id
  display_name   = "ffa-workshop-rt"

  route_rules {
    destination       = "0.0.0.0/0"
    network_entity_id = oci_core_internet_gateway.workshop[0].id
  }
}

resource "oci_core_security_list" "workshop" {
  count          = local.create_network ? 1 : 0
  compartment_id = local.compartment_id
  vcn_id         = oci_core_vcn.workshop[0].id
  display_name   = "ffa-workshop-sl"

  egress_security_rules {
    protocol    = "all"
    destination = "0.0.0.0/0"
  }

  # SSH, noVNC through nginx (80) and websockify (6080). The database, agent
  # API, chat UI and JupyterLab listen on loopback only.
  dynamic "ingress_security_rules" {
    for_each = [22, 80, 6080]
    content {
      protocol = "6"
      source   = "0.0.0.0/0"
      tcp_options {
        min = ingress_security_rules.value
        max = ingress_security_rules.value
      }
    }
  }

  ingress_security_rules {
    protocol = "1"
    source   = "0.0.0.0/0"
    icmp_options {
      type = 3
      code = 4
    }
  }
}

resource "oci_core_subnet" "workshop" {
  count             = local.create_network ? 1 : 0
  compartment_id    = local.compartment_id
  vcn_id            = oci_core_vcn.workshop[0].id
  cidr_block        = "10.0.0.0/24"
  display_name      = "ffa-workshop-public"
  dns_label         = "pub"
  route_table_id    = oci_core_route_table.workshop[0].id
  security_list_ids = [oci_core_security_list.workshop[0].id]
}
