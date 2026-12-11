# Домашнее задание к занятию «Организация сети»

Выполнено в Yandex Cloud (зона `ru-central1-a`) с помощью Terraform v1.17.3 on windows_amd64,
провайдер `yandex-cloud/yandex` v0.225.0.

## Структура репозитория

```
.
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
terraform init
terraform validate
terraform apply
```

---

## Задание 1. Yandex Cloud

### 1. Пустая VPC

Создана сеть `netology-vpc` (`./network.tf`), зона `ru-central1-a`.

### 2. Публичная подсеть

* Подсеть `public`, CIDR `192.168.10.0/24`.
* NAT-инстанс с фиксированным внутренним адресом `192.168.10.254`,
  образ `fd80mrhj8fl2oe87o4e1`, выдан публичный IP.
* ВМ `public-vm` с публичным IP.

### 3. Приватная подсеть

* Подсеть `private`, CIDR `192.168.20.0/24`.
* Таблица маршрутизации `private-nat-route-table` со статическим маршрутом
  `0.0.0.0/0 -> 192.168.10.254`, привязана к подсети `private`.
* ВМ `private-vm` (`192.168.20.10`) только с внутренним IP.

---

## Результат `terraform apply`

```
Apply complete! Resources: 7 added, 0 changed, 0 destroyed.

Outputs:

nat_instance_private_ip = "192.168.10.254"
nat_instance_public_ip = "89.169.137.196"
private_vm_ip = "192.168.20.10"
public_vm_private_ip = "192.168.10.28"
public_vm_public_ip = "89.169.138.240"
ssh_private_vm = "ssh -J ubuntu@89.169.138.240 ubuntu@192.168.20.10"
ssh_public_vm = "ssh -A ubuntu@89.169.138.240"
vpc_id = "enpbj7apnvfp8l43i94n"
```

## Проверка: интернет с публичной ВМ

```console
$ ssh -A ubuntu@84.201.135.135

ubuntu@public-vm:~$ ip -br a
lo               UNKNOWN        127.0.0.1/8 ::1/128
eth0             UP             192.168.10.34/24 metric 100 fe80::d20d:e0ff:fe08:8a61/64

ubuntu@public-vm:~$ ping -c 4 8.8.8.8
PING 8.8.8.8 (8.8.8.8) 56(84) bytes of data.
64 bytes from 8.8.8.8: icmp_seq=1 ttl=107 time=16.6 ms
64 bytes from 8.8.8.8: icmp_seq=2 ttl=107 time=16.2 ms
64 bytes from 8.8.8.8: icmp_seq=3 ttl=107 time=16.4 ms
64 bytes from 8.8.8.8: icmp_seq=4 ttl=107 time=16.3 ms

--- 8.8.8.8 ping statistics ---
4 packets transmitted, 4 received, 0% packet loss, time 3005ms
rtt min/avg/max/mdev = 16.200/16.376/16.563/0.129 ms

ubuntu@public-vm:~$ curl -s ifconfig.me
84.252.131.9
```

Публичная ВМ выходит в интернет напрямую — внешний адрес совпадает с её
собственным публичным IP.

## Проверка: интернет с приватной ВМ через NAT

Подключение выполнено с публичной ВМ (SSH-агент проброшен через `ssh -A`).

```console
ubuntu@public-vm:~$ ssh ubuntu@192.168.20.10

ubuntu@private-vm:~$ ip -br a
lo               UNKNOWN        127.0.0.1/8 ::1/128
eth0             UP             192.168.20.10/24 metric 100 fe80::d20d:eeff:fe3c:b844/64

ubuntu@private-vm:~$ ip route show
default via 192.168.20.1 dev eth0 proto dhcp src 192.168.20.10 metric 100
192.168.20.0/24 dev eth0 proto kernel scope link src 192.168.20.10 metric 100
192.168.20.1 dev eth0 proto dhcp scope link src 192.168.20.10 metric 100
192.168.20.2 dev eth0 proto dhcp scope link src 192.168.20.10 metric 100

ubuntu@private-vm:~$ ping -c 4 8.8.8.8
PING 8.8.8.8 (8.8.8.8) 56(84) bytes of data.
64 bytes from 8.8.8.8: icmp_seq=1 ttl=104 time=17.8 ms
64 bytes from 8.8.8.8: icmp_seq=2 ttl=104 time=16.8 ms
64 bytes from 8.8.8.8: icmp_seq=3 ttl=104 time=16.8 ms
64 bytes from 8.8.8.8: icmp_seq=4 ttl=104 time=16.9 ms

--- 8.8.8.8 ping statistics ---
4 packets transmitted, 4 received, 0% packet loss, time 3006ms
rtt min/avg/max/mdev = 16.807/17.097/17.795/0.405 ms

ubuntu@private-vm:~$ curl -s ifconfig.me
111.88.255.12

ubuntu@private-vm:~$ sudo apt-get update
Hit:1 http://mirror.yandex.ru/ubuntu jammy InRelease
Get:2 http://mirror.yandex.ru/ubuntu jammy-updates InRelease [128 kB]
Get:3 http://mirror.yandex.ru/ubuntu jammy-backports InRelease [127 kB]
Get:4 http://mirror.yandex.ru/ubuntu jammy-updates/main amd64 Packages [3794 kB]
Get:5 http://security.ubuntu.com/ubuntu jammy-security InRelease [129 kB]
...
Fetched 27.0 MB in 4s (6114 kB/s)
Reading package lists... Done
```

**Подтверждение работы NAT:** на приватной ВМ нет публичного адреса на
интерфейсе, а `curl ifconfig.me` возвращает `111.88.255.12` — публичный IP
NAT-инстанса. Значит, исходящий трафик приватной подсети действительно
проходит через NAT-инстанс по статическому маршруту `0.0.0.0/0`.

---

## Скриншоты консоли Yandex Cloud

### Подсети VPC
![Подсети VPC](img/01-vpc-subnets.png)

### Таблица маршрутизации
![Таблица маршрутизации](img/02-route-table.png)

### Список виртуальных машин
![Виртуальные машины](img/03-compute-instances.png)

### NAT-инстанс
![NAT-инстанс](img/04-nat-instance.png)

---

## Задание 2. AWS (дополнительное)

Не выполнялось.
