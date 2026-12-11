### Сеть перенесена из ДЗ 15.1 — инфраструктура блока 15 наращивается поверх неё.

resource "yandex_vpc_network" "main" {
  name        = var.vpc_name
  description = "VPC блока 15"
  labels      = var.labels
}

resource "yandex_vpc_subnet" "public" {
  name           = "public"
  description    = "Публичная подсеть ${join(",", var.public_subnet_cidr)}"
  zone           = var.default_zone
  network_id     = yandex_vpc_network.main.id
  v4_cidr_blocks = var.public_subnet_cidr
  labels         = var.labels
}

resource "yandex_vpc_route_table" "private_nat" {
  name        = "private-nat-route-table"
  description = "Дефолтный маршрут приватной сети через NAT-инстанс"
  network_id  = yandex_vpc_network.main.id
  labels      = var.labels

  static_route {
    destination_prefix = "0.0.0.0/0"
    next_hop_address   = var.nat_instance_ip
  }
}

resource "yandex_vpc_subnet" "private" {
  name           = "private"
  description    = "Приватная подсеть ${join(",", var.private_subnet_cidr)}"
  zone           = var.default_zone
  network_id     = yandex_vpc_network.main.id
  v4_cidr_blocks = var.private_subnet_cidr
  route_table_id = yandex_vpc_route_table.private_nat.id
  labels         = var.labels
}
