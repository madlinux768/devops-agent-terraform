################################################################################
# CloudWatch Log Group (destination)
################################################################################

resource "aws_cloudwatch_log_group" "this" {
  name              = "/aws/vendedlogs/aidevops/${var.name_prefix}"
  retention_in_days = var.log_group_retention_days

  tags = var.tags
}

################################################################################
# Vended Log Delivery Pipeline
# DeliverySource -> DeliveryDestination -> Delivery
################################################################################

resource "awscc_logs_delivery_source" "this" {
  name         = "${var.name_prefix}-source"
  resource_arn = var.resource_arn
  log_type     = "APPLICATION_LOGS"

  tags = [for k, v in var.tags : { key = k, value = v }]
}

resource "awscc_logs_delivery_destination" "this" {
  name                     = "${var.name_prefix}-destination"
  destination_resource_arn = aws_cloudwatch_log_group.this.arn
  output_format            = "json"

  tags = [for k, v in var.tags : { key = k, value = v }]
}

resource "awscc_logs_delivery" "this" {
  delivery_source_name     = awscc_logs_delivery_source.this.name
  delivery_destination_arn = awscc_logs_delivery_destination.this.arn

  tags = [for k, v in var.tags : { key = k, value = v }]
}
