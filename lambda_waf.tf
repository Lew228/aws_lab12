
data "archive_file" "waf_bedrock_analyzer" {
  type        = "zip"
  source_file = "./function_codes/source/waf_bedrock_analyzer.py"
  output_path = "./lambda/waf_bedrock_analyzer.zip"
}

resource "aws_lambda_function" "waf_bedrock_analyzer" {
  filename      = data.archive_file.waf_bedrock_analyzer.output_path
  function_name = "waf_bedrock_analyzer"
  role          = aws_iam_role.lambda_role.arn
  handler       = "waf_bedrock_analyzer.lambda_handler"
  code_sha256   = data.archive_file.waf_bedrock_analyzer.output_base64sha512

  timeout     = 60
  memory_size = 256


  runtime = "python3.14"

  environment {
    variables = {
      DYNAMODB_TABLE   = aws_dynamodb_table.waf_events.name
      WAF_LOG_GROUP    = aws_cloudwatch_log_group.waf_logs.name
      BEDROCK_MODEL_ID = "us.anthropic.claude-sonnet-4-5-20250929-v1:0"
      LOOKBACK_MINUTES = "10"
    }
  }
}

data "archive_file" "unused_token_detector" {
  type        = "zip"
  source_file = "./function_codes/source/unused-token-detector.py"
  output_path = "./lambda/unused-token-detector.zip"
}

# Lambda function - Python
resource "aws_lambda_function" "unused_token_detector" {
  filename      = data.archive_file.unused_token_detector.output_path
  function_name = "unused_token_detector"
  role          = aws_iam_role.lambda_role.arn
  handler       = "chewbacca-python-lambda.lambda_handler"
  code_sha256   = data.archive_file.unused_token_detector.output_base64sha256

  timeout     = 60
  memory_size = 256

  runtime = "python3.14"
}

data "archive_file" "waf_threat_correlation_agent" {
  type        = "zip"
  source_file = "./function_codes/source/waf_threat_correlation_agent.py"
  output_path = "./lambda/unused-token-detector.zip"
}

# Lambda function - Python
resource "aws_lambda_function" "waf_threat_correlation_agent" {
  filename      = data.archive_file.waf_threat_correlation_agent.output_path
  function_name = "waf_threat_correlation_agent"
  role          = aws_iam_role.lambda_role.arn
  handler       = "waf_threat_correlation_agent.lambda_handler"
  code_sha256   = data.archive_file.waf_threat_correlation_agent.output_base64sha256

  timeout     = 60
  memory_size = 256

  runtime = "python3.14"


  environment {
    variables = {
      WAF_EVENTS_TABLE           = aws_dynamodb_table.waf_events.name
      CORRELATION_FINDINGS_TABLE = aws_dynamodb_table.waf_correlation_findings.name
      EVENT_BUS_NAME             = "default"
      BEDROCK_MODEL_ID           = "us.anthropic.claude-sonnet-4-5-20250929-v1:0"
      CORRELATION_WINDOW_MINUTES = "60"
      MINIMUM_EVENT_COUNT        = "3"
    }
  }
}


data "archive_file" "soar_response_agent" {
  type        = "zip"
  source_file = "./function_codes/source/soar_response_agent.py"
  output_path = "./lambda/soar_response_agent.zip"
}

# Lambda function - Python
resource "aws_lambda_function" "soar_response_agent" {
  filename      = data.archive_file.soar_response_agent.output_path
  function_name = "soar_response_agent"
  role          = aws_iam_role.lambda_role.arn
  handler       = "soar_response_agent.lambda_handler"
  code_sha256   = data.archive_file.soar_response_agent.output_base64sha256

  timeout     = 60
  memory_size = 256

  runtime = "python3.14"


  environment {
    variables = {
      CORRELATION_FINDINGS_TABLE = aws_dynamodb_table.waf_correlation_findings.name
      SECURITY_INCIDENTS_TABLE   = aws_dynamodb_table.security_incidents.name
      SNS_TOPIC_ARN              = aws_sns_topic.security_alerts.arn
      BEDROCK_MODEL_ID           = "us.anthropic.claude-sonnet-4-5-20250929-v1:0"
      ENABLE_BEDROCK             = "true"
    }
  }
}

data "archive_file" "executive_dashboard_agent" {
  type        = "zip"
  source_file = "./function_codes/source/executive_dashboard_agent.py"
  output_path = "./lambda/executive_dashboard_agent.zip"
}

# Lambda function - Executive_Dashboard_Agent
resource "aws_lambda_function" "executive_dashboard_agent" {
  filename      = data.archive_file.executive_dashboard_agent.output_path
  function_name = "executive_dashboard_agent"
  role          = aws_iam_role.lambda_role.arn
  handler       = "executive_dashboard_agent.lambda_handler"
  code_sha256   = data.archive_file.executive_dashboard_agent.output_base64sha256

  layers = [
    aws_lambda_layer_version.reportlab-layer.arn
  ]

  timeout     = 60
  memory_size = 1024

  runtime = "python3.14"

  ephemeral_storage {
    size = 512
  }

  environment {
    variables = {
      WAF_EVENTS_TABLE           = aws_dynamodb_table.waf_events.name
      CORRELATION_FINDINGS_TABLE = aws_dynamodb_table.waf_correlation_findings.name
      SECURITY_INCIDENTS_TABLE   = aws_dynamodb_table.security_incidents.name

      REPORT_BUCKET = aws_s3_bucket.executive_reports.id
      REPORT_PREFIX = "executive-reports"

      BEDROCK_MODEL_ID = "us.anthropic.claude-sonnet-4-5-20250929-v1:0"
      ENABLE_BEDROCK   = "true"

      REPORT_PERIOD_HOURS = "24"
      MAX_ITEMS_PER_TABLE = "5000"

      ORGANIZATION_NAME = "SEIR Cloud Security"
      REPORT_TITLE      = "Executive Security Report"
    }
  }

  depends_on = [
    aws_iam_role_policy_attachment.lambda_basic,
    aws_iam_role_policy.lambda_permissions
  ]
}