output "public_ip" {
  description = "Ephemeral public IP of the VM. Changes if the VM is recreated."
  value       = oci_core_instance.this.public_ip
}

output "instance_id" {
  value = oci_core_instance.this.id
}
