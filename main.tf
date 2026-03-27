module "scheduler" {
  source = "./modules/scheduler"

  name             = var.name
  ec2_instance_ids = var.ec2_instance_ids
  rds_instance_ids = var.rds_instance_ids
  start_cron       = var.start_cron
  stop_cron        = var.stop_cron
  tags             = var.tags
}
