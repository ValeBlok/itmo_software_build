# создаем openstack provider - для создания виртуалок и сетей
provider "openstack" {
  user_name           = var.project_user_name
  tenant_name         = var.project_name
  password            = var.project_user_password
  tenant_id           = var.project_id
  domain_name         = var.domain_name
  project_domain_name = var.domain_name
  auth_url            = var.openstack_auth_url
  region              = var.provider_region
}

# создаем selectel provider - для изменений dns
provider "selectel" {
  domain_name = var.domain_name
  username    = var.project_user_name
  password    = var.project_user_password
  auth_region = var.provider_region
  auth_url    = var.selectel_auth_url
}