# Домашнее задание к занятию «Организация сети»

Выполнено в Yandex Cloud (зона `ru-central1-a`) с помощью Terraform v1.17.3 on windows_amd64,
провайдер `yandex-cloud/yandex` v0.225.0.

## Структура репозитория

```
.
├── README.md
├── .gitignore
├── img/                     # скриншоты
└── terraform/
    ├── providers.tf         # провайдер yandex-cloud/yandex
    ├── variables.tf         # входные переменные
    ├── network.tf           # VPC, подсети public/private, route table
    ├── nat.tf               # NAT-инстанс 192.168.10.254
    ├── vms.tf               # публичная (bastion) и приватная ВМ
    ├── outputs.tf           # адреса и готовые ssh-команды
    ├── cloud-init.yml       # создание пользователя и загрузка SSH-ключа
    └── example.tfvars       # шаблон terraform.tfvars
```

## Запуск

```bash
cd terraform
cp example.tfvars terraform.tfvars   # подставить свои cloud_id и folder_id
terraform init
terraform apply
```

---

## Задание 1. Yandex Cloud

### 1. Пустая VPC

Создана сеть `netology-vpc` (`terraform/network.tf`), зона `ru-central1-a`.

### 2. Публичная подсеть
