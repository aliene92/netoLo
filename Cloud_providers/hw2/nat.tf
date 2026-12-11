### NAT-инстанс на готовом образе Yandex Cloud (fd80mrhj8fl2oe87o4e1).
resource "yandex_compute_instance" "nat" {
  name        = "nat-instance"
  hostname    = "nat-instance"
  platform_id = "standard-v3"
  zone        = var.default_zone
  labels      = var.labels

  resources {
    cores         = var.vm_cores
    memory        = var.vm_memory
    core_fraction = var.vm_core_fraction
  }

  boot_disk {
    initialize_params {
      name     = "nat-instance-boot"
      image_id = var.nat_image_id
      size     = var.vm_disk_size
      type     = "network-hdd"
    }
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.public.id
    ip_address         = var.nat_instance_ip
    nat                = true
    security_group_ids = [yandex_vpc_security_group.nat.id]
  }

  metadata = {
    user-data          = local.base_cloud_init
    serial-port-enable = 1
  }

  scheduling_policy {
    preemptible = false
  }
}
