# Домашнее задание к занятию «Организация сети»

Выполнено в Yandex Cloud (зона `ru-central1-a`) с помощью Terraform v1.16.1,
провайдер `yandex-cloud/yandex` v0.225.0.

## Файлы

```
    .
    ├── providers.tf         # провайдер yandex-cloud/yandex
    ├── variables.tf            # входные переменные
    ├── network.tf              # VPC, подсети public/private, route table (из ДЗ 15.1)
    ├── security-groups.tf      # группы безопасности, включая health-check балансировщиков
    ├── nat.tf                  # NAT-инстанс 192.168.10.254
    ├── storage.tf              # сервисный аккаунт, статический ключ, бакет, картинка
    ├── instance-group.tf       # Instance Group с шаблоном LAMP и health check
    ├── nlb.tf                  # сетевой балансировщик
    ├── alb.tf                  # Application Load Balancer (см. раздел 4)
    ├── outputs.tf              # адреса балансировщика и ссылка на картинку
    ├── example.tfvars          # шаблон terraform.tfvars
    └── files/
        ├── cloud-init.yml      # cloud-init для NAT
        ├── web-init.yml.tftpl  # cloud-init веб-серверов: стартовая страница с картинкой
        └── image.jpg           # картинка, которая загружается в бакет
```

## Запуск

```bash
terraform init
terraform apply
```

Сервисному аккаунту Terraform нужна роль `admin` на каталоге: роли `editor`
недостаточно, чтобы выдавать права другим сервисным аккаунтам, и создание
`yandex_resourcemanager_folder_iam_member` падает с `PermissionDenied`.

```bash
yc resource-manager folder add-access-binding <folder-id> \
  --role admin --subject serviceAccount:<terraform-sa-id>
```

---

## Задание 1. Yandex Cloud

### 1. Бакет Object Storage с публичной картинкой

`terraform/storage.tf`:

* создан сервисный аккаунт `storage-sa` с ролью `storage.editor`;
* для него выпущен статический ключ доступа — Object Storage работает по
  S3-совместимому API, а не через IAM-токен, поэтому нужна пара access/secret;
* создан бакет с публичным чтением объектов
  (`anonymous_access_flags { read = true, list = false }`);
* в бакет загружен файл `image.jpg` ресурсом `yandex_storage_object`.

Проверка публичной доступности:

```console
mrk@mrk-bnt:~/hw15-2$ curl -sI https://storage.yandexcloud.net/markovalex-netology-2026-12-07/image.jpg | head -3
HTTP/2 200 
server: nginx
date: Fri, 11 Dec 2026 14:31:34 GMT
```

![scr1](scrs/scr1.png)

### 2. Группа ВМ с шаблоном LAMP

`terraform/instance-group.tf`:

* `yandex_compute_instance_group` фиксированного размера, 3 ВМ
  (`scale_policy.fixed_scale.size = 3`);
* образ LAMP `fd827b91d99psvq5fjit`;
* все ВМ в публичной подсети `192.168.10.0/24`;
* стартовая страница формируется через `metadata.user-data` (cloud-init):
  `write_files` кладёт `index.html` в `/var/www/html/`, `runcmd` подставляет
  в неё имя хоста, чтобы было видно, какая ВМ ответила на запрос;
* на странице размещена ссылка на картинку из бакета;
* проверка состояния — блок `health_check` с
  `http_options { port = 80, path = "/" }`;
* группе выдан сервисный аккаунт `instance-group-sa` с ролью `editor` —
  без него группа не может создавать и удалять инстансы.

Отдельно стоит отметить группу безопасности `lamp-web-sg`: в ней есть правило
с `predefined_target = "loadbalancer_healthchecks"`. Без него балансировщик
не достучится до ВМ и все таргеты останутся в статусе `UNHEALTHY`.

```console
mrk@mrk-bnt:~/hw15-2$ terraform output instance_group_ips
{
  "lamp-1" = {
    "external" = "51.250.4.187"
    "internal" = "192.168.10.28"
  }
  "lamp-2" = {
    "external" = "51.250.12.216"
    "internal" = "192.168.10.22"
  }
  "lamp-3" = {
    "external" = "89.169.154.0"
    "internal" = "192.168.10.35"
  }
}

```

![scr2](scrs/scr2.png)
### 3. Сетевой балансировщик

