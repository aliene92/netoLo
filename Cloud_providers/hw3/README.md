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

* `yandex_kms_symmetric_key` с алгоритмом `AES_256` и автоматической ротацией
  раз в год;
* сервисному аккаунту `storage-sa` выдана роль `kms.keys.encrypterDecrypter`
  на этот ключ через `yandex_kms_symmetric_key_iam_binding`.

```console
$ yc kms symmetric-key get --name bucket-encryption-key
id: abjb1eq843hmk76l7a4q
folder_id: b1gf19c7486aul904rei
created_at: "2026-12-11T15:15:32Z"
name: bucket-encryption-key
description: Ключ для шифрования содержимого бакета Object Storage
labels:
  hw: 15-3
  project: netology
status: ACTIVE
primary_version:
  id: abjp7khv6lt2hsk7a613
  key_id: abjb1eq843hmk76l7a4q
  status: ACTIVE
  algorithm: AES_256
  created_at: "2026-12-11T15:15:32Z"
  primary: true
default_algorithm: AES_256
rotation_period: 31536000s
```

![scr1](scrs/scr1.png)
