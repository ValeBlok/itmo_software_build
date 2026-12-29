# Настройки кластера (файл лежит в git). Подхватывается terraform автоматически.

# Кластер и размещение
cluster_name        = "app"
region              = "ru-3"
city                = "spb"
image_name          = "Rocky10"
cidr                = "10.10.0.0/16"
server_group_policy = ["anti-affinity"]

# RKE2
rke2_version = "v1.34.3+rke2r1"
tls_sans     = ["master.vale-project.tech"]
server_url   = "https://master.vale-project.tech:9345"
