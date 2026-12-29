# Переменные кластера. Значения — в cluster.auto.tfvars,
# секретные (cluster_token) — в secrets.auto.tfvars.

# --------------------------------------------------------------------------
# Кластер и размещение
# --------------------------------------------------------------------------
variable "cluster_name" {
  description = "Название кластера (префикс имён ресурсов)"
  type        = string
}

variable "region" {
  description = "Регион Selectel для ресурсов кластера, например ru-1"
  type        = string
}

variable "city" {
  description = "Город кластера — префикс имён существующей сети и подсети (<city>-cloud-network)"
  type        = string
}

variable "image_name" {
  description = "Имя образа ОС для серверов"
  type        = string
}

variable "cidr" {
  description = "CIDR приватной подсети кластера (internal_ip узлов должны в неё входить)"
  type        = string
}

variable "dns_nameservers" {
  description = "DNS-резолверы для узлов в приватной подсети"
  type        = list(string)
  default     = ["188.93.16.19", "188.93.17.19"]
}

variable "server_group_policy" {
  description = "Политика размещения виртуалок на физических серверах"
  type        = list(string)
}



# --------------------------------------------------------------------------
# RKE2 (используется в cloud-init шаблонах)
# --------------------------------------------------------------------------
variable "rke2_version" {
  description = "Версия RKE2 (одинаковая для всех узлов)"
  type        = string
}

variable "cluster_token" {
  description = "Токен для подключения узлов к кластеру"
  type        = string
  sensitive   = true
}

variable "tls_sans" {
  description = "SAN для TLS-сертификата мастера (без точки). Публичный IP мастера добавляется автоматически"
  type        = list(string)
}

variable "server_url" {
  description = "Адрес, по которому воркеры подключаются к мастеру (https://<host>:9345)"
  type        = string

  validation {
    condition     = contains(var.tls_sans, split(":", trimprefix(var.server_url, "https://"))[0])
    error_message = "Хост из server_url должен присутствовать в tls_sans."
  }
}
