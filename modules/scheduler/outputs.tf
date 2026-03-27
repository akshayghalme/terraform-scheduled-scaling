output "start_lambda_arn" { value = aws_lambda_function.start.arn }
output "stop_lambda_arn" { value = aws_lambda_function.stop.arn }
output "start_schedule" { value = aws_cloudwatch_event_rule.start.schedule_expression }
output "stop_schedule" { value = aws_cloudwatch_event_rule.stop.schedule_expression }
