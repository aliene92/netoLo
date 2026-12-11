### Группа безопасности веб-серверов из Instance Group.
### Обязательно нужно правило для health-check балансировщиков —
### без него все таргеты остаются в статусе UNHEALTHY.
resource "yandex_vpc_security_group" "web" {
  name        = "lamp-web-sg"
  description = "Веб-серверы LAMP за балансировщиком"
  network_id  = yandex_vpc_network.main.id
  labels      = var.labels

  ingress {
    protocol          = "TCP"
    description       = "Проверки состояния от балансировщиков Yandex Cloud"
    predefined_target = "loadbalancer_healthchecks"
    port              = 80
  }

  ingress {
    protocol       = "TCP"
    description    = "HTTP из интернета"
    v4_cidr_blocks = ["0.0.0.0/0"]
    port           = 80
  }

  ingress {
    protocol       = "TCP"
    description    = "SSH"
    v4_cidr_blocks = ["0.0.0.0/0"]
    port           = 22
  }

  ingress {
    protocol       = "ANY"
    description    = "Внутренний трафик VPC"
    v4_cidr_blocks = concat(var.public_subnet_cidr, var.private_subnet_cidr)
  }

  egress {
    protocol       = "ANY"
    description    = "Весь исходящий трафик"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}

### Группа безопасности Application Load Balancer.
resource "yandex_vpc_security_group" "alb" {
  count = var.enable_alb ? 1 : 0

  name        = "lamp-alb-sg"
  description = "Application Load Balancer"
  network_id  = yandex_vpc_network.main.id
  labels      = var.labels

  ingress {
    protocol          = "TCP"
    description       = "Проверки состояния ALB"
    predefined_target = "loadbalancer_healthchecks"
    port              = 30080
  }

  ingress {
    protocol       = "TCP"
    description    = "HTTP из интернета"
    v4_cidr_blocks = ["0.0.0.0/0"]
    port           = 80
  }

  egress {
    protocol       = "ANY"
    description    = "Весь исходящий трафик"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}

### Группа безопасности NAT-инстанса.
resource "yandex_vpc_security_group" "nat" {
  name        = "nat-instance-sg"
  description = "NAT-инстанс"
  network_id  = yandex_vpc_network.main.id
  labels      = var.labels

  ingress {
    protocol       = "ANY"
    description    = "Трафик из внутренних подсетей"
    v4_cidr_blocks = concat(var.public_subnet_cidr, var.private_subnet_cidr)
  }

  ingress {
    protocol       = "TCP"
    description    = "SSH"
    v4_cidr_blocks = ["0.0.0.0/0"]
    port           = 22
  }

  egress {
    protocol       = "ANY"
    description    = "Весь исходящий трафик"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}
