output "website_url" {
  description = "URL of the Hello World page"
  value       = "http://${aws_instance.web.public_ip}"
}

output "public_ip" {
  description = "Public IP of the EC2 instance"
  value       = aws_instance.web.public_ip
}

output "s3_bucket_name" {
  description = "Name of the S3 bucket"
  value       = aws_s3_bucket.site.bucket
}

output "ssh_command" {
  description = "Command to SSH into the server"
  value       = "ssh -i ${var.private_key_path} ec2-user@${aws_instance.web.public_ip}"
}
