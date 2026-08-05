resource "aws_lambda_layer_version" "reportlab-layer" {
  filename         = "${path.module}/build/reportlab-layer.zip"
  source_code_hash = filebase64sha256("${path.module}/build/reportlab-layer.zip")

  layer_name          = "reportlab-python314"
  compatible_runtimes = ["python3.14"]
  description         = "ReportLab dependency for executive PDF reports"
}