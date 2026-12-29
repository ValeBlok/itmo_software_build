# Уникальные-переменные-для-манифеста-кластера------------------------------
variable "cluster_name" {
  description = "Название кластера"
  type        = string
}
variable "region" {
  description = "Регион для кластера"
  type        = string
}
variable "flavor_id" {
  description = "Флавор серверов для кластера"
  type        = string
}
variable "image_id" {
  description = "ID используемого образа"
  type        = string
}
variable "template_file" {
  description = "Имя шаблона cloud config"
  type        = string
}
variable "server_group_id" {
  description = "ID сервер-группы, к которой принадлежит мастер"
  type        = string
}
variable "network_id" {
  description = "ID приватной сети"
  type        = string
}
variable "subnet_id" {
  description = "ID подсети, в которой выдаётся internal_ip"
  type        = string
}
variable "external_network_name" {
  description = "Имя внешней сети (пул floating IP)"
  type        = string
}
# --------------------------------------------------------------------------
# Переменные-для-cloud-init-шаблона-----------------------------------------
variable "ssh_content" {
  description = "Содержание файла с ssh ключами"
  type        = string
}
variable "cluster_token" {
  description = "Токен для подключения узлов к кластеру"
  type        = string
}
variable "server_url" {
  description = "URL сервера"
  type        = string
}
variable "rke2_version" {
  description = "Версия RKE2 для кластера"
  type        = string
}
# --------------------------------------------------------------------------
# Уникальные переменные для proxy-узла кластера-----------------------------
variable "vm_name" {
  description = "Имя узла"
  type        = string
}
variable "internal_ip" {
  description = "Внутренний IP для сервера"
  type        = string
}