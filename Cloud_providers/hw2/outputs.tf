output "bucket_name" {
  description = "Имя бакета Object Storage"
  value       = yandex_storage_bucket.images.bucket
}

output "image_url" {
  description = "Публичная ссылка на картинку в бакете"
  value       = local.image_url
}

output "instance_group_id" {
  description = "Идентификатор группы ВМ"
  value       = yandex_compute_instance_group.lamp.id
}

output "instance_group_ips" {
  description = "Внутренние и публичные адреса ВМ группы"
  value = {
    for i in yandex_compute_instance_group.lamp.instances :
    i.name => {
      internal = try(i.network_interface[0].ip_address, null)
      external = try(i.network_interface[0].nat_ip_address, null)
    }
  }
}

output "nlb_ip" {
  description = "Публичный адрес сетевого балансировщика"
  value = one([
    for l in yandex_lb_network_load_balancer.nlb.listener :
    one([for s in l.external_address_spec : s.address])
  ])
}

output "nlb_url" {
  description = "Ссылка на сайт через сетевой балансировщик"
  value = format("http://%s/", one([
    for l in yandex_lb_network_load_balancer.nlb.listener :
    one([for s in l.external_address_spec : s.address])
  ]))
}

#output "alb_ip" {
#  description = "Публичный адрес Application Load Balancer"
#  value = var.enable_alb ? try(
#    yandex_alb_load_balancer.alb[0].listener[0].endpoint[0].address[0].external_ipv4_address[0].address,
#    null
#  ) : null
#}
