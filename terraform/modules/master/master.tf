# порт в приватной сети с фиксированным IP (security group — default)
resource "openstack_networking_port_v2" "master" {
  name               = var.vm_name
  region             = var.region
  network_id         = var.network_id
  fixed_ip {
    subnet_id  = var.subnet_id
    ip_address = var.internal_ip
  }
}

# публичный IP
resource "openstack_networking_floatingip_v2" "master" {
  region = var.region
  pool   = var.external_network_name
}

resource "openstack_networking_floatingip_associate_v2" "master" {
  region      = var.region
  floating_ip = openstack_networking_floatingip_v2.master.address
  port_id     = openstack_networking_port_v2.master.id
}

locals {
  # публичный IP добавляется в сертификат API автоматически — чтобы kubectl работал снаружи
  tls_sans = concat(var.tls_sans, [openstack_networking_floatingip_v2.master.address])

  cloud_init = templatefile("${path.module}/${var.template_file}", {
    internal_ip       = var.internal_ip
    ssh_content       = var.ssh_content
    cluster_token     = var.cluster_token
    tls_sans          = local.tls_sans
    server_url        = var.server_url
    rke2_version      = var.rke2_version
    monitoring_values = var.monitoring_values
  })
}

# создаем мастер-сервер
resource "openstack_compute_instance_v2" "master" {
  name      = var.vm_name
  region    = var.region
  flavor_id = var.flavor_id
  image_id  = var.image_id
  user_data = local.cloud_init
  network {
    port = openstack_networking_port_v2.master.id
  }
  lifecycle {
    ignore_changes = [image_id, user_data]
  }
  scheduler_hints {
    group = var.server_group_id
  }
}

# # ------------IP-адреса-----------------------------------

output "internal_ip" {
  value = var.internal_ip
}

output "public_ip" {
  value = openstack_networking_floatingip_v2.master.address
}

# # ------------Вывод-конфига-masters-----------------------------------

# это для того чтобы вывести готовые cloud конфиги и убедиться, что они правильные
output "generated-cloud-init" {
  value = {
    cloud-init = local.cloud_init
  }
}
