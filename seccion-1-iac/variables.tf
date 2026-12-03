variable "aws_region" {
  description = "Region de AWS"
  type        = string
  default     = "us-east-1"
}

variable "my_ip_cidr" {
  description = "IP Publica autorizada para la conexion SSH"
  type        = string

  validation {
    condition     = try(cidrnetmask(var.my_ip_cidr) == "255.255.255.255", false)
    error_message = "La IP debe ser una direccion IPv4 valida con prefijo /32."
  }
}

variable "bucket_name" {
  description = "Nombre del bucket S3"
  type        = string
}