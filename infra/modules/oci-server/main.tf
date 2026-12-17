# One free-tier VM with its own VCN. Everything here was created by the
# OCI console's "create instance" quick action and later imported, so most
# resources are the VCN's *default* route table, security list and DHCP
# options rather than separate ones.

resource "oci_core_vcn" "this" {
  compartment_id = var.compartment_id
  display_name   = var.vcn.display_name
  dns_label      = var.vcn.dns_label
  cidr_blocks    = [var.vcn.cidr_block]

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_core_internet_gateway" "this" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.this.id
  display_name   = var.vcn.internet_gateway
  enabled        = true
}

resource "oci_core_default_route_table" "this" {
  manage_default_resource_id = oci_core_vcn.this.default_route_table_id
  display_name               = "Default Route Table for ${var.vcn.display_name}"

  route_rules {
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_internet_gateway.this.id
  }
}

resource "oci_core_default_dhcp_options" "this" {
  manage_default_resource_id = oci_core_vcn.this.default_dhcp_options_id
  display_name               = "Default DHCP Options for ${var.vcn.display_name}"

  options {
    type        = "DomainNameServer"
    server_type = "VcnLocalPlusInternet"
  }

  options {
    type                = "SearchDomain"
    search_domain_names = ["${var.vcn.dns_label}.oraclevcn.com"]
  }
}

# The firewall the VM actually relies on. The NSG below only allows egress.
resource "oci_core_default_security_list" "this" {
  manage_default_resource_id = oci_core_vcn.this.default_security_list_id
  display_name               = "Default Security List for ${var.vcn.display_name}"

  egress_security_rules {
    destination      = "0.0.0.0/0"
    destination_type = "CIDR_BLOCK"
    protocol         = "all"
    stateless        = false
  }

  dynamic "ingress_security_rules" {
    for_each = var.ingress_tcp_ports
    content {
      protocol    = "6"
      source      = "0.0.0.0/0"
      source_type = "CIDR_BLOCK"
      stateless   = false
      description = ingress_security_rules.value == "" ? null : ingress_security_rules.value

      tcp_options {
        min = tonumber(ingress_security_rules.key)
        max = tonumber(ingress_security_rules.key)
      }
    }
  }

  # Path MTU discovery, from the OCI defaults.
  ingress_security_rules {
    protocol    = "1"
    source      = "0.0.0.0/0"
    source_type = "CIDR_BLOCK"
    stateless   = false

    icmp_options {
      type = 3
      code = 4
    }
  }

  ingress_security_rules {
    protocol    = "1"
    source      = var.vcn.cidr_block
    source_type = "CIDR_BLOCK"
    stateless   = false

    icmp_options {
      type = 3
    }
  }
}

resource "oci_core_subnet" "this" {
  compartment_id             = var.compartment_id
  vcn_id                     = oci_core_vcn.this.id
  display_name               = var.vcn.subnet_display_name
  dns_label                  = var.vcn.subnet_dns_label
  cidr_block                 = var.vcn.subnet_cidr_block
  prohibit_public_ip_on_vnic = false
  route_table_id             = oci_core_vcn.this.default_route_table_id
  dhcp_options_id            = oci_core_vcn.this.default_dhcp_options_id
  security_list_ids          = [oci_core_vcn.this.default_security_list_id]
}

resource "oci_core_network_security_group" "this" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.this.id
  display_name   = var.nsg_display_name
}

resource "oci_core_network_security_group_security_rule" "egress" {
  network_security_group_id = oci_core_network_security_group.this.id
  direction                 = "EGRESS"
  protocol                  = "all"
  destination               = "0.0.0.0/0"
  destination_type          = "CIDR_BLOCK"
  stateless                 = false
}

resource "oci_core_instance" "this" {
  compartment_id      = var.compartment_id
  display_name        = var.instance.display_name
  availability_domain = var.instance.availability_domain
  fault_domain        = var.instance.fault_domain
  shape               = var.instance.shape

  shape_config {
    ocpus         = var.instance.ocpus
    memory_in_gbs = var.instance.memory_in_gbs
  }

  source_details {
    source_type = "image"
    source_id   = var.instance.image_id
  }

  create_vnic_details {
    subnet_id        = oci_core_subnet.this.id
    display_name     = var.instance.display_name
    hostname_label   = var.instance.hostname_label
    assign_public_ip = true
    nsg_ids          = [oci_core_network_security_group.this.id]
  }

  metadata = {
    ssh_authorized_keys = var.ssh_authorized_keys
    user_data           = base64encode(var.user_data)
  }

  availability_config {
    recovery_action = "RESTORE_INSTANCE"
  }

  instance_options {
    are_legacy_imds_endpoints_disabled = false
  }

  lifecycle {
    prevent_destroy = true
    # user_data only matters at first boot. The imported VMs were set up by
    # hand (and by the setup-host workflow), so never diff against it.
    # assign_public_ip isn't returned by the API after import.
    ignore_changes = [
      metadata["user_data"],
      create_vnic_details[0].assign_public_ip,
    ]
  }
}
