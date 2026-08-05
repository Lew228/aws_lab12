##############################################################
# Lambda Log Group
##############################################################

resource "aws_cloudwatch_log_group" "lambda_logs" {

  name = "/aws/lambda/waf-bedrock-analyzer"

  retention_in_days = 7

  tags = {

    Name        = "Lambda Logs"
    Environment = "Lab"
    Project     = "Lambda"

  }

}

##############################################################
# WAF Log Group
##############################################################

resource "aws_cloudwatch_log_group" "waf_logs" {

  name = "aws-waf-logs-api"

  retention_in_days = 7

  tags = {

    Name        = "WAF Logs"
    Environment = "Lab"
    Project     = "Lambda"

  }

}

resource "aws_cloudwatch_event_rule" "medium_high_findings" {
  name = "medium-high-waf-findings"

  event_pattern = jsonencode({
    source = [
      "seir.waf.correlation"
    ]

    "detail-type" = [
      "WAF Threat Finding Created"
    ]

    detail = {
      severity = [
        "MEDIUM",
        "HIGH"
      ]
    }
  })
}

resource "aws_cloudwatch_event_target" "medium_high_soar" {
  rule      = aws_cloudwatch_event_rule.medium_high_findings.name
  target_id = "soar-response-agent"
  arn       = aws_lambda_function.soar_response_agent.arn
}

resource "aws_cloudwatch_event_rule" "critical_findings" {
  name = "critical-waf-findings"

  event_pattern = jsonencode({
    source = [
      "seir.waf.correlation"
    ]

    "detail-type" = [
      "WAF Threat Finding Created"
    ]

    detail = {
      severity = [
        "CRITICAL"
      ]
    }
  })
}

resource "aws_cloudwatch_event_target" "critical_soar" {
  rule      = aws_cloudwatch_event_rule.critical_findings.name
  target_id = "soar-response-agent"
  arn       = aws_lambda_function.soar_response_agent.arn
}

resource "aws_cloudwatch_event_target" "critical_sns" {
  rule      = aws_cloudwatch_event_rule.critical_findings.name
  target_id = "critical-alert-topic"
  arn       = aws_sns_topic.critical_alerts.arn
}

resource "aws_lambda_permission" "medium_high_eventbridge" {
  statement_id  = "AllowMediumHighEventBridge"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.soar_response_agent.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.medium_high_findings.arn
}

resource "aws_lambda_permission" "critical_eventbridge" {
  statement_id  = "AllowCriticalEventBridge"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.soar_response_agent.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.critical_findings.arn
}