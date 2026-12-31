variable "subscription_id" {
  description = "Azure subscription that receives the resources."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
  default     = "francecentral"
}

variable "image_prefix" {
  description = "Registry and path of the three images."
  type        = string
  default     = "ghcr.io/nayal-aboudou/distributedmicroservices"
}

variable "image_tag" {
  description = "Tag of the images to run: the commit they were built from."
  type        = string
}
