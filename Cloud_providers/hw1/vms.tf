data "yandex_compute_image" "ubuntu" {
  family = var.vm_image_family
}

locals {
  cloud_init = templatefile("${path.module}/cloud-init.yml", {
    vm_user        = var.vm_user
    ssh_public_key = trimspace(file(pathexpand(var.public_key_path)))
  })

  vm_metadata = {
    user-data          = local.cloud_init
    serial-port-enable = 1
  }
}

### Публичная ВМ (bastion)
resource "yandex_compute_instance" "public_vm" {
  name        = "public-vm"
  hostname    = "public-vm"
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
      name     = "public-vm-boot"
      image_id = data.yandex_compute_image.ubuntu.id
      size     = var.vm_disk_size
      type     = "network-hdd"
    }
  }

  network_interface {
    subnet_id = yandex_vpc_subnet.public.id
    nat       = true
  }

  metadata = local.vm_metadata

  scheduling_policy {
    preemptible = true
  }
}

### Приватная ВМ — без публичного адреса
resource "yandex_compute_instance" "private_vm" {
  name        = "private-vm"
  hostname    = "private-vm"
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
      name     = "private-vm-boot"
      image_id = data.yandex_compute_image.ubuntu.id
      size     = var.vm_disk_size
      type     = "network-hdd"
    }
  }

  network_interface {
    subnet_id  = yandex_vpc_subnet.private.id
    ip_address = var.private_vm_ip
    nat        = false
  }

  metadata = local.vm_metadata

  scheduling_policy {
    preemptible = true
  }

  depends_on = [yandex_compute_instance.nat]
}
