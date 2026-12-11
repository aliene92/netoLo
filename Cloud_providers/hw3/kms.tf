### ---------- Ключ шифрования KMS ----------

resource "yandex_kms_symmetric_key" "bucket" {
  name              = "bucket-encryption-key"
  description       = "Ключ для шифрования содержимого бакета Object Storage"
  default_algorithm = var.kms_key_algorithm
  rotation_period   = var.kms_rotation_period
  labels            = var.labels
}

### Сервисному аккаунту бакета нужно право шифровать и расшифровывать этим
### ключом. Без него создание бакета с SSE падает с PermissionDenied.
resource "yandex_kms_symmetric_key_iam_binding" "storage_encrypter" {
  symmetric_key_id = yandex_kms_symmetric_key.bucket.id
  role             = "kms.keys.encrypterDecrypter"

  members = [
    "serviceAccount:${yandex_iam_service_account.storage.id}",
  ]
}
