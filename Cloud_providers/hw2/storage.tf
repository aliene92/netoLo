### ---------- Сервисный аккаунт для Object Storage ----------

resource "yandex_iam_service_account" "storage" {
  name        = "storage-sa"
  description = "Управление бакетом Object Storage из Terraform"
}

resource "yandex_resourcemanager_folder_iam_member" "storage_editor" {
  folder_id = var.folder_id
  role      = "storage.editor"
  member    = "serviceAccount:${yandex_iam_service_account.storage.id}"
}

### Статический ключ — Object Storage работает по S3-совместимому API,
### а не через IAM-токен, поэтому нужна именно пара access/secret.
resource "yandex_iam_service_account_static_access_key" "storage" {
  service_account_id = yandex_iam_service_account.storage.id
  description        = "Статический ключ для доступа к бакету"

  depends_on = [yandex_resourcemanager_folder_iam_member.storage_editor]
}

### ---------- Бакет ----------

resource "yandex_storage_bucket" "images" {
  access_key = yandex_iam_service_account_static_access_key.storage.access_key
  secret_key = yandex_iam_service_account_static_access_key.storage.secret_key
  bucket     = var.bucket_name
  max_size   = 1073741824

  # Публичное чтение объектов, но без листинга содержимого бакета.
  anonymous_access_flags {
    read        = true
    list        = false
    config_read = false
  }

}

### ---------- Картинка ----------

resource "yandex_storage_object" "image" {
  access_key   = yandex_iam_service_account_static_access_key.storage.access_key
  secret_key   = yandex_iam_service_account_static_access_key.storage.secret_key
  bucket       = yandex_storage_bucket.images.bucket
  key          = var.image_file
  source       = "${path.module}/files/${var.image_file}"
  content_type = var.image_content_type
}

locals {
  image_url = "https://storage.yandexcloud.net/${yandex_storage_bucket.images.bucket}/${yandex_storage_object.image.key}"
}
