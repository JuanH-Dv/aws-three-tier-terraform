output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.main.id
}

output "public_subnet_ids" {
  description = "IDs of the public subnets"
  value       = [aws_subnet.public_1.id, aws_subnet.public_2.id]
}

output "app_subnet_ids" {
  description = "IDs of the application subnets"
  value       = [aws_subnet.app_1.id, aws_subnet.app_2.id]
}

output "db_subnet_ids" {
  description = "IDs of the database subnets"
  value       = [aws_subnet.db_1.id, aws_subnet.db_2.id]
}
