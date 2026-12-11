output "vpc_id" {
  description = "Идентификатор созданной VPC"
  value       = yandex_vpc_network.main.id
}

output "nat_instance_public_ip" {
  description = "Публичный IP NAT-инстанса — внешний адрес всей приватной сети"
  value       = yandex_compute_instance.nat.network_interface.0.nat_ip_address
}

output "nat_instance_private_ip" {
  value = yandex_compute_instance.nat.network_interface.0.ip_address
}

output "public_vm_public_ip" {
  value = yandex_compute_instance.public_vm.network_interface.0.nat_ip_address
}

output "public_vm_private_ip" {
  value = yandex_compute_instance.public_vm.network_interface.0.ip_address
}

output "private_vm_ip" {
  value = yandex_compute_instance.private_vm.network_interface.0.ip_address
}

output "ssh_public_vm" {
  value = "ssh -A ${var.vm_user}@${yandex_compute_instance.public_vm.network_interface.0.nat_ip_address}"
}

output "ssh_private_vm" {
  value = "ssh -J ${var.vm_user}@${yandex_compute_instance.public_vm.network_interface.0.nat_ip_address} ${var.vm_user}@${yandex_compute_instance.private_vm.network_interface.0.ip_address}"
}
