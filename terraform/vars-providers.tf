# Доступ к Selectel и S3. Все значения — в secrets.auto.tfvars (не попадает в git).

# --------------------------------------------------------------------------
# Аккаунт и проект
# --------------------------------------------------------------------------
variable "domain_name" {
  description = "Номер аккаунта Selectel"
  type        = string
}

variable "project_name" {
  description = "Имя проекта Selectel"
  type        = string
}

variable "project_id" {
  description = "ID проекта Selectel"
  type        = string
}

# --------------------------------------------------------------------------
# Эндпоинты API
# --------------------------------------------------------------------------
variable "openstack_auth_url" {
  description = "Keystone URL для провайдера openstack"
  type        = string
  default     = "https://api.selvpc.ru/identity/v3"
}

variable "selectel_auth_url" {
  description = "Keystone URL для провайдера selectel"
  type        = string
  default     = "https://cloud.api.selcloud.ru/identity/v3"
}

variable "provider_region" {
  description = "Регион по умолчанию для провайдеров"
  type        = string
  default     = "ru-1"
}

# --------------------------------------------------------------------------
# Сервисный пользователь проекта (создаётся в панели Selectel)
# --------------------------------------------------------------------------
variable "project_user_name" {
  description = "Имя сервисного пользователя"
  type        = string
  sensitive   = true
}

variable "project_user_password" {
  description = "Пароль сервисного пользователя"
  type        = string
  sensitive   = true
}
