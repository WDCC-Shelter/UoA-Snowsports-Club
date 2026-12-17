# The API server VM on Oracle Cloud (free tier). See infra/README.md
# ("Oracle Cloud server") before changing anything that would replace it.
module "server" {
  source = "../../modules/oci-server"

  compartment_id = var.oci_tenancy_ocid

  vcn = {
    display_name        = "UASC Production"
    dns_label           = "vcn06202229"
    cidr_block          = "10.0.0.0/16"
    internet_gateway    = "Internet Gateway UASC Production"
    subnet_display_name = "UASC Production"
    subnet_dns_label    = "subnet06202230"
    subnet_cidr_block   = "10.0.0.0/24"
  }

  # SSH stays open to the internet because the deploy workflows SSH in from
  # GitHub-hosted runners, whose IPs aren't fixed.
  ingress_tcp_ports = {
    "22"  = ""
    "443" = "HTTPS"
  }

  nsg_display_name = "ig-quick-action-NSG"

  instance = {
    display_name        = "UASC Production"
    availability_domain = "yywm:AP-SYDNEY-1-AD-1"
    fault_domain        = "FAULT-DOMAIN-2"
    shape               = "VM.Standard.E2.1.Micro"
    ocpus               = 1
    memory_in_gbs       = 1
    # Canonical-Ubuntu-24.04-2025.05.20-0, the image the VM was built from.
    image_id       = "ocid1.image.oc1.ap-sydney-1.aaaaaaaavlpts7ysq2avsu5ysulvfkwzyorbzmyhqnyoggansikwndi23njq"
    hostname_label = "uasc-production"
  }

  ssh_authorized_keys = file("${path.module}/ssh_authorized_keys.pub")
  user_data           = file("${path.module}/../../modules/oci-server/cloud-init.yaml")
}

output "server_public_ip" {
  description = "Goes in the SERVER_HOST secret of the server-production environment."
  value       = module.server.public_ip
  # SERVER_HOST is a secret and CI logs of this public repo are public.
  sensitive = true
}
