variable "compartment_id" {
  description = "Compartment (or tenancy root) the network and VM live in."
  type        = string
}

variable "vcn" {
  description = "The VCN, its internet gateway and its single public subnet."
  type = object({
    display_name        = string
    dns_label           = string
    cidr_block          = string
    internet_gateway    = string
    subnet_display_name = string
    subnet_dns_label    = string
    subnet_cidr_block   = string
  })
}

variable "ingress_tcp_ports" {
  description = "TCP ports open to the internet on the subnet's default security list, as { port = description }. Use \"\" for no description."
  type        = map(string)
}

variable "nsg_display_name" {
  description = "Name of the network security group attached to the VM's VNIC."
  type        = string
}

variable "instance" {
  description = "The VM. Changing shape, image or boot volume replaces it, which also changes its ephemeral public IP."
  type = object({
    display_name        = string
    availability_domain = string
    fault_domain        = string
    shape               = string
    ocpus               = number
    memory_in_gbs       = number
    image_id            = string
    hostname_label      = string
  })
}

variable "ssh_authorized_keys" {
  description = "Public keys installed for the default `ubuntu` user."
  type        = string
}

variable "user_data" {
  description = "cloud-init config used only when the VM is (re)created. Changes to it never touch an existing VM."
  type        = string
}
