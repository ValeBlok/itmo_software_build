# создаем сервер-группу, все сервера в группе будут на разных хостах
resource "openstack_compute_servergroup_v2" "server-group" {
  name     = "${var.cluster_name}-server-group"
  policies = var.server_group_policy
  region   = var.region
}

module "master-s1" {
  source = "./modules/master"

  vm_name             = "${var.cluster_name}-s1"
  internal_ip         = "10.10.0.11"
  # https://docs.selectel.ru/en/cloud-servers/create/configurations/#server-flavors-full-list
  flavor_id           = "1314"
  # ---------------------------------------------
  cluster_name          = var.cluster_name
  region                = var.region
  image_id              = data.openstack_images_image_v2.data-image.id
  template_file         = "templates/master-template-rocky10-leader.tftpl"
  server_group_id       = openstack_compute_servergroup_v2.server-group.id
  network_id            = openstack_networking_network_v2.cluster.id
  subnet_id             = openstack_networking_subnet_v2.cluster.id
  external_network_name = data.openstack_networking_network_v2.external_net.name
  ssh_content           = file("${path.module}/ssh_keys.pub")
  cluster_token         = var.cluster_token
  tls_sans              = var.tls_sans
  monitoring_values     = file("${path.module}/../monitoring/monitoring-values.yaml")
  server_url            = var.server_url
  rke2_version          = var.rke2_version

  # cloud-init скачивает rke2 из интернета — роутер должен быть готов до создания сервера
  depends_on = [openstack_networking_router_interface_v2.cluster]
}

# output "master_s1_cloud_init" {
#   description = "Cloud-init конфигурации из модуля masters"
#   value = module.master-s1.generated-cloud-init
# }

module "worker-s1" {
  source = "./modules/proxy"

  vm_name             = "${var.cluster_name}-a1"
  internal_ip         = "10.10.0.12"
  # https://docs.selectel.ru/en/cloud-servers/create/configurations/#server-flavors-full-list
  flavor_id           = "1314"
  # ---------------------------------------------
  cluster_name          = var.cluster_name
  region                = var.region
  image_id              = data.openstack_images_image_v2.data-image.id
  template_file         = "templates/worker-template-rocky10.tftpl"
  server_group_id       = openstack_compute_servergroup_v2.server-group.id
  network_id            = openstack_networking_network_v2.cluster.id
  subnet_id             = openstack_networking_subnet_v2.cluster.id
  external_network_name = data.openstack_networking_network_v2.external_net.name
  ssh_content           = file("${path.module}/ssh_keys.pub")
  cluster_token         = var.cluster_token
  server_url            = var.server_url
  rke2_version          = var.rke2_version

  depends_on = [openstack_networking_router_interface_v2.cluster]
}