`terraform/nlb.tf`: `yandex_lb_network_load_balancer` с внешним IPv4-листенером
на порту 80. Целевая группа создаётся самой Instance Group через блок
`load_balancer`, её идентификатор берётся из
`yandex_compute_instance_group.lamp.load_balancer[0].target_group_id`.

```console
mrk@mrk-bnt:~/hw15-2$ yc load-balancer network-load-balancer get --name lamp-network-lb
id: enpr67kqvb1ri3g5tnnc
folder_id: b1gf19c7486aul904rei
created_at: "2026-12-11T14:03:40Z"
name: lamp-network-lb
description: Сетевой балансировщик перед группой LAMP
labels:
  hw: 15-2
  project: netology
region_id: ru-central1
status: ACTIVE
type: EXTERNAL
listeners:
  - name: http
    address: 62.84.116.248
    port: "80"
    protocol: TCP
    ip_version: IPV4
    target_port: "80"
attached_target_groups:
  - target_group_id: enpt6sj5h48iklhu1kh6
    health_checks:
      - name: http
        interval: 5s
        timeout: 2s
        unhealthy_threshold: "3"
        healthy_threshold: "2"
        http_options:
          port: "80"
          path: /
```

Сайт: http://62.84.116.248/

![scr3](scrs/scr3.png)

#### Проверка балансировки

Запросы распределяются между всеми тремя ВМ:

```console
mrk@mrk-bnt:~/hw15-2$ for i in $(seq 1 12); do curl -s http://62.84.116.248/ | grep -o 'lamp-[0-9]*'; done
lamp-1
lamp-1
lamp-2
lamp-3
lamp-1
lamp-2
lamp-2
lamp-3
lamp-1
lamp-2
lamp-2
lamp-3
```

#### Проверка отказоустойчивости

Во время непрерывного опроса балансировщика вручную удалена ВМ `lamp-1`:

```console
$ yc compute instance delete fhmpolem3o32qqao7tob
done (33s)
```

Опрос не показал ни одной ошибки — оставшиеся две ВМ приняли нагрузку:

```console
$ while true; do curl -s -o /dev/null -w "%{http_code} " http://62.84.116.248/; sleep 2; done
200 200 200 200 200 200 200 200 200 200 200 200 200 200 200 200 200 200 200 200
200 200 200 200 200 200 200 200 200 200 200 200 200 200 200 200 200 200 200 200
200 200 200 200 200 200 200 200 200 200 200 200 200 200 200 200 200 200 200 200
```

Группа автоматически подняла замену — новый инстанс с другим ID и другим
адресом:

```console
$ yc compute instance-group list-instances --name lamp-instance-group
+----------------------+--------+---------------+---------------+----------------------+----------------+
|     INSTANCE ID      |  NAME  |  EXTERNAL IP  |  INTERNAL IP  |        STATUS        | STATUS MESSAGE |
+----------------------+--------+---------------+---------------+----------------------+----------------+
| fhmpolem3o32qqao7tob | lamp-1 | 51.250.4.187  | 192.168.10.28 | RUNNING_ACTUAL [43m] |                |
| fhmv0fk3jra0sh9f9gf7 | lamp-2 | 51.250.12.216 | 192.168.10.22 | RUNNING_ACTUAL [43m] |                |
| fhmm0v8e8m4l3kc7qun6 | lamp-3 | 89.169.154.0  | 192.168.10.35 | RUNNING_ACTUAL [41m] |                |
+----------------------+--------+---------------+---------------+----------------------+----------------+

```

Через минуту новая ВМ прошла health check и вернулась в целевую группу:

```console
mrk@mrk-bnt:~/hw15-2$ yc load-balancer target-group get --name lamp-target-group
id: enpt6sj5h48iklhu1kh6
folder_id: b1gf19c7486aul904rei
created_at: "2026-12-11T14:00:10Z"
name: lamp-target-group
description: Целевая группа для network load balancer
region_id: ru-central1
targets:
  - subnet_id: e9b9mks5pa6p2ioifeur
    address: 192.168.10.22
  - subnet_id: e9b9mks5pa6p2ioifeur
    address: 192.168.10.35
  - subnet_id: e9b9mks5pa6p2ioifeur
    address: 192.168.10.36


mrk@mrk-bnt:~/hw15-2$ for i in $(seq 1 9); do curl -s http://62.84.116.248/ | grep -o 'lamp-[0-9]*'; done
lamp-2
lamp-1
lamp-2
lamp-3
lamp-3
lamp-1
lamp-1
lamp-3
lamp-2
```

![scr4](scrs/scr4.png)
