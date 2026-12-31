output "url" {
  description = "Public address of the gateway."
  value       = "https://${azurerm_container_app.gateway.ingress[0].fqdn}"
}
