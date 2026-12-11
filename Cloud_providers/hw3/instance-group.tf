locals {
  base_cloud_init = templatefile("${path.module}/files/cloud-init.yml", {
    vm_user        = var.vm_user
    ssh_public_key = trimspace(file(pathexpand(var.public_key_path)))
  })

  web_cloud_init = templatefile("${path.module}/files/web-init.yml.tftpl", {
    vm_user        = var.vm_user
    ssh_public_key = trimspace(file(pathexpand(var.public_key_path)))
    image_url      = local.image_url
  })
}

### ---------- Сервисный аккаунт группы ВМ ----------
### Группа сама создаёт и удаляет инстансы, поэтому ей нужны права в каталоге.

resource "yandex_iam_service_account" "ig" {
  name        = "instance-group-sa"
  description = "Управление инстансами из Instance Group"
}

resource "yandex_resourcemanager_folder_iam_member" "ig_editor" {
  folder_id = var.folder_id
  role      = "editor"
  member    = "serviceAccount:${yandex_iam_service_account.ig.id}"
}

### ---------- Группа ВМ фиксированного размера ----------

resource "yandex_compute_instance_group" "lamp" {
  name                = "lamp-instance-group"
  description         = "Группа веб-серверов LAMP за балансировщиком"
  folder_id           = var.folder_id
  service_account_id  = yandex_iam_service_account.ig.id
  deletion_protection = false
  labels              = var.labels

  instance_template {
    name        = "lamp-{instance.index}"
    hostname    = "lamp-{instance.index}"
    platform_id = "standard-v3"
    labels      = var.labels

    resources {
      cores         = var.vm_cores
      memory        = var.vm_memory
      core_fraction = var.vm_core_fraction
    }

    boot_disk {
      mode = "READ_WRITE"
      initialize_params {
        image_id = var.lamp_image_id
        size     = var.vm_disk_size
        type     = "network-hdd"
      }
    }

    network_interface {
      network_id         = yandex_vpc_network.main.id
      subnet_ids         = [yandex_vpc_subnet.public.id]
      nat                = true
      security_group_ids = [yandex_vpc_security_group.web.id]
    }

    metadata = {
      user-data          = local.web_cloud_init
      serial-port-enable = "1"
    }

    scheduling_policy {
      preemptible = true
    }
  }

  scale_policy {
    fixed_scale {
      size = var.ig_size
    }
  }

  allocation_policy {
    zones = [var.default_zone]
  }

  ### Восстановление ВМ: если инстанс удалён или не прошёл проверку,
  ### группа поднимает замену.
  deploy_policy {
    max_unavailable = 1
    max_expansion   = 1
    max_creating    = 2
    max_deleting    = 2
  }

  ### Проверка состояния ВМ по HTTP.
  health_check {
    interval            = 10
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 3

    http_options {
      port = 80
      path = "/"
    }
  }

  ### Целевая группа для сетевого балансировщика (NLB).
  load_balancer {
    target_group_name        = "lamp-target-group"
    target_group_description = "Целевая группа для network load balancer"
  }

  depends_on = [
    yandex_resourcemanager_folder_iam_member.ig_editor,
    yandex_storage_object.image,
  ]
}
