##############################################################
# EventBridge Schedule
#
# Every 5 minutes check for Cognito tokens that
# were issued but never used.
##############################################################

resource "aws_cloudwatch_event_rule" "unused_token_check" {

  name = "unused-token-check"

  description = "Checks for unused Cognito tokens every 5 minutes."

  schedule_expression = "rate(5 minutes)"

  state = "ENABLED"

  tags = {

    Name        = "Unused Token Schedule"
    Environment = "Lab"
    Project     = "Lambda"

  }

}

##############################################################
# EventBridge Target
##############################################################

resource "aws_cloudwatch_event_target" "unused_token_target" {

  rule = aws_cloudwatch_event_rule.unused_token_check.name

  arn = aws_lambda_function.unused_token_detector.arn

}

##############################################################
# Allow EventBridge to Invoke Lambda
##############################################################

resource "aws_lambda_permission" "allow_eventbridge" {

  statement_id = "AllowExecutionFromEventBridge"

  action = "lambda:InvokeFunction"

  function_name = aws_lambda_function.unused_token_detector.function_name

  principal = "events.amazonaws.com"

  source_arn = aws_cloudwatch_event_rule.unused_token_check.arn

}

resource "aws_sns_topic" "critical_alerts" {
  name = "critical-waf-alerts"
}

resource "aws_sns_topic_policy" "critical_alerts" {
  arn = aws_sns_topic.critical_alerts.arn

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "AllowEventBridgePublish"
        Effect = "Allow"

        Principal = {
          Service = "events.amazonaws.com"
        }

        Action   = "sns:Publish"
        Resource = aws_sns_topic.critical_alerts.arn

        Condition = {
          ArnEquals = {
            "aws:SourceArn" = (
              aws_cloudwatch_event_rule
              .critical_findings
              .arn
            )
          }
        }
      }
    ]
  })
}