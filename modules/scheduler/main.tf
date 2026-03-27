################################################################################
# IAM Role for Lambda
################################################################################

resource "aws_iam_role" "scheduler" {
  name = "${var.name}-scheduler-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "lambda.amazonaws.com" }
    }]
  })
  tags = var.tags
}

resource "aws_iam_role_policy" "scheduler" {
  name = "${var.name}-scheduler-policy"
  role = aws_iam_role.scheduler.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["ec2:StartInstances", "ec2:StopInstances", "ec2:DescribeInstances"]
        Resource = "*"
        Condition = {
          StringEquals = { "aws:ResourceTag/ScheduledScaling" = "true" }
        }
      },
      {
        Effect   = "Allow"
        Action   = ["ec2:DescribeInstances"]
        Resource = "*"
      },
      {
        Effect   = "Allow"
        Action   = ["rds:StartDBInstance", "rds:StopDBInstance", "rds:DescribeDBInstances"]
        Resource = "*"
      },
      {
        Effect   = "Allow"
        Action   = ["logs:CreateLogGroup", "logs:CreateLogStream", "logs:PutLogEvents"]
        Resource = "*"
      }
    ]
  })
}

################################################################################
# Lambda — Start Instances
################################################################################

data "archive_file" "start" {
  type        = "zip"
  output_path = "${path.module}/start.zip"

  source {
    filename = "index.py"
    content  = <<-PYTHON
import boto3
import os

def handler(event, context):
    region = os.environ.get('AWS_REGION', 'us-east-1')

    # Start EC2 instances
    ec2 = boto3.client('ec2', region_name=region)
    instances = os.environ.get('EC2_INSTANCE_IDS', '').split(',')
    instances = [i.strip() for i in instances if i.strip()]

    if instances:
        ec2.start_instances(InstanceIds=instances)
        print(f"Started EC2: {instances}")

    # Start RDS instances
    rds = boto3.client('rds', region_name=region)
    db_instances = os.environ.get('RDS_INSTANCE_IDS', '').split(',')
    db_instances = [i.strip() for i in db_instances if i.strip()]

    for db in db_instances:
        try:
            rds.start_db_instance(DBInstanceIdentifier=db)
            print(f"Started RDS: {db}")
        except Exception as e:
            print(f"Error starting RDS {db}: {e}")

    return {"status": "started", "ec2": instances, "rds": db_instances}
    PYTHON
  }
}

resource "aws_lambda_function" "start" {
  filename         = data.archive_file.start.output_path
  source_code_hash = data.archive_file.start.output_base64sha256
  function_name    = "${var.name}-start-instances"
  role             = aws_iam_role.scheduler.arn
  handler          = "index.handler"
  runtime          = "python3.12"
  timeout          = 60

  environment {
    variables = {
      EC2_INSTANCE_IDS = join(",", var.ec2_instance_ids)
      RDS_INSTANCE_IDS = join(",", var.rds_instance_ids)
    }
  }

  tags = var.tags
}

################################################################################
# Lambda — Stop Instances
################################################################################

data "archive_file" "stop" {
  type        = "zip"
  output_path = "${path.module}/stop.zip"

  source {
    filename = "index.py"
    content  = <<-PYTHON
import boto3
import os

def handler(event, context):
    region = os.environ.get('AWS_REGION', 'us-east-1')

    # Stop EC2 instances
    ec2 = boto3.client('ec2', region_name=region)
    instances = os.environ.get('EC2_INSTANCE_IDS', '').split(',')
    instances = [i.strip() for i in instances if i.strip()]

    if instances:
        ec2.stop_instances(InstanceIds=instances)
        print(f"Stopped EC2: {instances}")

    # Stop RDS instances
    rds = boto3.client('rds', region_name=region)
    db_instances = os.environ.get('RDS_INSTANCE_IDS', '').split(',')
    db_instances = [i.strip() for i in db_instances if i.strip()]

    for db in db_instances:
        try:
            rds.stop_db_instance(DBInstanceIdentifier=db)
            print(f"Stopped RDS: {db}")
        except Exception as e:
            print(f"Error stopping RDS {db}: {e}")

    return {"status": "stopped", "ec2": instances, "rds": db_instances}
    PYTHON
  }
}

resource "aws_lambda_function" "stop" {
  filename         = data.archive_file.stop.output_path
  source_code_hash = data.archive_file.stop.output_base64sha256
  function_name    = "${var.name}-stop-instances"
  role             = aws_iam_role.scheduler.arn
  handler          = "index.handler"
  runtime          = "python3.12"
  timeout          = 60

  environment {
    variables = {
      EC2_INSTANCE_IDS = join(",", var.ec2_instance_ids)
      RDS_INSTANCE_IDS = join(",", var.rds_instance_ids)
    }
  }

  tags = var.tags
}

################################################################################
# EventBridge Schedule — Start
################################################################################

resource "aws_cloudwatch_event_rule" "start" {
  name                = "${var.name}-start-schedule"
  description         = "Start instances at ${var.start_cron}"
  schedule_expression = "cron(${var.start_cron})"
  tags                = var.tags
}

resource "aws_cloudwatch_event_target" "start" {
  rule = aws_cloudwatch_event_rule.start.name
  arn  = aws_lambda_function.start.arn
}

resource "aws_lambda_permission" "start" {
  statement_id  = "AllowEventBridgeStart"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.start.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.start.arn
}

################################################################################
# EventBridge Schedule — Stop
################################################################################

resource "aws_cloudwatch_event_rule" "stop" {
  name                = "${var.name}-stop-schedule"
  description         = "Stop instances at ${var.stop_cron}"
  schedule_expression = "cron(${var.stop_cron})"
  tags                = var.tags
}

resource "aws_cloudwatch_event_target" "stop" {
  rule = aws_cloudwatch_event_rule.stop.name
  arn  = aws_lambda_function.stop.arn
}

resource "aws_lambda_permission" "stop" {
  statement_id  = "AllowEventBridgeStop"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.stop.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.stop.arn
}
