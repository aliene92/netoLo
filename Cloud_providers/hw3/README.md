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

### Шифрование бакета

`terraform/storage.tf`: в `yandex_storage_bucket` добавлен блок

```hcl
server_side_encryption_configuration {
  rule {
    apply_server_side_encryption_by_default {
      kms_master_key_id = yandex_kms_symmetric_key.bucket.id
      sse_algorithm     = "aws:kms"
    }
  }
}
```

Права на ключ обязаны существовать до создания бакета, поэтому в бакете стоит
`depends_on` на IAM-биндинг. Без него создание падает с `PermissionDenied`.

Шифрование применяется по умолчанию ко всем объектам, которые попадают в бакет,
поэтому у самого `yandex_storage_object` ключ указывать не нужно — картинка
шифруется автоматически.

Конфигурация в состоянии Terraform:

```console
mrk@mrk-bnt:~/hw15-3$ terraform state show yandex_storage_bucket.images | grep -A5 server_side
    server_side_encryption_configuration {
        rule {
            apply_server_side_encryption_by_default {
                kms_master_key_id = "abjb1eq843hmk76l7a4q"
                sse_algorithm     = "aws:kms"
            }
        }
    }

```

### Проверка, что объект действительно зашифрован

`yc storage bucket get` конфигурацию шифрования не возвращает — этого поля
в выдаче просто нет. Проверять нужно через S3-совместимый API у самого объекта:

```console
$ yc storage s3api head-object --bucket markovalex-netology-kms-2026-12-08 --key image.jpg
etag: '"1ab2daace5a8eed64d147f13779bcbd3"'
request_id: f37c2ca04d22ba42
accept_ranges: bytes
content_length: "677888"
content_type: image/jpeg
last_modified_at: "2026-12-11T15:21:31Z"
server_side_encryption: aws:kms
sse_kms_key_id: abjb1eq843hmk76l7a4q
```

`sse_kms_key_id` объекта совпадает с идентификатором созданного ключа —
файл зашифрован именно им.

![Шифрование бакета](img/02-bucket-encryption.png)

### Доступность объекта не изменилась

Расшифровка происходит на стороне Object Storage прозрачно для клиента,
поэтому публичная ссылка продолжает работать:

```console
mrk@mrk-bnt:~/hw15-3$ curl -sI https://storage.yandexcloud.net/markovalex-netology-kms-2026-12-08/image.jpg | head -3
HTTP/2 200 
server: nginx
date: Fri, 11 Dec 2026 15:37:01 GMT

```

Это и есть смысл задания: шифруются данные, лежащие на дисках провайдера,
а не ограничивается доступ к ним.

---

## Задание 2. Статический сайт с HTTPS (выполнено вручную)

Выполняется не в Terraform: сертификат Let's Encrypt в Certificate Manager
выпускается после проверки прав на домен.

Использован домен `hw15.mrk.bar`, файлы страницы лежат
в `terraform/site/`.

### Порядок действий

**1. Бакет с именем, совпадающим с доменом.**

```console
mrk@mrk-bnt:~/hw15-3/site$ yc storage bucket create --name hw15.mrk.bar --public-read
name: hw15.mrk.bar
folder_id: b1gf19c7486aul904rei
anonymous_access_flags:
  read: true
default_storage_class: STANDARD
versioning: VERSIONING_DISABLED
created_at: "2026-12-11T15:43:17.581794Z"
resource_id: e3etrcpaaiks8aoeiusp
```
**2. Загрузка страниц.**

```bash
yc storage s3 cp index.html s3://hw15.mrk.bar/index.html
yc storage s3 cp error.html s3://hw15.mrk.bar/error.html
```
**3. Хостинг статического сайта** включён в настройках бакета: главная страница
`index.html`, страница ошибки `error.html`.

```console
mrk@mrk-bnt:~/hw15-3/site$ curl -sI http://hw15.mrk.bar.website.yandexcloud.net | head -3
HTTP/1.1 200 OK
Server: nginx
Date: Fri, 11 Dec 2026 15:47:39 GMT
```
**4. CNAME-запись** у регистратора домена:

```
hw15  CNAME  hw15.mrk.bar.website.yandexcloud.net.
```

```console
$ dig +short hw15.mrk.bar CNAME
hw15.mrk.bar.website.yandexcloud.net.

$ curl -sI http://hw15.mrk.bar | head -3
HTTP/1.1 200 OK
Server: nginx
Date: Mon, 07 Sep 2026 10:26:46 GMT
```
