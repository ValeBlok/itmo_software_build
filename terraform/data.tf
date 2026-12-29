# внешняя сеть Selectel — для роутера и floating IP
data "openstack_networking_network_v2" "external_net" {
  external = true
  region   = var.region
}

# поиск образа
data "openstack_images_image_v2" "data-image" {
  name        = var.image_name
  most_recent = true
  region      = var.region
}
