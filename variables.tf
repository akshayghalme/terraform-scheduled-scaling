variable "name" { type = string }
variable "ec2_instance_ids" { type = list(string); default = [] }
variable "rds_instance_ids" { type = list(string); default = [] }
variable "start_cron" { type = string; default = "0 3 ? * MON-FRI *" }
variable "stop_cron" { type = string; default = "30 14 ? * MON-FRI *" }
variable "tags" { type = map(string); default = {} }
