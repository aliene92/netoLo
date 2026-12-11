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

### ---------- Бакет с шифрованием на ключе KMS ----------

resource "yandex_storage_bucket" "images" {
  access_key = yandex_iam_service_account_static_access_key.storage.access_key
  secret_key = yandex_iam_service_account_static_access_key.storage.secret_key
  bucket     = var.bucket_name
  max_size   = 1073741824

  # Позволяет terraform destroy снести непустой бакет.
  force_destroy = true

  # Публичное чтение объектов, но без листинга содержимого бакета.
  anonymous_access_flags {
    read        = true
    list        = false
    config_read = false
  }

  ### Шифрование на стороне сервера ключом из KMS.
  ### Применяется по умолчанию ко всем объектам, которые кладут в бакет.
  server_side_encryption_configuration {
    rule {
      apply_server_side_encryption_by_default {
        kms_master_key_id = yandex_kms_symmetric_key.bucket.id
        sse_algorithm     = "aws:kms"
      }
    }
  }

  # Права на ключ должны существовать до создания бакета с SSE.
  depends_on = [yandex_kms_symmetric_key_iam_binding.storage_encrypter]
}

### ---------- Картинка ----------
### Объект наследует шифрование бакета — отдельно указывать ключ не нужно.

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
