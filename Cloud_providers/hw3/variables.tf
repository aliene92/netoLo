### ---------- Доступ к облаку ----------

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
  default     = "~/.yc-keys/authorized_key.json"
}

variable "default_zone" {
  type        = string
  description = "Зона доступности"
  default     = "ru-central1-a"
}

### ---------- Сеть ----------

variable "vpc_name" {
  type    = string
  default = "netology-vpc"
}

variable "public_subnet_cidr" {
  type    = list(string)
  default = ["192.168.10.0/24"]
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

### ---------- KMS ----------

variable "kms_key_algorithm" {
  type        = string
  description = "Алгоритм ключа шифрования"
  default     = "AES_256"
}

variable "kms_rotation_period" {
  type        = string
  description = "Период автоматической ротации ключа"
  default     = "8760h" # один год
}

### ---------- Object Storage ----------

variable "bucket_name" {
  type        = string
  description = "Имя бакета. Должно быть уникальным в пределах всего Object Storage"
  default     = "markovalex-netology-kms-2026-12-08"
}

variable "image_file" {
  type        = string
  description = "Имя файла с картинкой в каталоге files/"
  default     = "image.jpg"
}

variable "image_content_type" {
  type    = string
  default = "image/jpeg"
}

### ---------- Группа ВМ ----------

variable "lamp_image_id" {
  type        = string
  description = "Образ LAMP из Marketplace Yandex Cloud"
  default     = "fd827b91d99psvq5fjit"
}

variable "ig_size" {
  type        = number
  description = "Количество ВМ в группе"
  default     = 3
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
  default = "~/.ssh/id_ed25519.pub"
}

variable "labels" {
  type = map(string)
  default = {
    project = "netology"
    hw      = "15-3"
  }
}
