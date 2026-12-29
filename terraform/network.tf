# --------------------------------------------------------------------------
# Приватная сеть кластера: все узлы в одной подсети
# --------------------------------------------------------------------------
resource "openstack_networking_network_v2" "cluster" {
  name           = "${var.cluster_name}-network"
  region         = var.region
  admin_state_up = true
}

resource "openstack_networking_subnet_v2" "cluster" {
  name            = "${var.cluster_name}-subnet"
  region          = var.region
  network_id      = openstack_networking_network_v2.cluster.id
  cidr            = var.cidr
  dns_nameservers = var.dns_nameservers
}

# Роутер: выход в интернет и работа floating IP
resource "openstack_networking_router_v2" "cluster" {
  name                = "${var.cluster_name}-router"
  region              = var.region
  external_network_id = data.openstack_networking_network_v2.external_net.id
}

resource "openstack_networking_router_interface_v2" "cluster" {
  region    = var.region
  router_id = openstack_networking_router_v2.cluster.id
  subnet_id = openstack_networking_subnet_v2.cluster.id
}
