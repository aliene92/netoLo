# Домашнее задание к занятию «Безопасность в облачных провайдерах»

Выполнено в Yandex Cloud (зона `ru-central1-a`) с помощью Terraform 1.9.8,
провайдер `yandex-cloud/yandex` v0.225.0.

Конфигурация продолжает инфраструктуру из ДЗ 15.1 и 15.2: та же сеть,
NAT-инстанс, группа ВМ с LAMP и сетевой балансировщик — к ним добавлено
шифрование бакета ключом KMS.

## Структура репозитория

```
.
├── providers.tf            # провайдер yandex-cloud/yandex
├── variables.tf            # входные переменные
├── network.tf              # VPC, подсети public/private, route table
├── security-groups.tf      # группы безопасности
├── nat.tf                  # NAT-инстанс 192.168.10.254
├── kms.tf                  # ключ KMS и права сервисному аккаунту
├── storage.tf              # бакет с server-side encryption на ключе KMS
├── instance-group.tf       # Instance Group с шаблоном LAMP
├── nlb.tf                  # сетевой балансировщик
├── outputs.tf              # адреса, ссылка на картинку, id ключа
├── example.tfvars          # шаблон terraform.tfvars
├── files/                  # cloud-init и картинка для бакета
└── site/                   # статическая страница для задания 2
    ├── index.html
    └── error.html
```

## Запуск

```bash
terraform init
terraform apply
```

Сервисному аккаунту Terraform нужна роль `admin` на каталоге — роли `editor`
недостаточно для выдачи прав другим сервисным аккаунтам:

```bash
yc resource-manager folder add-access-binding <folder-id> \
  --role admin --subject serviceAccount:<terraform-sa-id>
```

---

## Задание 1. Шифрование бакета ключом KMS

### Ключ KMS

`terraform/kms.tf`:
