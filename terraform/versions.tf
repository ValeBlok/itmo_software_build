terraform {
  # 1.9+ нужен для validation, которые ссылаются на другие переменные (vars-cluster.tf)
  required_version = ">= 1.9"

  required_providers {
    selectel = {
      source  = "selectel/selectel"
      version = "~> 7.4.1"
    }
    openstack = {
      source  = "terraform-provider-openstack/openstack"
      version = "2.0.0"
    }
  }

  # backend не указан — state хранится локально в terraform.tfstate
  # (файл исключён из git через .gitignore, не удаляй его: без него terraform «забудет» ресурсы)
}
