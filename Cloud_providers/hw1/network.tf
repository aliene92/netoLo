### Пустая VPC
resource "yandex_vpc_network" "main" {
  name        = var.vpc_name
  description = "VPC для домашнего задания «Организация сети»"
  labels      = var.labels
}

### Публичная подсеть
resource "yandex_vpc_subnet" "public" {
  name           = var.public_subnet_name
  description    = "Публичная подсеть ${join(",", var.public_subnet_cidr)}"
  zone           = var.default_zone
  network_id     = yandex_vpc_network.main.id
  v4_cidr_blocks = var.public_subnet_cidr
  labels         = var.labels
}

### Таблица маршрутизации: весь трафик приватной сети через NAT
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

### Приватная подсеть
resource "yandex_vpc_subnet" "private" {
  name           = var.private_subnet_name
  description    = "Приватная подсеть ${join(",", var.private_subnet_cidr)}"
  zone           = var.default_zone
  network_id     = yandex_vpc_network.main.id
  v4_cidr_blocks = var.private_subnet_cidr
  route_table_id = yandex_vpc_route_table.private_nat.id
  labels         = var.labels
}
