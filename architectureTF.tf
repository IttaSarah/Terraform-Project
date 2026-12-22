provider "aws" {
    region = "eu-central-1"
}


#VPC Creation
resource "aws_vpc" "main_vpc" {
    cidr_block = "10.0.0.0/16"
    instance_tenancy = "default"
    enable_dns_hostnames = "true"
    enable_dns_support = "true"

    tags = {
      Name = "Sarah_VPC"
    }
}

#Subnet Creation
resource "aws_subnet" "public_subnet" {
    vpc_id = aws_vpc.main_vpc.id
    cidr_block = "10.0.1.0/24"
    availability_zone = "eu-central-1a"
    map_public_ip_on_launch = true

    tags = {
      Name = "Sarah_Public_Subnet"
    }
}

resource "aws_subnet" "private_subnet" {
    vpc_id = aws_vpc.main_vpc.id
    cidr_block = "10.0.2.0/24"
    availability_zone = "eu-central-1b"
    tags = {
      Name = "Sarah_Private_Subnet"
    }
}

#Internet Gateway Creation
resource "aws_internet_gateway" "igw" {
    vpc_id = aws_vpc.main_vpc.id
    tags = {
      Name = "Sarah_IGW"
    }
}

#NAT Gateway Creation with Elastic IP
resource "aws_eip" "nat_eip" {
    domain = "vpc"
    tags = {
      Name = "Sarah_NAT_EIP"
    }
}
resource "aws_nat_gateway" "nat_gw" {
    allocation_id = aws_eip.nat_eip.id
    subnet_id = aws_subnet.public_subnet.id
    tags = {
      Name = "Sarah_NAT_GW"
    }
    depends_on = [aws_internet_gateway.igw]
}

#Create Route Tables & Routes
resource "aws_route_table" "public_rt" {
    vpc_id = aws_vpc.main_vpc.id
    route {
        cidr_block = "0.0.0.0/0"
        gateway_id = aws_internet_gateway.igw.id
    }
    tags = {
      Name = "Sarah_Public_RT"
    }
}
resource "aws_route_table" "private_rt" {
    vpc_id = aws_vpc.main_vpc.id
    route {
        cidr_block = "0.0.0.0/0"
        nat_gateway_id = aws_nat_gateway.nat_gw.id
    }
    tags = {
      Name = "Sarah_Private_RT"
    }
}

#Associate Route Tables with Subnets
resource "aws_route_table_association" "public_rt_assoc" {
    subnet_id = aws_subnet.public_subnet.id
    route_table_id = aws_route_table.public_rt.id
}
resource "aws_route_table_association" "private_rt_assoc" {
    subnet_id = aws_subnet.private_subnet.id
    route_table_id = aws_route_table.private_rt.id
}

resource "aws_security_group" "web_sg" {
    name = "Sarah_Web_SG"
    description = "Allow SSH inbound"
    vpc_id = aws_vpc.main_vpc.id

    ingress {
        from_port = 22
        to_port = 22
        protocol = "tcp"
        cidr_blocks = ["0.0.0.0/0"]
    }

    egress {
        from_port = 0
        to_port = 0
        protocol = "-1"
        cidr_blocks = ["0.0.0.0/0"]
    }

    tags = {
      Name = "Sarah_Web_SG"
    }
}

resource "aws_security_group" "private_sg" {
    name = "sarah_private_sg"
    description = "Allow SSH and ICMP from Public Subnet"
    vpc_id = aws_vpc.main_vpc.id

    ingress {
        from_port = 22
        to_port = 22
        protocol = "tcp"
        cidr_blocks = ["aws_subnet.public_subnet.cidr_block"]
    }
    ingress {
        from_port = -1
        to_port = -1
        protocol = "icmp"
        cidr_blocks = ["aws_subnet.public_subnet.cidr_block"]
    }
    egress {
        from_port = 0
        to_port = 0
        protocol = "-1"
        cidr_blocks = ["0.0.0.0/0"]
    }   
    tags = {
      Name = "Sarah_Private_SG"
    }   
}

data "aws_ami" "ubuntu" {
    most_recent = true
    owners = ["099720109477"] # Canonical
    filter {
        name = "name"
        values = ["ubuntu/images/hvm-ssd/ubuntu-focal-20.04-amd64-server-*"]
    }
}

resource "aws_instance" "public_server" {
    ami = data.aws_ami.ubuntu.id
    instance_type = "t3.micro"
    subnet_id = aws_subnet.public_subnet.id
    security_groups = [aws_security_group.public_sg.id]
    key_name = "sarah_key_pair"
    tags = {
      Name = "Sarah_Public_Server"
    }
}

resource "aws_instance" "private_server" {
    ami = data.aws_ami.ubuntu.id
    instance_type = "t3.micro"
    subnet_id = aws_subnet.private_subnet.id
    security_groups = [aws_security_group.private_sg.id]
    key_name = "sarah_key_pair"
    tags = {
      Name = "Sarah_Private_Server"
    }
}

output "public_server_ip" {
    value = aws_instance.public_server.public_ip
}
output "private_server_ip" {
    value = aws_instance.private_server.private_ip
}
