variable "name" {
  description = "Name prefix for resources"
  type        = string
}

variable "ec2_instance_ids" {
  description = "EC2 instance IDs to start/stop"
  type        = list(string)
  default     = []
}

variable "rds_instance_ids" {
  description = "RDS instance identifiers to start/stop"
  type        = list(string)
  default     = []
}

variable "start_cron" {
  description = "Cron expression for starting instances (UTC). Example: '0 3 ? * MON-FRI *' = 8:30 AM IST weekdays"
  type        = string
  default     = "0 3 ? * MON-FRI *"
}

variable "stop_cron" {
  description = "Cron expression for stopping instances (UTC). Example: '30 14 ? * MON-FRI *' = 8 PM IST weekdays"
  type        = string
  default     = "30 14 ? * MON-FRI *"
}

variable "tags" {
  description = "Tags for all resources"
  type        = map(string)
  default     = {}
}
