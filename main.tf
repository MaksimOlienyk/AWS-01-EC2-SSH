resource "aws_vpc" "lab" {
  cidr_block           = "10.40.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = { Name = "lab01-vpc" }
}
resource "aws_internet_gateway" "lab" {
  vpc_id = aws_vpc.lab.id
  tags   = { Name = "lab01-igw" }
}
data "aws_availability_zones" "available" {
  state = "available"
  filter {
    name   = "opt-in-status"
    values = ["opt-in-not-required"]
  }
}
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.lab.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.lab.id
  }
  tags = { Name = "lab01-public" }
}
resource "aws_subnet" "public" {
  count             = 1
  vpc_id            = aws_vpc.lab.id
  availability_zone = data.aws_availability_zones.available.names[count.index]
  cidr_block        = cidrsubnet(aws_vpc.lab.cidr_block, 8, count.index)
  tags              = { Name = "lab01-public-${count.index + 1}" }
}
resource "aws_route_table_association" "public" {
  count          = 1
  route_table_id = aws_route_table.public.id
  subnet_id      = aws_subnet.public[count.index].id
}
variable "client_cidr" {
  description = "Public IPv4 address of the client in /32 format"
  type        = string
  validation {
    condition     = can(cidrnetmask(var.client_cidr)) && endswith(var.client_cidr, "/32")
    error_message = "Enter one public IPv4 address with /32."
  }
}
variable "ssh_public_key_path" {
  description = "Path to an existing OpenSSH public key"
  type        = string
  default     = "~/.ssh/aws-lab-ec2.pub"
}
data "aws_ssm_parameter" "linux" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}
resource "aws_key_pair" "lab" {
  key_name_prefix = "lab01-"
  public_key      = trimspace(file(pathexpand(var.ssh_public_key_path)))
}
resource "aws_security_group" "web" {
  name_prefix = "web-"
  vpc_id      = aws_vpc.lab.id
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.client_cidr]
  }
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

}

resource "aws_instance" "lab" {
  ami                         = nonsensitive(data.aws_ssm_parameter.linux.value)
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.public[0].id
  associate_public_ip_address = true
  vpc_security_group_ids      = [aws_security_group.web.id]
  key_name                    = aws_key_pair.lab.key_name
  user_data                   = file("${path.module}/bootstrap.sh")
  user_data_replace_on_change = true
  metadata_options { http_tokens = "required" }
  root_block_device {
    encrypted   = true
    volume_type = "gp3"
  }
  tags       = { Name = "lab01-ssh" }
  depends_on = [aws_route_table_association.public]
}
output "public_ip" {
  value = aws_instance.lab.public_ip
}
output "url" {
  value = "http://${aws_instance.lab.public_ip}"
}

variable "instance_type" {
  description = "EC2 instance type for the lab"
  type        = string
  default     = "t2.micro"
}
