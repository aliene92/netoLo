variable "cloud_id" {
  type        = string
  description = "Идентификатор облака Yandex Cloud"
  default     = "b1g0pnosh6pgnt1ptm7l"
}

variable "folder_id" {
  type        = string
  description = "Идентификатор каталога"
  default     = "b1gf19c7486aul904rei"
}

variable "sa_key_file" {
  type        = string
  description = "Путь к авторизованному ключу сервисного аккаунта"
  default     = "authorized_key.json"
}

variable "default_zone" {
  type        = string
  description = "Зона доступности"
  default     = "ru-central1-a"
}

variable "vpc_name" {
  type    = string
  default = "netology-vpc"
}

variable "public_subnet_name" {
  type    = string
  default = "public"
}

variable "public_subnet_cidr" {
  type    = list(string)
  default = ["192.168.10.0/24"]
}

variable "private_subnet_name" {
  type    = string
  default = "private"
}

variable "private_subnet_cidr" {
  type    = list(string)
  default = ["192.168.20.0/24"]
}

variable "nat_instance_ip" {
  type        = string
  description = "Внутренний адрес NAT-инстанса"
  default     = "192.168.10.254"
}

variable "nat_image_id" {
  type        = string
  description = "Готовый образ NAT-инстанса Yandex Cloud"
  default     = "fd80mrhj8fl2oe87o4e1"
}

variable "vm_image_family" {
  type    = string
  default = "ubuntu-2204-lts"
}

variable "private_vm_ip" {
  type    = string
  default = "192.168.20.10"
}

variable "vm_cores" {
  type    = number
  default = 2
}

variable "vm_memory" {
  type    = number
  default = 2
}

variable "vm_core_fraction" {
  type    = number
  default = 20
}

variable "vm_disk_size" {
  type    = number
  default = 10
}

variable "vm_user" {
  type    = string
  default = "ubuntu"
}

variable "public_key_path" {
  type    = string
  default = "C:/Users/alexey.markov/.ssh/ssh-key-winwrk.pub"
}

variable "labels" {
  type = map(string)
  default = {
    project = "netology"
    hw      = "15-1"
  }
}
