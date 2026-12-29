output "master_public_ip" {
  description = "Публичный IP мастера (SSH, kubectl)"
  value       = module.master-s1.public_ip
}

output "master_internal_ip" {
  value = module.master-s1.internal_ip
}

output "worker_public_ip" {
  description = "Публичный IP воркера — на него вешай DNS-записи приложений"
  value       = module.worker-s1.public_ip
}

output "worker_internal_ip" {
  value = module.worker-s1.internal_ip
}
