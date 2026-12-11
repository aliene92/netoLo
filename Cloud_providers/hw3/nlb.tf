### Сетевой балансировщик (L4). Целевая группа создаётся самой Instance Group,
### её идентификатор берём из атрибута группы.

resource "yandex_lb_network_load_balancer" "nlb" {
  name        = "lamp-network-lb"
  description = "Сетевой балансировщик перед группой LAMP"
  type        = "external"
  labels      = var.labels

  listener {
    name        = "http"
    port        = 80
    target_port = 80
    protocol    = "tcp"

    external_address_spec {
      ip_version = "ipv4"
    }
  }

  attached_target_group {
    target_group_id = yandex_compute_instance_group.lamp.load_balancer[0].target_group_id

    healthcheck {
      name                = "http"
      interval            = 5
      timeout             = 2
      healthy_threshold   = 2
      unhealthy_threshold = 3

      http_options {
        port = 80
        path = "/"
      }
    }
  }
}
