output "cloudfront_url" {
  value = "https://${aws_cloudfront_distribution.cdn.domain_name}"
}

output "api_endpoint" {
  value = aws_apigatewayv2_api.api.api_endpoint
}

output "vpc_id" {
  value = aws_vpc.main.id
}

output "lambda_subnet" {
  value = aws_subnet.private.cidr_block
}
