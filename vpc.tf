# ── VPC ────────────────────────────────────────────────────────
resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags = { Name = "${var.project_name}-vpc", Project = var.project_name }
}

# ── SUBNETS ────────────────────────────────────────────────────
# Public subnet: API Gateway VPC endpoint + NAT Gateway live here
resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.public_subnet_cidr
  availability_zone       = "${var.aws_region}a"
  map_public_ip_on_launch = true
  tags = { Name = "${var.project_name}-public", Project = var.project_name }
}

# Private subnet: Lambda and DynamoDB traffic live here — no direct internet
resource "aws_subnet" "private" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.private_subnet_cidr
  availability_zone = "${var.aws_region}a"
  tags = { Name = "${var.project_name}-private", Project = var.project_name }
}

# ── INTERNET GATEWAY ────────────────────────────────────────────
# Required for the public subnet to reach the internet
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id
  tags   = { Name = "${var.project_name}-igw", Project = var.project_name }
}

# ── ELASTIC IP + NAT GATEWAY ────────────────────────────────────
# NAT Gateway lets Lambda in the private subnet make outbound calls
# (e.g. to external APIs) without being reachable from the internet
resource "aws_eip" "nat" {
  domain = "vpc"
  tags   = { Project = var.project_name }
}

resource "aws_nat_gateway" "nat" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public.id   # NAT GW itself sits in public subnet
  tags          = { Name = "${var.project_name}-nat", Project = var.project_name }
  depends_on    = [aws_internet_gateway.igw]
}

# ── ROUTE TABLES ────────────────────────────────────────────────
# Public route table: default route → Internet Gateway
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }
  tags = { Name = "${var.project_name}-public-rt", Project = var.project_name }
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

# Private route table: default route → NAT Gateway (outbound only)
resource "aws_route_table" "private" {
  vpc_id = aws_vpc.main.id
  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.nat.id
  }
  tags = { Name = "${var.project_name}-private-rt", Project = var.project_name }
}

resource "aws_route_table_association" "private" {
  subnet_id      = aws_subnet.private.id
  route_table_id = aws_route_table.private.id
}

# ── SECURITY GROUP ───────────────────────────────────────────────
# Lambda's security group: no inbound allowed, all outbound allowed
resource "aws_security_group" "lambda_sg" {
  name        = "${var.project_name}-lambda-sg"
  description = "Lambda function security group"
  vpc_id      = aws_vpc.main.id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow all outbound (to DynamoDB VPC endpoint and NAT)"
  }

  tags = { Name = "${var.project_name}-lambda-sg", Project = var.project_name }
}

# ── VPC ENDPOINT FOR DYNAMODB ───────────────────────────────────
# Gateway endpoint: traffic from Lambda to DynamoDB never leaves AWS
# It travels entirely within Amazon's private network — no NAT, no internet
resource "aws_vpc_endpoint" "dynamodb" {
  vpc_id            = aws_vpc.main.id
  service_name      = "com.amazonaws.${var.aws_region}.dynamodb"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = [aws_route_table.private.id]
  tags = { Name = "${var.project_name}-dynamodb-endpoint", Project = var.project_name }
}
